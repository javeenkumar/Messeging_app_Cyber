import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import '../data/models/attachment_record.dart';
import '../data/models/risk_level.dart';

abstract class AntivirusScannerProvider {
  Future<Map<String, dynamic>?> scanFileRemotely(File file, String sha256);
}

/// Multi-layer local antivirus-style scanner.
/// Layers: signature → hash → heuristic → static → sandbox-style → reputation.
class AttachmentScanner {
  final AntivirusScannerProvider? remoteProvider;

  AttachmentScanner({this.remoteProvider});

  static const int maxFileSize = 250 * 1024 * 1024;

  static const Set<String> _executableExtensions = {
    'apk', 'exe', 'bat', 'cmd', 'msi', 'vbs', 'scr', 'pif', 'jar', 'dex', 'sh', 'ps1', 'js',
  };

  /// Known-bad hashes (EICAR standard test file SHA-256).
  static const Set<String> _knownBadHashes = {
    '131f95c51cc819465fa1797f6ccacf9d494aaaff46fa3eac73ae63ffbdfd8267',
  };

  static final List<int> _eicarAscii = utf8.encode(
    r'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*',
  );

  Future<AttachmentRecord> scanFile(File file) async {
    final rawName = p.basename(file.path);
    var extension = p.extension(file.path).toLowerCase().replaceAll('.', '');
    final id = 'att_${DateTime.now().millisecondsSinceEpoch}';

    if (!await file.exists()) {
      return _error(id, rawName, file.path, 0, 'File does not exist or access was denied.');
    }

    final fileSize = await file.length();
    if (fileSize > maxFileSize) {
      return AttachmentRecord(
        id: id,
        fileName: rawName,
        filePath: file.path,
        mimeType: 'oversized',
        fileSize: fileSize,
        scanStatus: 'not_scanned',
        resultCategory: RiskCategory.notScanned,
        riskScore: 0,
        findings: [
          'File exceeds the safe mobile inspection limit of 250 MB.',
        ],
        scannedAt: DateTime.now().millisecondsSinceEpoch,
      );
    }

    try {
      final findings = <String>[];
      int score = 0;
      bool confirmedMalicious = false;

      // --- Hash layer ---
      final digest = await sha256.bind(file.openRead()).single;
      final sha256Hash = digest.toString();

      if (_knownBadHashes.contains(sha256Hash)) {
        findings.add('Hash matched a known malicious sample (local threat database).');
        score += 100;
        confirmedMalicious = true;
      }

      // Header + sample for static / signature layers
      final headerLen = min(fileSize, 8192);
      final headerBytes = await _readRange(file, 0, headerLen);

      // Extension-less messaging caches: infer type from magic bytes
      if (extension.isEmpty) {
        extension = _extensionFromMagic(headerBytes) ?? '';
      }

      // --- Signature layer ---
      final magic = _inspectMagicBytes(headerBytes);
      final mimeType = _guessMimeType(extension.isNotEmpty ? extension : (magic?.extHint ?? ''));

      if (magic != null && magic.verifiedSafeImage) {
        findings.add('Signature verified: valid ${magic.label}.');
      } else if (magic != null) {
        findings.add('Signature detected: ${magic.label}.');
      }

      // EICAR content check (small text files)
      if (fileSize < 1024 && _containsEicar(headerBytes)) {
        findings.add('EICAR test malware signature found in file content.');
        score += 100;
        confirmedMalicious = true;
      }

      // --- Heuristic layer ---
      final nameLower = rawName.toLowerCase();
      final doubleExtMatch = RegExp(r'\.([a-z0-9]+)\.([a-z0-9]+)$').firstMatch(nameLower);
      if (doubleExtMatch != null) {
        final outerExt = doubleExtMatch.group(2)!;
        if (_executableExtensions.contains(outerExt)) {
          findings.add(
            'Deceptive double extension ("$rawName") — masquerades as ${doubleExtMatch.group(1)} but outer type is $outerExt.',
          );
          score += 45;
        }
      }

      // --- Static analysis ---
      if (magic?.kind == MagicKind.peExecutable) {
        if (!_isExecutableExtension(extension)) {
          findings.add('Windows PE executable (MZ) disguised with ".$extension" extension.');
          score += 70;
          confirmedMalicious = true;
        } else {
          findings.add('Windows PE executable detected.');
          score += 55;
        }
      }

      if (magic?.kind == MagicKind.elf) {
        findings.add('Linux ELF executable detected.');
        score += 50;
      }

      // Valid images: do NOT treat random mid-file PK-like bytes as embedded archives
      // (that caused clean photos to be marked Suspicious).
      if (magic?.kind == MagicKind.zipContainer) {
        final zipRisk = await _analyzeZipLike(file, fileSize, extension, findings);
        score += zipRisk.score;
        if (zipRisk.confirmedMalicious) confirmedMalicious = true;
      } else if (magic?.verifiedSafeImage != true &&
          magic?.kind != MagicKind.pdf &&
          _hasZipLocalHeader(headerBytes.take(16).toList()) &&
          (extension == 'jpg' || extension == 'jpeg' || extension == 'png' || extension == 'pdf')) {
        findings.add('Archive signature at file start while extension claims .$extension — type spoofing.');
        score += 55;
        confirmedMalicious = true;
      }

      if (magic?.kind == MagicKind.pdf) {
        final pdfRisk = await _analyzePdf(file, fileSize, findings);
        score += pdfRisk;
      }

      if (_isExecutableExtension(extension) && magic?.kind != MagicKind.peExecutable) {
        if (extension == 'apk') {
          // APK without ZIP magic is odd; with ZIP handled above
          if (magic?.kind != MagicKind.zipContainer) {
            findings.add('APK extension but content is not a ZIP/APK container.');
            score += 35;
          }
        } else if (extension == 'js' || extension == 'vbs' || extension == 'ps1' || extension == 'bat') {
          findings.add('Script file (.$extension) can execute code — treat with caution.');
          score += 30;
        } else if (extension == 'exe' || extension == 'scr' || extension == 'msi') {
          findings.add('Executable extension (.$extension).');
          score += 40;
        }
      }

      // --- Sandbox-style (static, no execution) ---
      if (fileSize > 0 && fileSize <= 2 * 1024 * 1024) {
        final sample = headerBytes.length >= 4096 ? headerBytes : await _readRange(file, 0, min(fileSize, 4096));
        final entropy = _shannonEntropy(sample);
        if (entropy > 7.6 && magic?.verifiedSafeImage != true && magic?.kind != MagicKind.zipContainer) {
          findings.add('Very high entropy (${entropy.toStringAsFixed(2)}) — possibly packed/encrypted payload.');
          score += 15;
        }

        if (magic?.kind == MagicKind.zipContainer && extension == 'apk') {
          final apkStrings = utf8.decode(sample, allowMalformed: true);
          final dangerousApis = <String>[];
          for (final api in [
            'Runtime.exec',
            'DexClassLoader',
            'SmsManager',
            'getDeviceId',
            'ACCESSIBILITY_SERVICE',
            'REQUEST_INSTALL_PACKAGES',
          ]) {
            if (apkStrings.contains(api)) dangerousApis.add(api);
          }
          if (dangerousApis.isNotEmpty) {
            findings.add('APK sample references sensitive APIs: ${dangerousApis.join(", ")}.');
            score += 20;
          }
        }
      }

      // --- Reputation layer (optional) ---
      if (remoteProvider != null) {
        try {
          final remote = await remoteProvider!.scanFileRemotely(file, sha256Hash);
          if (remote != null) {
            if (remote['isMalicious'] == true) {
              findings.add('External threat intelligence flagged this file hash.');
              score += 50;
              confirmedMalicious = true;
            } else if (remote['isSuspicious'] == true) {
              findings.add('External reputation marked this hash as suspicious.');
              score += 25;
            }
          }
        } catch (_) {}
      }

      // Clean verified media/docs: keep informational findings only, no score inflation
      if (score == 0 && magic?.verifiedSafeImage == true) {
        findings.add('Image content matches a clean ${magic!.label} structure.');
      } else if (score == 0 && magic?.kind == MagicKind.pdf) {
        findings.add('PDF structure inspected — no embedded script or exploit markers found.');
      } else if (score == 0 && findings.isEmpty) {
        findings.add('No malicious signatures, hashes, or suspicious structures found.');
      }

      final category = _classify(score, confirmedMalicious);

      return AttachmentRecord(
        id: id,
        fileName: rawName,
        filePath: file.path,
        mimeType: mimeType,
        fileSize: fileSize,
        scanStatus: 'completed',
        resultCategory: category,
        riskScore: score.clamp(0, 100),
        findings: findings,
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        sha256: sha256Hash,
      );
    } catch (e) {
      return _error(id, rawName, file.path, fileSize, 'Inspection error: $e');
    }
  }

