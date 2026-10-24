/// App-wide string constants and disclaimers.
class AppStrings {
  AppStrings._();

  static const String appName = 'SafeShare';
  static const String appTagline = 'AI-Powered Message Scam Detection';
  static const String projectVersion = '1.0.3 (Production Release)';

  // Result Labels
  static const String labelMalicious = 'Malicious';
  static const String labelSuspicious = 'Suspicious';
  static const String labelCaution = 'Caution';
  static const String labelSafe = 'Safe';
  static const String labelNoKnownThreat = 'Safe';
  static const String labelNotScanned = 'Not scanned';
  static const String labelScanning = 'Scanning…';
  static const String labelScanError = 'Scan error';

  // Disclaimers
  static const String safeDisclaimer =
      'SafeShare analyzes indicators based on local heuristics. A clean status does not guarantee a message is safe, and a high score is an estimate, not definitive proof of a scam.';
  static const String privacyNotice =
      'All notifications and files are analyzed locally on your device. SafeShare never sends your private messages to any external server without your explicit consent.';
  static const String hiddenContentNotice =
      'Android did not expose message text in this notification preview (e.g. "New message"). Content is unavailable for scanning.';
}
