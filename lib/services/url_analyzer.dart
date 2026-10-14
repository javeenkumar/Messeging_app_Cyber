class UrlAnalysisResult {
  final String url;
  final String? host;
  final bool isIpAddress;
  final bool isShortener;
  final bool hasSuspiciousTld;
  final bool hasDeceptiveSubdomains;
  final bool hasCredentialKeywords;
  final List<String> indicators;
  final int riskScore; // 0 - 100
  final String? reputationStatus; // 'safe', 'malicious', 'unknown'
  final String analysisSource; // 'local_heuristic', 'safe_browsing_api'

  UrlAnalysisResult({
    required this.url,
    this.host,
    required this.isIpAddress,
    required this.isShortener,
    required this.hasSuspiciousTld,
    required this.hasDeceptiveSubdomains,
    required this.hasCredentialKeywords,
    required this.indicators,
    required this.riskScore,
    this.reputationStatus,
    this.analysisSource = 'local_heuristic',
  });
}

abstract class UrlReputationProvider {
  Future<String?> checkReputation(String url);
}

/// Fallback or mock provider for future external threat intelligence APIs (e.g. Google Safe Browsing / FastAPI backend).
class SafeBrowsingReputationProvider implements UrlReputationProvider {
  final String? apiKey;
  final String? backendEndpoint;

  SafeBrowsingReputationProvider({this.apiKey, this.backendEndpoint});

  @override
  Future<String?> checkReputation(String url) async {
    // When no backend or key is provided, gracefully return null without error
    if (backendEndpoint == null && apiKey == null) {
      return null;
    }
    // Network query with timeout and safe fallback would be routed here
    return 'unknown';
  }
}

class UrlAnalyzer {
  final UrlReputationProvider? reputationProvider;

  UrlAnalyzer({this.reputationProvider});

  static final RegExp _urlRegex = RegExp(
    r'(https?:\/\/(?:www\.|(?!www))[a-zA-Z0-9][a-zA-Z0-9-]+[a-zA-Z0-9]\.[^\s]{2,}|www\.[a-zA-Z0-9][a-zA-Z0-9-]+[a-zA-Z0-9]\.[^\s]{2,}|https?:\/\/[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}(?::[0-9]{1,5})?(?:\/[^\s]*)?)',
    caseSensitive: false,
  );

  static final RegExp _ipRegex = RegExp(r'^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$');

  static final Set<String> _commonShorteners = {
    'bit.ly',
    'tinyurl.com',
    't.co',
    'goo.gl',
    'cutt.ly',
    'is.gd',
    'ow.ly',
    'buff.ly',
    'rb.gy',
    'shorturl.at',
    'tiny.cc',
  };

  static final Set<String> _suspiciousTlds = {
    'xyz',
    'top',
    'buzz',
    'click',
    'cam',
    'work',
    'tk',
    'ml',
    'ga',
    'cf',
    'gq',
    'rest',
    'fit',
    'country',
    'surf',
  };

  static final List<String> _credentialKeywords = [
    'login',
    'signin',
    'verify',
    'account-update',
    'banking',
    'secure',
    'password-reset',
    'authenticate',
    'confirm-identity',
    'wallet-connect',
    'recover-account',
  ];

  static final List<String> _targetedBrands = [
    'paypal',
    'whatsapp',
    'netflix',
    'amazon',
    'google',
    'apple',
    'facebook',
    'bankofamerica',
    'chase',
    'wellsfargo',
  ];

  /// Extracts all URLs from message text safely.
  List<String> extractUrls(String text) {
    if (text.isEmpty) return [];
    final matches = _urlRegex.allMatches(text);
    final urls = <String>[];
    for (final m in matches) {
      final raw = m.group(0);
      if (raw != null) {
        // Strip trailing punctuation like period or comma
        final clean = raw.replaceAll(RegExp(r'[\.,;!?\)\]]+$'), '');
        if (clean.isNotEmpty && !urls.contains(clean)) {
          urls.add(clean);
        }
      }
    }
    return urls;
  }

  /// Evaluates an individual URL with heuristic checks.
  UrlAnalysisResult analyzeUrl(String url) {
    String formattedUrl = url;
    if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
      formattedUrl = 'https://$formattedUrl';
    }

    final uri = Uri.tryParse(formattedUrl);
    final host = uri?.host.toLowerCase() ?? '';
    final path = uri?.path.toLowerCase() ?? '';
    final query = uri?.query.toLowerCase() ?? '';

    final indicators = <String>[];
    int score = 0;

    // Check IP address host
    final isIp = _ipRegex.hasMatch(host);
    if (isIp) {
      indicators.add('URL points directly to an IP address instead of a domain name.');
      score += 40;
    }

    // Check shortener
    final isShortener = _commonShorteners.contains(host);
    if (isShortener) {
      // Per instructions: "Never treat a URL as malicious based on URL shortening alone."
      indicators.add('Uses a URL shortener, which conceals the destination.');
      score += 15;
    }

    // Check suspicious TLD
    final parts = host.split('.');
    final tld = parts.length > 1 ? parts.last : '';
    final hasSuspiciousTld = _suspiciousTlds.contains(tld);
    if (hasSuspiciousTld) {
      indicators.add('Uses high-risk top-level domain (.$tld).');
      score += 25;
    }

    // Check deceptive brand names in subdomains or non-canonical hosts (typo-squatting)
    bool hasDeceptiveSubdomain = false;
    for (final brand in _targetedBrands) {
      if (host.contains(brand)) {
        // Legitimate domain ends with brand.com, brand.org, etc.
        final isLegitimate = host == '$brand.com' ||
            host == 'www.$brand.com' ||
            host.endsWith('.$brand.com') ||
            host == '$brand.net' ||
            host == 'www.$brand.net';
        if (!isLegitimate) {
          indicators.add('Suspicious domain mimicking brand name "$brand".');
          hasDeceptiveSubdomain = true;
          score += 35;
          break;
        }
      }
    }

    // Check excessive subdomains
    if (parts.length > 4 && !isIp) {
      indicators.add('Excessive subdomains detected (${parts.length - 2} levels).');
      score += 15;
    }

    // Check credential keywords in path or query on unverified hosts
    bool hasCreds = false;
    for (final kw in _credentialKeywords) {
      if (path.contains(kw) || query.contains(kw)) {
        hasCreds = true;
        indicators.add('URL path or parameter requests "$kw".');
        score += 20;
        break;
      }
    }

    return UrlAnalysisResult(
      url: url,
      host: host.isNotEmpty ? host : null,
      isIpAddress: isIp,
      isShortener: isShortener,
      hasSuspiciousTld: hasSuspiciousTld,
      hasDeceptiveSubdomains: hasDeceptiveSubdomain,
      hasCredentialKeywords: hasCreds,
      indicators: indicators,
      riskScore: score.clamp(0, 100),
    );
  }
}