  RiskCategory _classify(int score, bool confirmedMalicious) {
    if (confirmedMalicious || score >= 70) return RiskCategory.malicious;
    if (score >= 35) return RiskCategory.suspicious;
    if (score >= 15) return RiskCategory.caution;
    return RiskCategory.noThreatDetected; // Safe
  }

  Future<List<int>> _readRange(File file, int start, int end) async {
    final bytes = <int>[];
    await for (final chunk in file.openRead(start, end)) {
      bytes.addAll(chunk);
      if (bytes.length >= (end - start)) break;
    }
    return bytes;
  }

  bool _containsEicar(List<int> bytes) {
    if (bytes.length < _eicarAscii.length) {
      final text = utf8.decode(bytes, allowMalformed: true);
      return text.contains('EICAR-STANDARD-ANTIVIRUS-TEST-FILE');
    }
    for (var i = 0; i <= bytes.length - _eicarAscii.length; i++) {
      var match = true;
      for (var j = 0; j < _eicarAscii.length; j++) {
        if (bytes[i + j] != _eicarAscii[j]) {
          match = false;
          break;
        }
      }
      if (match) return true;
    }
    return utf8.decode(bytes, allowMalformed: true).contains('EICAR-STANDARD-ANTIVIRUS-TEST-FILE');
  }

