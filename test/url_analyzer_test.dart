import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/services/url_analyzer.dart';

void main() {
  late UrlAnalyzer urlAnalyzer;

  setUp(() {
    urlAnalyzer = UrlAnalyzer();
  });

  group('UrlAnalyzer Tests', () {
    test('Extracts single and multiple URLs safely', () {
      const text = 'Visit https://example.com and http://test.org/path?q=1.';
      final urls = urlAnalyzer.extractUrls(text);
      expect(urls.length, equals(2));
      expect(urls[0], equals('https://example.com'));
      expect(urls[1], equals('http://test.org/path?q=1'));
    });

    test('Identifies direct IP address in URL', () {
      final analysis = urlAnalyzer.analyzeUrl('http://192.168.1.1/admin');
      expect(analysis.isIpAddress, isTrue);
      expect(analysis.indicators.any((i) => i.contains('IP address')), isTrue);
      expect(analysis.riskScore, greaterThanOrEqualTo(40));
    });

    test('Identifies URL shorteners without marking as malicious on shortening alone', () {
      final analysis = urlAnalyzer.analyzeUrl('https://bit.ly/newsletter');
      expect(analysis.isShortener, isTrue);
      expect(analysis.indicators.any((i) => i.contains('URL shortener')), isTrue);
      // Ensure shortening alone does not produce extreme suspicious score
      expect(analysis.riskScore, lessThan(30));
    });

    test('Detects brand typosquatting or phishing subdomains', () {
      final analysis = urlAnalyzer.analyzeUrl('https://paypal.secure-login-update.top/account');
      expect(analysis.hasDeceptiveSubdomains, isTrue);
      expect(analysis.hasSuspiciousTld, isTrue);
      expect(analysis.riskScore, greaterThanOrEqualTo(50));
    });

    test('Legitimate brand domains are not flagged as deceptive', () {
      final analysis = urlAnalyzer.analyzeUrl('https://www.paypal.com/signin');
      expect(analysis.hasDeceptiveSubdomains, isFalse);
      expect(analysis.isIpAddress, isFalse);
    });
  });
}
