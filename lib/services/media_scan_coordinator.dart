import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/models/attachment_record.dart';
import '../data/models/risk_level.dart';
import '../data/models/scan_record.dart';
import 'attachment_scanner.dart';
import 'threat_analyzer.dart';

/// Combines message-text threat analysis with on-disk media content scanning.
class MediaScanCoordinator {
  final AttachmentScanner _scanner;
  final ThreatAnalyzerInterface _threatAnalyzer;

  MediaScanCoordinator({
    AttachmentScanner? scanner,
    ThreatAnalyzerInterface? threatAnalyzer,
  })  : _scanner = scanner ?? AttachmentScanner(),
        _threatAnalyzer = threatAnalyzer ?? RuleBasedThreatAnalyzer();

  /// True when notification text implies an attachment/image/file.
  static bool looksLikeMediaMessage(String? text) {
    if (text == null || text.trim().isEmpty) return false;
    final lower = text.toLowerCase();
    if (RegExp(
      r'\.(jpg|jpeg|png|gif|webp|mp4|pdf|apk|zip|rar|doc|docx|xlsx|pptx)\b',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return true;
    }
    return lower.contains('photo') ||
        lower.contains('image') ||
        lower.contains('video') ||
        lower.contains('document') ||
        lower.contains('audio') ||
        lower.contains('voice message') ||
        lower.contains('gif') ||
        lower.contains('sticker') ||
        lower.contains('📷') ||
        lower.contains('📄') ||
        lower.contains('🎥') ||
        lower.contains('attachment') ||
        lower.contains('file received');
  }

  Future<ScanRecord> analyzeMessageAndMedia({
    required ScanRecord base,
    String? mediaPath,
    bool mediaPending = false,
  }) async {
    final textOutput = await _threatAnalyzer.analyze(
      text: base.messageText,
      sender: base.senderLabel,
      packageName: base.packageName,
      isHiddenPreview: base.isPreviewHidden,
    );

    final path = mediaPath ?? base.mediaPath;
    final hasPath = path != null && path.isNotEmpty && File(path).existsSync();

    // Waiting for WhatsApp/Telegram download → show Scanning…
    if (!hasPath && (mediaPending || looksLikeMediaMessage(base.messageText))) {
      return base.copyWith(
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        resultCategory: RiskCategory.notScanned,
        riskScore: textOutput.riskScore,
        matchedIndicators: [
          ...textOutput.matchedIndicators,
          'Scanning media from messaging app folder…',
        ],
        detectedUrls: textOutput.detectedUrls,
        scanStatus: 'scanning',
        analysisSource: 'local_rules+content',
        explanation:
            'Message received. Waiting for the file/image to finish downloading, then content scan will run automatically.',
        mediaPath: path,
      );
    }

    if (!hasPath) {
      return base.copyWith(
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        resultCategory: textOutput.resultCategory,
        riskScore: textOutput.riskScore,
        matchedIndicators: textOutput.matchedIndicators,
        detectedUrls: textOutput.detectedUrls,
        scanStatus: textOutput.scanStatus,
        analysisSource: textOutput.analysisSource,
        explanation: textOutput.explanation,
      );
    }

    // Content-scan the resolved file immediately
    AttachmentRecord? fileResult;
    try {
      fileResult = await _scanner.scanFile(File(path!));
    } catch (e) {
      debugPrint('Media content scan failed: $e');
    }

    if (fileResult == null || fileResult.scanStatus == 'error') {
      return base.copyWith(
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        resultCategory: textOutput.resultCategory,
        riskScore: textOutput.riskScore,
        matchedIndicators: [
          ...textOutput.matchedIndicators,
          'Media file found but content scan failed — text analysis only.',
        ],
        detectedUrls: textOutput.detectedUrls,
        scanStatus: textOutput.scanStatus,
        analysisSource: 'local_rules',
        explanation: textOutput.explanation,
        mediaPath: path,
      );
    }

    final mergedCategory = _mergeCategories(
      textOutput.resultCategory,
      fileResult.resultCategory,
    );
    final mergedScore =
        (textOutput.riskScore + fileResult.riskScore).clamp(0, 100).toInt();
    final indicators = <String>[
      ...textOutput.matchedIndicators,
      ...fileResult.findings.where((f) => !f.toLowerCase().contains('metadata')),
    ];

    return base.copyWith(
      scannedAt: DateTime.now().millisecondsSinceEpoch,
      resultCategory: mergedCategory,
      riskScore: mergedScore,
      matchedIndicators: indicators,
      detectedUrls: textOutput.detectedUrls,
      scanStatus: 'completed',
      analysisSource: 'local_rules+content',
      explanation: _buildExplanation(mergedCategory, fileResult),
      mediaPath: path,
    );
  }

  RiskCategory _mergeCategories(RiskCategory text, RiskCategory file) {
    int rank(RiskCategory c) {
      switch (c) {
        case RiskCategory.malicious:
          return 5;
        case RiskCategory.suspicious:
          return 4;
        case RiskCategory.caution:
          return 3;
        case RiskCategory.scanError:
          return 2;
        case RiskCategory.notScanned:
          return 1;
        case RiskCategory.noThreatDetected:
          return 0;
      }
    }

    return rank(file) >= rank(text) ? file : text;
  }

  String _buildExplanation(RiskCategory category, AttachmentRecord file) {
    switch (category) {
      case RiskCategory.malicious:
        return 'Malicious content detected in the received file (${file.fileName}). Do not open or install it.';
      case RiskCategory.suspicious:
        return 'File content scan found unusual or risky patterns in ${file.fileName}. Proceed with caution.';
      case RiskCategory.caution:
        return 'Minor notes from file inspection of ${file.fileName}. Review findings before opening.';
      case RiskCategory.noThreatDetected:
        return 'Message text and file content (${file.fileName}) show no known threats. File appears Safe.';
      default:
        return 'Content scan finished for ${file.fileName}.';
    }
  }
}
