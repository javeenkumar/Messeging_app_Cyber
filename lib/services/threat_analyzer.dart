import '../data/models/risk_level.dart';
import 'url_analyzer.dart';

abstract class ThreatAnalyzerInterface {
  Future<ThreatAnalysisOutput> analyze({
    required String? text,
    String? sender,
    String? packageName,
    bool isHiddenPreview = false,
  });
}

class ThreatAnalysisOutput {
  final RiskCategory resultCategory;
  final int riskScore; // 0 - 100
  final List<String> matchedIndicators;
  final List<String> detectedUrls;
  final String scanStatus; // 'completed', 'not_scanned', 'error'
  final String analysisSource; // 'local_rules', 'ml_classifier', 'external_api'
  final String explanation;

  ThreatAnalysisOutput({
    required this.resultCategory,
    required this.riskScore,
    required this.matchedIndicators,
    required this.detectedUrls,
    required this.scanStatus,
    required this.analysisSource,
    required this.explanation,
  });
}

class RuleBasedThreatAnalyzer implements ThreatAnalyzerInterface {
  final UrlAnalyzer urlAnalyzer;

  RuleBasedThreatAnalyzer({UrlAnalyzer? urlAnalyzer})
      : urlAnalyzer = urlAnalyzer ?? UrlAnalyzer();

  // Keyword rules and their weights
  static final List<_ScamRule> _rules = [
    // 1. Password & OTP requests (Critical indicator)
    _ScamRule(
      id: 'rule_credentials_otp',
      category: 'Credentials / OTP',
      description: 'Requests a one-time password (OTP), security code, or password.',
      weight: 45,
      patterns: [
        RegExp(r'\b(otp|one-time\s+password|verification\s+code|6-digit\s+code|security\s+code)\b', caseSensitive: false),
        RegExp(r'\b(send|share|tell|forward|enter)\s+(your\s+)?(otp|code|pin|password)\b', caseSensitive: false),
        RegExp(r'\b(atm\s+pin|cvv|online\s+banking\s+password|recovery\s+phrase|seed\s+phrase)\b', caseSensitive: false),
      ],
    ),

    // 2. Urgent payment demands and threats
    _ScamRule(
      id: 'rule_urgent_payment',
      category: 'Urgency & Payment Pressure',
      description: 'Uses urgent language demanding immediate payment or action under threat of penalty.',
      weight: 30,
      patterns: [
        RegExp(r'\b(urgent\s+payment|pay\s+immediately|within\s+24\s+hours|final\s+(notice|warning)|avoid\s+legal\s+action)\b', caseSensitive: false),
        RegExp(r'\b(penalty\s+fee|immediate\s+transfer|pay\s+now\s+to\s+prevent)\b', caseSensitive: false),
      ],
    ),

    // 3. Fake prize and lottery claims
    _ScamRule(
      id: 'rule_fake_prize',
      category: 'Lottery / Prize Bait',
      description: 'Claims you have won a lottery, cash prize, or unexpected reward.',
      weight: 35,
      patterns: [
        RegExp(r'\b(you\s+(have\s+)?won|lottery\s+winner|congratulations\s+you\s+won|claim\s+your\s+prize)\b', caseSensitive: false),
        RegExp(r'\b(selected\s+(to\s+receive|for)\s+(\$|usd|cash|prize)|cash\s+reward\s+waiting)\b', caseSensitive: false),
        RegExp(r'\b(exclusive\s+giveaway\s+winner|claim\s+free\s+gift)\b', caseSensitive: false),
      ],
    ),

    // 4. Delivery and customs impersonation fees
    _ScamRule(
      id: 'rule_delivery_impersonation',
      category: 'Impersonation / Delivery Scam',
      description: 'Impersonates a delivery courier requesting unexpected customs, clearance, or redelivery fees.',
      weight: 30,
      patterns: [
        RegExp(r'\b(parcel\s+(delivery\s+)?pending|customs\s+(clearance\s+)?fee|redelivery\s+fee)\b', caseSensitive: false),
        RegExp(r'\b(package\s+(cannot\s+be\s+delivered|on\s+hold)|update\s+delivery\s+address)\b', caseSensitive: false),
        RegExp(r'\b(usps|fedex|dhl|ups|royal\s+mail)\s+(package|delivery|parcel|tracking)\b', caseSensitive: false),
      ],
    ),

    // 5. Threatening account deactivation
    _ScamRule(
      id: 'rule_account_threat',
      category: 'Account Suspension Threat',
      description: 'Threatens immediate deactivation or restriction of your bank or messaging account.',
      weight: 25,
      patterns: [
        RegExp(r'\b((bank\s+)?account\s+(will\s+be\s+)?(suspended|blocked|terminated|closed|restricted)|unauthorized\s+transaction\s+detected)\b', caseSensitive: false),
        RegExp(r'\b(verify\s+your\s+identity\s+within\s+\d+\s+hours|avoid\s+permanent\s+closure)\b', caseSensitive: false),
      ],
    ),

    // 6. Untrusted APK or app download requests
    _ScamRule(
      id: 'rule_untrusted_apk',
      category: 'Untrusted Application / APK',
      description: 'Requests downloading or installing an APK or software from an unverified link.',
      weight: 40,
      patterns: [
        RegExp(r'\b(install\s+this\s+apk|download\s+apk|safe-update\.apk|update\.apk|enable\s+unknown\s+sources)\b', caseSensitive: false),
        RegExp(r'\b(download\s+our\s+security\s+app\s+from\s+link|install\s+support\s+tool)\b', caseSensitive: false),
      ],
    ),

    // 7. Money transfer, crypto, unexpected fees
    _ScamRule(
      id: 'rule_money_transfer',
      category: 'Unverified Money Transfer / Crypto',
      description: 'Requests transferring funds, crypto, or paying unexpected upfront fees.',
      weight: 25,
      patterns: [
        RegExp(r'\b(wire\s+money|send\s+bitcoin|crypto\s+transfer|upfront\s+processing\s+fee)\b', caseSensitive: false),
        RegExp(r'\b(send\s+gift\s+cards?|itunes\s+card|steam\s+wallet\s+code)\b', caseSensitive: false),
      ],
    ),
  ];

