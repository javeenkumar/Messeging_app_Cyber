import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import '../data/models/attachment_record.dart';
import '../data/models/risk_level.dart';

abstract class AntivirusScannerProvider {
  Future<Map<String, dynamic>?> scanFileRemotely(File file, String sha256);
}

class AttachmentScanner {
  final AntivirusScannerProvider? remoteProvider;

  AttachmentScanner({this.remoteProvider});

  // Maximum safe file size for local inspection: 250 MB (supports full-sized APKs, videos, docs)
  static const int maxFileSize = 250 * 1024 * 1024;

  // High-risk executable extensions
  static const Set<String> _executableExtensions = {
    'apk',
    'exe',
    'bat',
    'cmd',
    'msi',
    'vbs',
    'scr',
    'pif',
    'jar',
    'dex',
    'sh',
  };

  // Known dangerous MIME types
  static const Set<String> _executableMimeTypes = {
    'application/vnd.android.package-archive',
    'application/x-msdownload',
    'application/x-sh',
    'application/x-bat',
  };

  /// Analyzes a selected or shared file safely without loading entire large files into RAM.
  Future<AttachmentRecord> scanFile(File file) async {
    final fileName = p.basename(file.path);
    final extension = p.extension(file.path).toLowerCase().replaceAll('.', '');
    final id = 'att_${DateTime.now().millisecondsSinceEpoch}';

    if (!await file.exists()) {
      return AttachmentRecord(
        id: id,
        fileName: fileName,
        filePath: file.path,
        mimeType: 'unknown',
        fileSize: 0,
        scanStatus: 'error',
        resultCategory: RiskCategory.scanError,
        riskScore: 0,
        findings: ['File does not exist or access was denied by the OS.'],
        scannedAt: DateTime.now().millisecondsSinceEpoch,
      );
    }

    final fileSize = await file.length();
    if (fileSize > maxFileSize) {
      return AttachmentRecord(
        id: id,
        fileName: fileName,
        filePath: file.path,
        mimeType: 'oversized',
        fileSize: fileSize,
        scanStatus: 'not_scanned',
        resultCategory: RiskCategory.notScanned,
        riskScore: 0,
        findings: [
          'File exceeds the safe mobile inspection limit of 250 MB (${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB).'
        ],
        scannedAt: DateTime.now().millisecondsSinceEpoch,
      );
    }

    try {
      final findings = <String>[];
      int score = 0;

      // 1. Calculate SHA-256 checksum using streaming to prevent mobile out-of-memory crashes
      final digest = await sha256.bind(file.openRead()).single;
      final sha256Hash = digest.toString();

      // 2. Read only the first 4KB for magic byte / file signature inspection
      List<int> headerBytes = [];
      try {
        final sampleLength = min(fileSize, 4096);
        final stream = file.openRead(0, sampleLength);
        await for (final chunk in stream) {
          headerBytes.addAll(chunk);
          if (headerBytes.length >= sampleLength) break;
        }
      } catch (_) {
        headerBytes = await file.readAsBytes();
      }
      final detectedMagicType = _inspectMagicBytes(headerBytes);

      // 3. Double extension check (e.g. "invoice.pdf.apk" or "photo.jpg.exe")
      final nameLower = fileName.toLowerCase();
      final doubleExtMatch = RegExp(r'\.([a-z0-9]+)\.([a-z0-9]+)$').firstMatch(nameLower);
      if (doubleExtMatch != null) {
        final innerExt = doubleExtMatch.group(1);
        final outerExt = doubleExtMatch.group(2);
        if (_executableExtensions.contains(outerExt)) {
          findings.add('Deceptive double extension detected ("$fileName"). Masquerades as $innerExt but outer executable is $outerExt.');
          score += 45;
        }
      }

      // 4. Inspect file extension vs executable risks
      final mimeType = _guessMimeType(extension);
      if (_executableExtensions.contains(extension) || _executableMimeTypes.contains(mimeType)) {
        if (extension == 'apk') {
          findings.add('File is an Android Application Package (APK). Installing unverified APKs outside the Play Store poses high risk.');
          score += 40;
        } else {
          findings.add('File has an executable extension (.$extension) which may execute unauthorized code.');
          score += 50;
        }
      }

      // 5. Cross-check signature vs extension (MIME spoofing)
      if (detectedMagicType != null) {
        if (detectedMagicType == 'executable_pe' && extension != 'exe') {
          findings.add('File signature indicates a Windows Executable (MZ header) disguised with ".$extension" extension.');
          score += 60;
        } else if (detectedMagicType == 'apk_or_zip' && (extension == 'pdf' || extension == 'jpg' || extension == 'png')) {
          findings.add('File is a ZIP/APK container disguised as an image or PDF document.');
          score += 50;
        } else {
          findings.add('File signature verified as: $detectedMagicType.');
        }
      } else {
        findings.add('File header inspected (Standard binary or text format).');
      }

      // 6. Optional remote antivirus interface check
      if (remoteProvider != null) {
        try {
          final remoteResult = await remoteProvider!.scanFileRemotely(file, sha256Hash);
          if (remoteResult != null && remoteResult['isMalicious'] == true) {
            findings.add('External threat feed flagged this file hash.');
            score += 50;
          }
        } catch (_) {}
      }

      // Metadata note
      findings.add('Metadata inspection complete. Note: Local structural analysis is not a guarantee that a file is malware-free.');

      RiskCategory category;
      if (score >= 40) {
        category = RiskCategory.suspicious;
      } else if (score >= 20) {
        category = RiskCategory.caution;
      } else {
        category = RiskCategory.noThreatDetected;
      }

      return AttachmentRecord(
        id: id,
        fileName: fileName,
        filePath: file.path,
        mimeType: _guessMimeType(extension),
        fileSize: fileSize,
        scanStatus: 'completed',
        resultCategory: category,
        riskScore: score.clamp(0, 100),
        findings: findings,
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        sha256: sha256Hash,
      );
    } catch (e) {
      return AttachmentRecord(
        id: id,
        fileName: fileName,
        filePath: file.path,
        mimeType: 'unknown',
        fileSize: fileSize,
        scanStatus: 'error',
        resultCategory: RiskCategory.scanError,
        riskScore: 0,
        findings: ['Inspection error: ${e.toString()}'],
        scannedAt: DateTime.now().millisecondsSinceEpoch,
      );
    }
  }

