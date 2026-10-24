import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/data/models/risk_level.dart';
import 'package:safeshare/services/attachment_scanner.dart';

void main() {
  late AttachmentScanner scanner;
  late Directory tempDir;

  setUp(() async {
    scanner = AttachmentScanner();
    tempDir = await Directory.systemTemp.createTemp('safeshare_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('AttachmentScanner classification', () {
    test('Non-existent file returns scan error', () async {
      final fakeFile = File('${tempDir.path}/nonexistent.pdf');
      final result = await scanner.scanFile(fakeFile);
      expect(result.resultCategory, equals(RiskCategory.scanError));
      expect(result.scanStatus, equals('error'));
    });

    test('Clean JPEG photo stays Safe (not Suspicious)', () async {
      final photo = File('${tempDir.path}/IMG_2024.jpg');
      // Minimal JPEG magic + padding that may contain incidental 0x50 0x4B-like noise mid-file
      final bytes = <int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10];
      bytes.addAll(List<int>.filled(200, 0x20));
      bytes.addAll([0x50, 0x4B, 0x01, 0x02]); // incidental bytes — must NOT trigger polyglot
      bytes.addAll([0xFF, 0xD9]);
      await photo.writeAsBytes(bytes);

      final result = await scanner.scanFile(photo);
      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.riskScore, lessThan(15));
    });

    test('Clean PNG image stays Safe', () async {
      final png = File('${tempDir.path}/photo.png');
      await png.writeAsBytes([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
        0x00, 0x00, 0x00, 0x0D,
      ]);
      final result = await scanner.scanFile(png);
      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
    });

    test('Valid benign PDF stays Safe', () async {
      final pdfFile = File('${tempDir.path}/annual_report.pdf');
      await pdfFile.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x35, 0x0A, 0x25]);

      final result = await scanner.scanFile(pdfFile);
      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.findings.any((f) => f.toLowerCase().contains('pdf')), isTrue);
    });

    test('Detects dangerous double extension', () async {
      final doubleExtFile = File('${tempDir.path}/urgent_invoice.pdf.apk');
      await doubleExtFile.writeAsBytes([0x50, 0x4B, 0x03, 0x04, 0x00, 0x00]);

      final result = await scanner.scanFile(doubleExtFile);
      expect(
        result.resultCategory == RiskCategory.suspicious ||
            result.resultCategory == RiskCategory.malicious ||
            result.resultCategory == RiskCategory.caution,
        isTrue,
      );
      expect(result.findings.any((f) => f.toLowerCase().contains('double extension')), isTrue);
    });

    test('PE disguised as PDF is Malicious', () async {
      final disguisedFile = File('${tempDir.path}/contract.pdf');
      await disguisedFile.writeAsBytes([0x4D, 0x5A, 0x90, 0x00, 0x03, 0x00]);

      final result = await scanner.scanFile(disguisedFile);
      expect(result.resultCategory, equals(RiskCategory.malicious));
      expect(result.findings.any((f) => f.contains('MZ')), isTrue);
    });

    test('ZIP disguised as JPEG is Malicious', () async {
      final spoof = File('${tempDir.path}/vacation.jpg');
      // Starts with ZIP local header, not JPEG — type spoofing
      await spoof.writeAsBytes([0x50, 0x4B, 0x03, 0x04, 0x14, 0x00, 0x00, 0x00]);
      final result = await scanner.scanFile(spoof);
      expect(
        result.resultCategory == RiskCategory.malicious ||
            result.resultCategory == RiskCategory.suspicious,
        isTrue,
      );
    });

    test('Extension-less WhatsApp-style cache still inspects by magic', () async {
      final cache = File('${tempDir.path}/WhatsApp Image 2024');
      await cache.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]);
      final result = await scanner.scanFile(cache);
      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.mimeType, equals('image/jpeg'));
    });

    test('Pre-download alerts match categories', () {
      expect(RiskCategory.noThreatDetected.preDownloadAlert, contains('Safe'));
      expect(RiskCategory.suspicious.preDownloadAlert, contains('Suspicious'));
      expect(RiskCategory.malicious.preDownloadAlert, contains('Malicious'));
      expect(RiskCategory.malicious.shouldBlockOpen, isTrue);
    });
  });
}
