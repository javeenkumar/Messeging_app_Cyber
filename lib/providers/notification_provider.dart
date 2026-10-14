import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/models/scan_record.dart';
import '../data/repositories/scan_repository.dart';
import '../services/notification_bridge.dart';
import '../services/threat_analyzer.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationBridge _bridge;
  final ScanRepository _scanRepository;
  final ThreatAnalyzerInterface _threatAnalyzer;

  bool _isMonitoringActive = false;
  bool _isLoading = true;
  List<ScanRecord> _recentRecords = [];
  Map<String, int> _metrics = {
    'total': 0,
    'suspicious': 0,
    'caution': 0,
    'noThreat': 0,
    'notScanned': 0,
  };

  StreamSubscription? _notificationSubscription;

  NotificationProvider({
    NotificationBridge? bridge,
    ScanRepository? scanRepository,
    ThreatAnalyzerInterface? threatAnalyzer,
  })  : _bridge = bridge ?? NotificationBridge(),
        _scanRepository = scanRepository ?? ScanRepository(),
        _threatAnalyzer = threatAnalyzer ?? RuleBasedThreatAnalyzer();

  bool get isMonitoringActive => _isMonitoringActive;
  bool get isLoading => _isLoading;
  List<ScanRecord> get recentRecords => _recentRecords;
  Map<String, int> get metrics => _metrics;

  /// Initializes monitoring state, syncs records from database, and binds live listener.
  Future<void> initialize() async {
    try {
      await checkPermissionStatus();
      await syncPendingRecords();
      await refreshRecentRecords();

      // Bind real-time stream if not already bound
      _notificationSubscription?.cancel();
      _notificationSubscription = _bridge.notificationStream.listen((event) async {
        await _handleIncomingNotificationEvent(event);
      });
    } catch (e) {
      debugPrint('NotificationProvider initialize error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Refreshes notification permission state from Android OS.
  Future<void> checkPermissionStatus() async {
    _isMonitoringActive = await _bridge.isNotificationAccessGranted();
    notifyListeners();
  }

  /// Opens Android notification listener settings.
  Future<void> openSettings() async {
    await _bridge.openNotificationAccessSettings();
  }

  /// Reads records from SQLite that may have been captured while the app was closed
  /// and runs local threat analysis on any pending entries.
  Future<void> syncPendingRecords() async {
    try {
      final records = await _scanRepository.getScanRecords(limit: 50);
      for (final record in records) {
        if (record.scanStatus == 'pending') {
          final output = await _threatAnalyzer.analyze(
            text: record.messageText,
            sender: record.senderLabel,
            packageName: record.packageName,
            isHiddenPreview: record.isPreviewHidden,
          );

          final updated = record.copyWith(
            scannedAt: DateTime.now().millisecondsSinceEpoch,
            resultCategory: output.resultCategory,
            riskScore: output.riskScore,
            matchedIndicators: output.matchedIndicators,
            detectedUrls: output.detectedUrls,
            scanStatus: output.scanStatus,
            analysisSource: output.analysisSource,
            explanation: output.explanation,
          );

          await _scanRepository.updateScanRecord(updated);
        }
      }
    } catch (e) {
      debugPrint('Sync pending records error: $e');
    }
  }

  /// Loads recent records and summary metrics from SQLite.
  Future<void> refreshRecentRecords() async {
    _recentRecords = await _scanRepository.getScanRecords(limit: 15);
    _metrics = await _scanRepository.getScanMetrics();
    notifyListeners();
  }

  /// Handles incoming real-time notification from native Android listener.
  Future<void> _handleIncomingNotificationEvent(Map<String, dynamic> event) async {
    final String id = event['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
    final String sourceApp = event['sourceApp']?.toString() ?? 'Messaging App';
    final String packageName = event['packageName']?.toString() ?? '';
    final String? sender = event['senderLabel']?.toString();
    final String? text = event['messageText']?.toString();
    final int receivedAt = (event['receivedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch;
    final String? key = event['notificationKey']?.toString();
    final bool isHidden = event['isHiddenPreview'] == true;

    // Run local threat analysis immediately
    final output = await _threatAnalyzer.analyze(
      text: text,
      sender: sender,
      packageName: packageName,
      isHiddenPreview: isHidden,
    );

    final record = ScanRecord(
      id: id,
      sourceApp: sourceApp,
      packageName: packageName,
      senderLabel: sender,
      messageText: text,
      receivedAt: receivedAt,
      scannedAt: DateTime.now().millisecondsSinceEpoch,
      resultCategory: output.resultCategory,
      riskScore: output.riskScore,
      matchedIndicators: output.matchedIndicators,
      detectedUrls: output.detectedUrls,
      scanStatus: output.scanStatus,
      analysisSource: output.analysisSource,
      explanation: output.explanation,
      notificationKey: key,
      mediaPath: event['previewPath']?.toString(),
    );

    await _scanRepository.insertScanRecord(record);
    await refreshRecentRecords();
  }

  /// Injects a synthetic notification (useful for testing & university project demos).
  Future<void> simulateNotification({
    required String sourceApp,
    required String packageName,
    required String sender,
    String? text,
    bool isHiddenPreview = false,
  }) async {
    // 1. Send through bridge if available, or simulate locally
    final output = await _threatAnalyzer.analyze(
      text: text,
      sender: sender,
      packageName: packageName,
      isHiddenPreview: isHiddenPreview,
    );

    final record = ScanRecord(
      id: 'sim_${DateTime.now().millisecondsSinceEpoch}',
      sourceApp: sourceApp,
      packageName: packageName,
      senderLabel: sender,
      messageText: text,
      receivedAt: DateTime.now().millisecondsSinceEpoch,
      scannedAt: DateTime.now().millisecondsSinceEpoch,
      resultCategory: output.resultCategory,
      riskScore: output.riskScore,
      matchedIndicators: output.matchedIndicators,
      detectedUrls: output.detectedUrls,
      scanStatus: output.scanStatus,
      analysisSource: output.analysisSource,
      explanation: output.explanation,
      notificationKey: 'sim_${DateTime.now().millisecondsSinceEpoch}',
    );

    await _scanRepository.insertScanRecord(record);
    await refreshRecentRecords();
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }
}
