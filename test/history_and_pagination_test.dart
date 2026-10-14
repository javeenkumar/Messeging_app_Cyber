import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/data/models/risk_level.dart';
import 'package:safeshare/data/models/scan_record.dart';

void main() {
  group('ScanRecord Media & Serialization Tests', () {
    test('ScanRecord handles optional mediaPath properly in toMap and fromMap', () {
      final original = ScanRecord(
        id: 'test_123',
        sourceApp: 'WhatsApp',
        packageName: 'com.whatsapp',
        senderLabel: 'Security Team',
        messageText: 'Your account is under review: https://verify.com',
        receivedAt: 1700000000000,
        scannedAt: 1700000001000,
        resultCategory: RiskCategory.caution,
        riskScore: 35,
        matchedIndicators: ['Uses suspicious domain'],
        detectedUrls: ['https://verify.com'],
        scanStatus: 'completed',
        analysisSource: 'local_rules',
        explanation: 'Caution required.',
        notificationKey: 'key_123',
        mediaPath: '/cache/preview_123.jpg',
      );

      final map = original.toMap();
      expect(map['mediaPath'], equals('/cache/preview_123.jpg'));

      final restored = ScanRecord.fromMap(map);
      expect(restored.id, equals('test_123'));
      expect(restored.mediaPath, equals('/cache/preview_123.jpg'));
      expect(restored.hasMedia, isTrue);
    });

    test('ScanRecord hasMedia returns false when mediaPath is null or empty', () {
      final record = ScanRecord(
        id: 'test_no_media',
        sourceApp: 'Telegram',
        packageName: 'org.telegram.messenger',
        receivedAt: 1700000000000,
        scannedAt: 1700000001000,
        resultCategory: RiskCategory.noThreatDetected,
        riskScore: 0,
        matchedIndicators: [],
        detectedUrls: [],
        scanStatus: 'completed',
        analysisSource: 'local_rules',
        explanation: 'No threats detected.',
      );

      expect(record.hasMedia, isFalse);
      expect(record.mediaPath, isNull);
    });
  });
}