  @override
  Future<ThreatAnalysisOutput> analyze({
    required String? text,
    String? sender,
    String? packageName,
    bool isHiddenPreview = false,
  }) async {
    // 1. Handle unavailable or hidden content
    if (isHiddenPreview || text == null || text.trim().isEmpty) {
      return ThreatAnalysisOutput(
        resultCategory: RiskCategory.notScanned,
        riskScore: 0,
        matchedIndicators: ['Notification preview was hidden or empty'],
        detectedUrls: [],
        scanStatus: 'not_scanned',
        analysisSource: 'local_rules',
        explanation: 'Android did not expose message text in this notification preview (e.g. "New message"). Content is unavailable for scanning.',
      );
    }

    try {
      final matchedIndicators = <String>[];
      int totalScore = 0;

      // 2. Scan language rules
      for (final rule in _rules) {
        for (final pattern in rule.patterns) {
          if (pattern.hasMatch(text)) {
            matchedIndicators.add(rule.description);
            totalScore += rule.weight;
            break; // Matched this rule once, move to next rule
          }
        }
      }

      // 3. Extract and analyze URLs
      final detectedUrls = urlAnalyzer.extractUrls(text);
      int highestUrlRisk = 0;

      for (final url in detectedUrls) {
        final analysis = urlAnalyzer.analyzeUrl(url);
        if (analysis.riskScore > highestUrlRisk) {
          highestUrlRisk = analysis.riskScore;
        }
        for (final ind in analysis.indicators) {
          if (!matchedIndicators.contains(ind)) {
            matchedIndicators.add(ind);
          }
        }
      }

      // Incorporate URL score
      if (highestUrlRisk > 0) {
        totalScore += highestUrlRisk;
      }

      // Clamp score to 0 - 100
      final calculatedScore = totalScore.clamp(0, 100);

      // Determine result category strictly according to guidelines:
      // Suspicious: several strong indicators or high score >= 50
      // Caution: one or more indicators require attention (score >= 20)
      // No known threat detected: no configured indicator was found
      RiskCategory category;
      String explanation;

      if (calculatedScore >= 50 || matchedIndicators.length >= 3) {
        category = RiskCategory.suspicious;
        explanation = 'Several strong threat indicators detected (${matchedIndicators.length} indicators found). Exercise extreme caution; do not share credentials or click unverified links.';
      } else if (calculatedScore >= 20 || matchedIndicators.isNotEmpty) {
        category = RiskCategory.caution;
        explanation = 'One or more indicators require attention (${matchedIndicators.length} indicator(s) found). Verify the identity of the sender before responding.';
      } else {
        category = RiskCategory.noThreatDetected;
        explanation = 'No configured scam indicators or suspicious patterns were detected in the available message text. Note: This is an automated heuristic and cannot guarantee safety.';
      }

      return ThreatAnalysisOutput(
        resultCategory: category,
        riskScore: calculatedScore,
        matchedIndicators: matchedIndicators,
        detectedUrls: detectedUrls,
        scanStatus: 'completed',
        analysisSource: 'local_rules',
        explanation: explanation,
      );
    } catch (e) {
      return ThreatAnalysisOutput(
        resultCategory: RiskCategory.scanError,
        riskScore: 0,
        matchedIndicators: ['Analysis exception occurred'],
        detectedUrls: [],
        scanStatus: 'error',
        analysisSource: 'local_rules',
        explanation: 'Local threat analysis encountered an unexpected error: ${e.toString()}',
      );
    }
  }
}

class _ScamRule {
  final String id;
  final String category;
  final String description;
  final int weight;
  final List<RegExp> patterns;

  _ScamRule({
    required this.id,
    required this.category,
    required this.description,
    required this.weight,
    required this.patterns,
  });
}
