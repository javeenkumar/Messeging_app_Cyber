import 'dart:convert';
import 'risk_level.dart';

class ScanRecord {
  final String id;
  final String sourceApp;
  final String packageName;
  final String? senderLabel;
  final String? messageText;
  final int receivedAt;
  final int scannedAt;
  final RiskCategory resultCategory;
  final int riskScore;
  final List<String> matchedIndicators;
  final List<String> detectedUrls;
  final String scanStatus; // 'completed', 'not_scanned', 'pending', 'error'
  final String analysisSource; // 'local_rules', 'external_api', 'ml_classifier'
  final String explanation;
  final String? notificationKey; // For deduplication
  final String? mediaPath; // Optional path to local preview image/file if exposed

  ScanRecord({
    required this.id,
    required this.sourceApp,
    required this.packageName,
    this.senderLabel,
    this.messageText,
    required this.receivedAt,
    required this.scannedAt,
    required this.resultCategory,
    required this.riskScore,
    required this.matchedIndicators,
    required this.detectedUrls,
    required this.scanStatus,
    required this.analysisSource,
    required this.explanation,
    this.notificationKey,
    this.mediaPath,
  });

  DateTime get receivedDateTime => DateTime.fromMillisecondsSinceEpoch(receivedAt);
  DateTime get scannedDateTime => DateTime.fromMillisecondsSinceEpoch(scannedAt);

  bool get isPreviewHidden =>
      messageText == null ||
      messageText!.trim().isEmpty ||
      (scanStatus == 'not_scanned' &&
          (matchedIndicators.contains('Hidden notification preview') ||
              matchedIndicators.contains('Empty notification content')));

  bool get hasMedia => mediaPath != null && mediaPath!.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sourceApp': sourceApp,
      'packageName': packageName,
      'senderLabel': senderLabel,
      'messageText': messageText,
      'receivedAt': receivedAt,
      'scannedAt': scannedAt,
      'resultCategory': resultCategory.name,
      'riskScore': riskScore,
      'matchedIndicators': jsonEncode(matchedIndicators),
      'detectedUrls': jsonEncode(detectedUrls),
      'scanStatus': scanStatus,
      'analysisSource': analysisSource,
      'explanation': explanation,
      'notificationKey': notificationKey,
      'mediaPath': mediaPath,
    };
  }

  factory ScanRecord.fromMap(Map<String, dynamic> map) {
    List<String> parseList(dynamic value) {
      if (value == null) return [];
      if (value is List) return value.map((e) => e.toString()).toList();
      try {
        final decoded = jsonDecode(value.toString());
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return [];
    }

    return ScanRecord(
      id: map['id']?.toString() ?? '',
      sourceApp: map['sourceApp']?.toString() ?? 'Messaging App',
      packageName: map['packageName']?.toString() ?? '',
      senderLabel: map['senderLabel']?.toString(),
      messageText: map['messageText']?.toString(),
      receivedAt: (map['receivedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      scannedAt: (map['scannedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      resultCategory: RiskCategory.fromString(map['resultCategory']?.toString()),
      riskScore: (map['riskScore'] as num?)?.toInt() ?? 0,
      matchedIndicators: parseList(map['matchedIndicators']),
      detectedUrls: parseList(map['detectedUrls']),
      scanStatus: map['scanStatus']?.toString() ?? 'completed',
      analysisSource: map['analysisSource']?.toString() ?? 'local_rules',
      explanation: map['explanation']?.toString() ?? 'No configured indicators detected.',
      notificationKey: map['notificationKey']?.toString(),
      mediaPath: map['mediaPath']?.toString(),
    );
  }

  ScanRecord copyWith({
    String? id,
    String? sourceApp,
    String? packageName,
    String? senderLabel,
    String? messageText,
    int? receivedAt,
    int? scannedAt,
    RiskCategory? resultCategory,
    int? riskScore,
    List<String>? matchedIndicators,
    List<String>? detectedUrls,
    String? scanStatus,
    String? analysisSource,
    String? explanation,
    String? notificationKey,
    String? mediaPath,
  }) {
    return ScanRecord(
      id: id ?? this.id,
      sourceApp: sourceApp ?? this.sourceApp,
      packageName: packageName ?? this.packageName,
      senderLabel: senderLabel ?? this.senderLabel,
      messageText: messageText ?? this.messageText,
      receivedAt: receivedAt ?? this.receivedAt,
      scannedAt: scannedAt ?? this.scannedAt,
      resultCategory: resultCategory ?? this.resultCategory,
      riskScore: riskScore ?? this.riskScore,
      matchedIndicators: matchedIndicators ?? this.matchedIndicators,
      detectedUrls: detectedUrls ?? this.detectedUrls,
      scanStatus: scanStatus ?? this.scanStatus,
      analysisSource: analysisSource ?? this.analysisSource,
      explanation: explanation ?? this.explanation,
      notificationKey: notificationKey ?? this.notificationKey,
      mediaPath: mediaPath ?? this.mediaPath,
    );
  }
}
