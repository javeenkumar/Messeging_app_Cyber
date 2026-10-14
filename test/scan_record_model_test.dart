import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/data/models/attachment_record.dart';
import 'package:safeshare/data/models/risk_level.dart';
import 'package:safeshare/data/models/scan_record.dart';

void main() {
  group('Data Model Serialization Tests', () {
    test('ScanRecord serialization and deserialization roundtrip', () {
      final original = ScanRecord(
        id: 'rec_101',
        sourceApp: 'WhatsApp',
        packageName: 'com.whatsapp',
        senderLabel: 'Security Team',
        messageText: 'Your verification OTP is 552190.',
        receivedAt: 1700000000000,
        scannedAt: 1700000001000,
        resultCategory: RiskCategory.caution,
        riskScore: 45,
        matchedIndicators: ['Requests a one-time password (OTP)'],
        detectedUrls: ['https://verify.site'],
        scanStatus: 'completed',
        analysisSource: 'local_rules',
        explanation: 'One indicator requires attention.',
        notificationKey: 'key_123',
      );

      final map = original.toMap();
      final reconstructed = ScanRecord.fromMap(map);

      expect(reconstructed.id, equals(original.id));
      expect(reconstructed.sourceApp, equals(original.sourceApp));
      expect(reconstructed.senderLabel, equals(original.senderLabel));
      expect(reconstructed.messageText, equals(original.messageText));
      expect(reconstructed.resultCategory, equals(original.resultCategory));
      expect(reconstructed.riskScore, equals(original.riskScore));
      expect(reconstructed.matchedIndicators, equals(original.matchedIndicators));
      expect(reconstructed.detectedUrls, equals(original.detectedUrls));
      expect(reconstructed.notificationKey, equals(original.notificationKey));
    });

    test('AttachmentRecord formatting and map conversion', () {
      final attachment = AttachmentRecord(
        id: 'att_202',
        fileName: 'sample_statement.pdf',
        mimeType: 'application/pdf',
        fileSize: 2048576, // ~1.95 MB
        scanStatus: 'completed',
        resultCategory: RiskCategory.noThreatDetected,
        riskScore: 0,
        findings: ['File signature verified as PDF document.'],
        scannedAt: 1700000000000,
        sha256: 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );

      expect(attachment.formattedFileSize, equals('1.95 MB'));
      final map = attachment.toMap();
      final fromMap = AttachmentRecord.fromMap(map);
      expect(fromMap.fileName, equals('sample_statement.pdf'));
      expect(fromMap.sha256, equals(attachment.sha256));
    });
  });
}
