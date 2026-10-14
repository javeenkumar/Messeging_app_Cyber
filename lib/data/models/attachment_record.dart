import 'dart:convert';
import 'risk_level.dart';

class AttachmentRecord {
  final String id;
  final String fileName;
  final String? filePath;
  final String mimeType;
  final int fileSize;
  final String scanStatus; // 'completed', 'not_scanned', 'error'
  final RiskCategory resultCategory;
  final int riskScore;
  final List<String> findings;
  final int scannedAt;
  final String? sha256;

  AttachmentRecord({
    required this.id,
    required this.fileName,
    this.filePath,
    required this.mimeType,
    required this.fileSize,
    required this.scanStatus,
    required this.resultCategory,
    required this.riskScore,
    required this.findings,
    required this.scannedAt,
    this.sha256,
  });

  DateTime get scannedDateTime => DateTime.fromMillisecondsSinceEpoch(scannedAt);

  String get formattedFileSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'mimeType': mimeType,
      'fileSize': fileSize,
      'scanStatus': scanStatus,
      'resultCategory': resultCategory.name,
      'riskScore': riskScore,
      'findings': jsonEncode(findings),
      'scannedAt': scannedAt,
      'sha256': sha256,
    };
  }

  factory AttachmentRecord.fromMap(Map<String, dynamic> map) {
    List<String> parseList(dynamic value) {
      if (value == null) return [];
      if (value is List) return value.map((e) => e.toString()).toList();
      try {
        final decoded = jsonDecode(value.toString());
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return [];
    }

    return AttachmentRecord(
      id: map['id']?.toString() ?? '',
      fileName: map['fileName']?.toString() ?? 'unknown_file',
      filePath: map['filePath']?.toString(),
      mimeType: map['mimeType']?.toString() ?? 'application/octet-stream',
      fileSize: (map['fileSize'] as num?)?.toInt() ?? 0,
      scanStatus: map['scanStatus']?.toString() ?? 'completed',
      resultCategory: RiskCategory.fromString(map['resultCategory']?.toString()),
      riskScore: (map['riskScore'] as num?)?.toInt() ?? 0,
      findings: parseList(map['findings']),
      scannedAt: (map['scannedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      sha256: map['sha256']?.toString(),
    );
  }
}
