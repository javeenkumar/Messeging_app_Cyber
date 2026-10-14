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

  group('AttachmentScanner Tests', () {
    test('Non-existent file returns scan error', () async {
      final fakeFile = File('${tempDir.path}/nonexistent.pdf');
      final result = await scanner.scanFile(fakeFile);
      expect(result.resultCategory, equals(RiskCategory.scanError));
      expect(result.scanStatus, equals('error'));
    });

    test('Detects dangerous double extension (e.g. invoice.pdf.apk)', () async {
      final doubleExtFile = File('${tempDir.path}/urgent_invoice.pdf.apk');
      // Write APK magic bytes (PK\x03\x04)
      await doubleExtFile.writeAsBytes([0x50, 0x4B, 0x03, 0x04, 0x00, 0x00]);

      final result = await scanner.scanFile(doubleExtFile);
      expect(
        result.resultCategory == RiskCategory.suspicious || result.resultCategory == RiskCategory.caution,
        isTrue,
      );
      expect(result.findings.any((f) => f.contains('double extension')), isTrue);
      expect(result.sha256, isNotNull);
    });

    test('Valid benign PDF file inspection', () async {
      final pdfFile = File('${tempDir.path}/annual_report.pdf');
      // Write PDF magic bytes (%PDF-)
      await pdfFile.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x35]);

      final result = await scanner.scanFile(pdfFile);
      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.findings.any((f) => f.contains('PDF document')), isTrue);
    });

    test('Executables masquerading with mismatched headers', () async {
      final disguisedFile = File('${tempDir.path}/contract.pdf');
      // Write Windows MZ header disguised as PDF
      await disguisedFile.writeAsBytes([0x4D, 0x5A, 0x90, 0x00, 0x03, 0x00]);

      final result = await scanner.scanFile(disguisedFile);
      expect(result.resultCategory, equals(RiskCategory.suspicious));
      expect(result.findings.any((f) => f.contains('MZ header')), isTrue);
    });
  });
}