  String? _inspectMagicBytes(List<int> bytes) {
    if (bytes.length < 4) return null;

    // PDF: %PDF- (0x25 0x50 0x44 0x46)
    if (bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46) {
      return 'PDF document';
    }

    // PNG: \x89PNG (0x89 0x50 0x4E 0x47)
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
      return 'PNG image';
    }

    // JPEG: 0xFF 0xD8 0xFF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return 'JPEG image';
    }

    // PK (ZIP / APK / DOCX / XLSX): 0x50 0x4B 0x03 0x04
    if (bytes[0] == 0x50 && bytes[1] == 0x4B && bytes[2] == 0x03 && bytes[3] == 0x04) {
      return 'apk_or_zip';
    }

    // Windows PE / DOS Executable: MZ (0x4D 0x5A)
    if (bytes[0] == 0x4D && bytes[1] == 0x5A) {
      return 'executable_pe';
    }

    // Linux ELF: 0x7F 'E' 'L' 'F'
    if (bytes[0] == 0x7F && bytes[1] == 0x45 && bytes[2] == 0x4C && bytes[3] == 0x46) {
      return 'Linux ELF executable';
    }

    return null;
  }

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
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'txt':
        return 'text/plain';
      case 'exe':
        return 'application/x-msdownload';
      default:
        return 'application/octet-stream';
    }
  }
}
