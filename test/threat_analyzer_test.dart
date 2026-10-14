import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/data/models/risk_level.dart';
import 'package:safeshare/services/threat_analyzer.dart';

void main() {
  late RuleBasedThreatAnalyzer analyzer;

  setUp(() {
    analyzer = RuleBasedThreatAnalyzer();
  });

  group('SafeShare ThreatAnalyzer Tests', () {
    test('1. Normal conversation message is NOT classified as malicious', () async {
      const message = 'Hey John, hope you are doing well! Are we still meeting for lunch tomorrow at 1:00 PM?';
      final result = await analyzer.analyze(
        text: message,
        sender: 'John',
        packageName: 'com.whatsapp',
      );

      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.riskScore, lessThan(20));
      expect(result.matchedIndicators, isEmpty);
    });

    test('2. Normal conversation containing a benign link is NOT classified as malicious', () async {
      const message = 'Here is the restaurant website for dinner: https://www.google.com/maps/place/central-park. See you there!';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Alice',
        packageName: 'com.whatsapp',
      );

      expect(result.resultCategory, equals(RiskCategory.noThreatDetected));
      expect(result.detectedUrls, contains('https://www.google.com/maps/place/central-park'));
    });

    test('3. Password and OTP request is flagged as Suspicious', () async {
      const message = 'WhatsApp Security Alert: Please reply with your 6-digit verification code or OTP immediately to verify your identity.';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Support',
        packageName: 'com.whatsapp',
      );

      expect(
        result.resultCategory == RiskCategory.suspicious || result.resultCategory == RiskCategory.caution,
        isTrue,
      );
      expect(result.matchedIndicators.any((i) => i.toLowerCase().contains('otp') || i.toLowerCase().contains('code')), isTrue);
      expect(result.riskScore, greaterThanOrEqualTo(40));
    });

    test('4. Suspicious urgent payment demand and account suspension', () async {
      const message = 'FINAL NOTICE: Your bank account will be suspended in 24 hours. Immediate urgent payment required to avoid legal action!';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Bank Alert',
        packageName: 'com.google.android.apps.messaging',
      );

      expect(result.resultCategory, equals(RiskCategory.suspicious));
      expect(result.matchedIndicators.any((i) => i.contains('urgent') || i.contains('penalty')), isTrue);
      expect(result.riskScore, greaterThanOrEqualTo(50));
    });

    test('5. Fake prize and lottery claim', () async {
      const message = 'Congratulations! You have won \$50,000 in our exclusive international lottery. Claim your cash reward at https://bit.ly/cash-claim';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Lottery Commission',
        packageName: 'com.whatsapp',
      );

      expect(
        result.resultCategory == RiskCategory.suspicious || result.resultCategory == RiskCategory.caution,
        isTrue,
      );
      expect(result.matchedIndicators.any((i) => i.contains('lottery') || i.contains('won')), isTrue);
    });

    test('6. Suspicious raw IP address URL with credential keyword', () async {
      const message = 'Please confirm identity: http://192.168.1.100/login/verify-account';
      final result = await analyzer.analyze(
        text: message,
        sender: 'IT Admin',
        packageName: 'com.whatsapp',
      );

      expect(result.resultCategory, equals(RiskCategory.suspicious));
      expect(result.matchedIndicators.any((i) => i.contains('IP address')), isTrue);
      expect(result.detectedUrls, contains('http://192.168.1.100/login/verify-account'));
    });

    test('7. Untrusted APK download prompt', () async {
      const message = 'Your security certificate is outdated. Install this apk immediately from http://update-secure.top/safe-update.apk';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Security Update',
        packageName: 'com.whatsapp',
      );

      expect(result.resultCategory, equals(RiskCategory.suspicious));
      expect(result.matchedIndicators.any((i) => i.contains('APK')), isTrue);
    });

    test('8. Empty notification text is labelled as Not Scanned', () async {
      final result = await analyzer.analyze(
        text: '',
        sender: 'WhatsApp',
        packageName: 'com.whatsapp',
      );

      expect(result.resultCategory, equals(RiskCategory.notScanned));
      expect(result.scanStatus, equals('not_scanned'));
      expect(result.explanation.contains('unavailable'), isTrue);
    });

    test('9. Hidden notification preview is marked as Not Scanned honestly', () async {
      final result = await analyzer.analyze(
        text: '3 new messages',
        sender: 'WhatsApp',
        packageName: 'com.whatsapp',
        isHiddenPreview: true,
      );

      expect(result.resultCategory, equals(RiskCategory.notScanned));
      expect(result.scanStatus, equals('not_scanned'));
    });

    test('10. Message with multiple URLs correctly extracts and evaluates each', () async {
      const message = 'Check out http://10.0.0.1/verify and also the official docs at https://flutter.dev and http://bit.ly/update';
      final result = await analyzer.analyze(
        text: message,
        sender: 'Sender',
        packageName: 'com.whatsapp',
      );

      expect(result.detectedUrls.length, equals(3));
      expect(result.matchedIndicators.any((i) => i.contains('IP address')), isTrue);
    });
  });
}