  _MagicInfo? _inspectMagicBytes(List<int> bytes) {
    if (bytes.length < 4) return null;

    if (bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46) {
      return _MagicInfo(MagicKind.pdf, 'PDF document', 'pdf', false);
    }
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      return _MagicInfo(MagicKind.image, 'PNG image', 'png', true);
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return _MagicInfo(MagicKind.image, 'JPEG image', 'jpg', true);
    }
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x38) {
      return _MagicInfo(MagicKind.image, 'GIF image', 'gif', true);
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return _MagicInfo(MagicKind.image, 'WEBP image', 'webp', true);
    }
    if (bytes[0] == 0x50 && bytes[1] == 0x4B && (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07)) {
      return _MagicInfo(MagicKind.zipContainer, 'ZIP/APK/Office container', 'zip', false);
    }
    if (bytes[0] == 0x4D && bytes[1] == 0x5A) {
      return _MagicInfo(MagicKind.peExecutable, 'Windows PE executable', 'exe', false);
    }
    if (bytes[0] == 0x7F && bytes[1] == 0x45 && bytes[2] == 0x4C && bytes[3] == 0x46) {
      return _MagicInfo(MagicKind.elf, 'Linux ELF executable', 'elf', false);
    }
    if (bytes[0] == 0x52 && bytes[1] == 0x61 && bytes[2] == 0x72 && bytes[3] == 0x21) {
      return _MagicInfo(MagicKind.archive, 'RAR archive', 'rar', false);
    }
    return null;
  }

  String? _extensionFromMagic(List<int> bytes) => _inspectMagicBytes(bytes)?.extHint;

  bool _hasZipLocalHeader(List<int> bytes) {
    for (var i = 0; i < bytes.length - 3; i++) {
      if (bytes[i] == 0x50 && bytes[i + 1] == 0x4B && bytes[i + 2] == 0x03 && bytes[i + 3] == 0x04) {
        return true;
      }
    }
    return false;
  }

  Future<_ZipRisk> _analyzeZipLike(
    File file,
    int fileSize,
    String extension,
    List<String> findings,
  ) async {
    var score = 0;
    var confirmed = false;

    // Read up to 64KB to inspect central directory / entry names
    final sampleSize = min(fileSize, 64 * 1024);
    final sample = await _readRange(file, 0, sampleSize);
    final asText = latin1Safe(sample);

    final dangerousEntries = <String>[];
    for (final pattern in [
      RegExp(r'[^/\s]+\.exe', caseSensitive: false),
      RegExp(r'[^/\s]+\.bat', caseSensitive: false),
      RegExp(r'[^/\s]+\.cmd', caseSensitive: false),
      RegExp(r'[^/\s]+\.scr', caseSensitive: false),
      RegExp(r'[^/\s]+\.js', caseSensitive: false),
      RegExp(r'[^/\s]+\.vbs', caseSensitive: false),
      RegExp(r'classes\.dex', caseSensitive: false),
      RegExp(r'AndroidManifest\.xml', caseSensitive: false),
    ]) {
      final m = pattern.firstMatch(asText);
      if (m != null) dangerousEntries.add(m.group(0)!);
    }

    final isApk = extension == 'apk' ||
        asText.contains('AndroidManifest') ||
        asText.contains('classes.dex');
    final isOffice = extension == 'docx' ||
        extension == 'xlsx' ||
        extension == 'pptx' ||
        asText.contains('word/') ||
        asText.contains('xl/') ||
        asText.contains('ppt/');

    if (isApk) {
      findings.add('Android APK package structure detected. Install only from trusted sources.');
      score += 25; // caution-level by default, not auto-malicious
      if (dangerousEntries.any((e) => e.toLowerCase().endsWith('.exe'))) {
        findings.add('APK archive also contains a Windows executable entry.');
        score += 40;
        confirmed = true;
      }
    } else if (isOffice) {
      if (asText.toLowerCase().contains('vbaproject') ||
          asText.toLowerCase().contains('macrosheets') ||
          asText.contains('vbaProject.bin')) {
        findings.add('Office document contains macro project indicators.');
        score += 40;
      } else {
        findings.add('Office Open XML document structure verified.');
      }
    } else if (extension == 'pdf' || extension == 'jpg' || extension == 'png' || extension == 'jpeg') {
      findings.add('ZIP/APK container disguised as .$extension — type spoofing.');
      score += 55;
      confirmed = extension == 'jpg' || extension == 'png' || extension == 'jpeg';
    } else {
      findings.add('ZIP/archive container inspected.');
      if (dangerousEntries.any((e) =>
          e.toLowerCase().endsWith('.exe') ||
          e.toLowerCase().endsWith('.bat') ||
          e.toLowerCase().endsWith('.scr'))) {
        findings.add('Archive contains executable entries: ${dangerousEntries.take(3).join(", ")}.');
        score += 45;
      }
    }

    return _ZipRisk(score: score, confirmedMalicious: confirmed);
  }

  Future<int> _analyzePdf(File file, int fileSize, List<String> findings) async {
    final sampleSize = min(fileSize, 96 * 1024);
    final sample = await _readRange(file, 0, sampleSize);
    final text = latin1Safe(sample).toLowerCase();
    var score = 0;

    if (text.contains('/js') || text.contains('/javascript') || text.contains('/embeddedfile')) {
      findings.add('PDF contains JavaScript or embedded-file markers.');
      score += 35;
    }
    if (text.contains('/launch') || text.contains('/submitform') || text.contains('/importData')) {
      findings.add('PDF contains potentially dangerous action markers (/Launch, /SubmitForm).');
      score += 30;
    }
    if (score == 0) {
      findings.add('PDF header verified; no script/action exploit markers in sampled content.');
    }
    return score;
  }

  double _shannonEntropy(List<int> data) {
    if (data.isEmpty) return 0;
    final counts = List<int>.filled(256, 0);
    for (final b in data) {
      counts[b & 0xff]++;
    }
    final len = data.length.toDouble();
    var entropy = 0.0;
    for (final c in counts) {
      if (c == 0) continue;
      final p = c / len;
      entropy -= p * (log(p) / ln2);
    }
    return entropy;
  }

  String latin1Safe(List<int> bytes) {
    final buf = StringBuffer();
    for (final b in bytes) {
      if (b >= 32 && b < 127) {
        buf.writeCharCode(b);
      } else {
        buf.write(' ');
      }
    }
    return buf.toString();
  }

  bool _isExecutableExtension(String ext) => _executableExtensions.contains(ext);

  String _guessMimeType(String ext) {
    switch (ext) {
      case 'apk':
        return 'application/vnd.android.package-archive';
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'zip':
        return 'application/zip';
      case 'txt':
        return 'text/plain';
      case 'exe':
        return 'application/x-msdownload';
      default:
        return 'application/octet-stream';
    }
  }

  AttachmentRecord _error(String id, String name, String path, int size, String msg) {
    return AttachmentRecord(
      id: id,
      fileName: name,
      filePath: path,
      mimeType: 'unknown',
      fileSize: size,
      scanStatus: 'error',
      resultCategory: RiskCategory.scanError,
      riskScore: 0,
      findings: [msg],
      scannedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }
}

enum MagicKind { image, pdf, zipContainer, peExecutable, elf, archive }

class _MagicInfo {
  final MagicKind kind;
  final String label;
  final String extHint;
  final bool verifiedSafeImage;

  _MagicInfo(this.kind, this.label, this.extHint, this.verifiedSafeImage);
}

class _ZipRisk {
  final int score;
  final bool confirmedMalicious;
  _ZipRisk({required this.score, required this.confirmedMalicious});
}
