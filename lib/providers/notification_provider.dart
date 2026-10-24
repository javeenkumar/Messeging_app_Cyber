import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/models/risk_level.dart';
import '../data/models/scan_record.dart';
import '../data/repositories/scan_repository.dart';
import '../services/media_scan_coordinator.dart';
import '../services/notification_bridge.dart';
import '../services/threat_analyzer.dart';

import '../data/repositories/settings_repository.dart';

class NotificationProvider with ChangeNotifier {
  final NotificationBridge _bridge;
  final ScanRepository _scanRepository;
  final ThreatAnalyzerInterface _threatAnalyzer;
  final MediaScanCoordinator _mediaCoordinator;
  final SettingsRepository _settingsRepository;

  bool _isMonitoringActive = false;
  bool _isLoading = true;
  bool _isHandlingEvent = false;
  final Set<String> _scanningIds = {};
  List<ScanRecord> _recentRecords = [];
  Map<String, int> _metrics = {
    'total': 0,
    'suspicious': 0,
    'caution': 0,
    'noThreat': 0,
    'notScanned': 0,
  };

  StreamSubscription? _notificationSubscription;
  final List<Map<String, dynamic>> _eventQueue = [];
  Timer? _metricsDebounce;
  Timer? _pendingMediaPoll;
  bool _disposed = false;

  NotificationProvider({
    NotificationBridge? bridge,
    ScanRepository? scanRepository,
    ThreatAnalyzerInterface? threatAnalyzer,
    MediaScanCoordinator? mediaCoordinator,
    SettingsRepository? settingsRepository,
  })  : _bridge = bridge ?? NotificationBridge(),
        _scanRepository = scanRepository ?? ScanRepository(),
        _threatAnalyzer = threatAnalyzer ?? RuleBasedThreatAnalyzer(),
        _mediaCoordinator = mediaCoordinator ?? MediaScanCoordinator(),
        _settingsRepository = settingsRepository ?? SettingsRepository();

  bool get isMonitoringActive => _isMonitoringActive;
  bool get isLoading => _isLoading;
  List<ScanRecord> get recentRecords => _recentRecords;
  Map<String, int> get metrics => _metrics;
  bool isScanningMedia(String id) => _scanningIds.contains(id);

  Future<void> initialize() async {
    try {
      await checkPermissionStatus();
      await syncPendingRecords();
      await refreshRecentRecords();
      _startPendingMediaPoll();

      _notificationSubscription?.cancel();
      _notificationSubscription = _bridge.notificationStream.listen(
        (event) => _enqueueIncomingEvent(event),
        onError: (Object error) {
          debugPrint('Notification stream error (non-fatal): $error');
        },
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('NotificationProvider initialize error: $e');
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> checkPermissionStatus() async {
    try {
      _isMonitoringActive = await _bridge.isNotificationAccessGranted();
      _safeNotify();
    } catch (e) {
      debugPrint('checkPermissionStatus error: $e');
    }
  }

  Future<void> openSettings() async {
    await _bridge.openNotificationAccessSettings();
  }

  Future<void> syncPendingRecords() async {
    try {
      final records = await _scanRepository.getScanRecords(limit: 40);
      for (final record in records) {
        if (record.scanStatus == 'pending' || record.scanStatus == 'scanning') {
          final mediaPending = record.scanStatus == 'scanning' ||
              (MediaScanCoordinator.looksLikeMediaMessage(record.messageText) &&
                  (record.mediaPath == null ||
                      record.mediaPath!.isEmpty ||
                      !File(record.mediaPath!).existsSync()));

          final updated = await _mediaCoordinator.analyzeMessageAndMedia(
            base: record,
            mediaPath: record.mediaPath,
            mediaPending: mediaPending,
          );
          await _scanRepository.updateScanRecord(updated);
        }
      }
    } catch (e) {
      debugPrint('Sync pending records error: $e');
    }
  }

  Future<void> refreshRecentRecords() async {
    try {
      _recentRecords = await _scanRepository.getScanRecords(limit: 15);
      _metrics = await _scanRepository.getScanMetrics();
      _safeNotify();
    } catch (e) {
      debugPrint('refreshRecentRecords error: $e');
    }
  }

  void _enqueueIncomingEvent(Map<String, dynamic> event) {
    if (event.isEmpty || _disposed) return;
    _eventQueue.add(event);
    _drainEventQueue();
  }

  Future<void> _drainEventQueue() async {
    if (_isHandlingEvent || _disposed) return;
    _isHandlingEvent = true;
    try {
      while (_eventQueue.isNotEmpty && !_disposed) {
        final event = _eventQueue.removeAt(0);
        final type = event['eventType']?.toString() ?? 'notification';
        if (type == 'mediaResolved') {
          await _handleMediaResolved(event);
        } else if (type == 'mediaUnresolved') {
          await _handleMediaUnresolved(event);
        } else {
          await _handleIncomingNotificationEvent(event);
        }
      }
    } finally {
      _isHandlingEvent = false;
    }
  }

  Future<void> _handleIncomingNotificationEvent(Map<String, dynamic> event) async {
    try {
      final String id =
          event['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString();
      final String sourceApp = event['sourceApp']?.toString() ?? 'Messaging App';
      final String packageName = event['packageName']?.toString() ?? '';
      if (packageName.isNotEmpty) {
        final enabledPackages = await _settingsRepository.getEnabledPackages();
        if (!enabledPackages.contains(packageName)) {
          return;
        }
      }
      final String? sender = event['senderLabel']?.toString();
      final String? text = event['messageText']?.toString();
      final int receivedAt = (event['receivedAt'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      final String? key = event['notificationKey']?.toString();
      final bool isHidden = event['isHiddenPreview'] == true;
      final String? mediaPath =
          event['mediaPath']?.toString() ?? event['previewPath']?.toString();
      final bool mediaPending = event['mediaPending'] == true;
      final bool hasMediaHint = event['hasMediaHint'] == true;

      final base = ScanRecord(
        id: id,
        sourceApp: sourceApp,
        packageName: packageName,
        senderLabel: sender,
        messageText: text,
        receivedAt: receivedAt,
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        resultCategory: RiskCategory.notScanned,
        riskScore: 0,
        matchedIndicators: const [],
        detectedUrls: const [],
        scanStatus: 'pending',
        analysisSource: 'local_rules',
        explanation: 'Analyzing…',
        notificationKey: key,
        mediaPath: mediaPath,
      );

      _scanningIds.add(id);
      _upsertLocal(base.copyWith(
        scanStatus: 'scanning',
        matchedIndicators: const ['Scanning…'],
        explanation: hasMediaHint || mediaPending
            ? 'Scanning message and waiting for media download…'
            : 'Scanning message…',
      ));

      final analyzed = await _mediaCoordinator.analyzeMessageAndMedia(
        base: base,
        mediaPath: mediaPath,
        mediaPending: mediaPending || hasMediaHint,
      );

      if (analyzed.scanStatus != 'scanning') {
        _scanningIds.remove(id);
      }

      await _persist(analyzed);
      _upsertLocal(analyzed);
      _scheduleMetricsRefresh();
    } catch (e, st) {
      debugPrint('Incoming notification handle error: $e\n$st');
    }
  }

  Future<void> _handleMediaResolved(Map<String, dynamic> event) async {
    try {
      final id = event['id']?.toString();
      if (id == null || id.isEmpty) return;
      final mediaPath = event['mediaPath']?.toString();
      if (mediaPath == null || mediaPath.isEmpty || !File(mediaPath).existsSync()) {
        return;
      }

      var record = await _scanRepository.getScanRecordById(id);
      if (record == null) {
        try {
          record = _recentRecords.firstWhere((r) => r.id == id);
        } catch (_) {
          return;
        }
      }

      _scanningIds.add(id);
      _upsertLocal(record.copyWith(
        mediaPath: mediaPath,
        scanStatus: 'scanning',
        matchedIndicators: const ['Scanning downloaded media…'],
        explanation: 'Media downloaded — running content scan now.',
      ));
      _safeNotify();

      final analyzed = await _mediaCoordinator.analyzeMessageAndMedia(
        base: record.copyWith(mediaPath: mediaPath),
        mediaPath: mediaPath,
        mediaPending: false,
      );

      _scanningIds.remove(id);
      await _persist(analyzed);
      _upsertLocal(analyzed);
      _scheduleMetricsRefresh();
    } catch (e, st) {
      debugPrint('mediaResolved handle error: $e\n$st');
    }
  }

  Future<void> _handleMediaUnresolved(Map<String, dynamic> event) async {
    try {
      final id = event['id']?.toString();
      if (id == null) return;
      final record = await _scanRepository.getScanRecordById(id);
      if (record == null) return;

      // Fall back to text-only analysis — do NOT leave a fake "reference noted" result
      final textOnly = await _threatAnalyzer.analyze(
        text: record.messageText,
        sender: record.senderLabel,
        packageName: record.packageName,
        isHiddenPreview: record.isPreviewHidden,
      );

      final updated = record.copyWith(
        scannedAt: DateTime.now().millisecondsSinceEpoch,
        resultCategory: textOnly.resultCategory == RiskCategory.notScanned
            ? RiskCategory.noThreatDetected
            : textOnly.resultCategory,
        riskScore: textOnly.riskScore,
        matchedIndicators: [
          ...textOnly.matchedIndicators,
          'Media file was not found in app folders after download wait.',
        ],
        detectedUrls: textOnly.detectedUrls,
        scanStatus: 'completed',
        analysisSource: textOnly.analysisSource,
        explanation:
            '${textOnly.explanation} Media content could not be opened from storage — grant Photos/Files permission for deeper scans.',
      );

      _scanningIds.remove(id);
      await _persist(updated);
      _upsertLocal(updated);
      _scheduleMetricsRefresh();
    } catch (e) {
      debugPrint('mediaUnresolved handle error: $e');
    }
  }

  /// Flutter-side follow-up: re-check scanning rows if native retry already wrote mediaPath.
  void _startPendingMediaPoll() {
    _pendingMediaPoll?.cancel();
    _pendingMediaPoll = Timer.periodic(const Duration(seconds: 8), (_) async {
      if (_disposed) return;
      try {
        final pending = _recentRecords
            .where((r) => r.scanStatus == 'scanning' || r.scanStatus == 'pending')
            .toList();
        for (final record in pending) {
          final path = record.mediaPath;
          if (path != null &&
              path.isNotEmpty &&
              !path.contains('notif_img_') &&
              File(path).existsSync()) {
            await _handleMediaResolved({
              'id': record.id,
              'mediaPath': path,
              'eventType': 'mediaResolved',
            });
          }
        }
      } catch (e) {
        debugPrint('Pending media poll error: $e');
      }
    });
  }

  Future<void> _persist(ScanRecord record) async {
    final existing = await _scanRepository.getScanRecordById(record.id);
    if (existing != null) {
      await _scanRepository.updateScanRecord(record);
    } else {
      await _scanRepository.insertScanRecord(record);
    }
  }

  void _upsertLocal(ScanRecord record) {
    _recentRecords = [
      record,
      ..._recentRecords.where((r) => r.id != record.id),
    ].take(15).toList();
    _safeNotify();
  }

  void _scheduleMetricsRefresh() {
    _metricsDebounce?.cancel();
    _metricsDebounce = Timer(const Duration(milliseconds: 800), () async {
      if (_disposed) return;
      try {
        _metrics = await _scanRepository.getScanMetrics();
        _safeNotify();
      } catch (e) {
        debugPrint('Debounced metrics refresh error: $e');
      }
    });
  }

  Future<void> simulateNotification({
    required String sourceApp,
    required String packageName,
    required String sender,
    String? text,
    bool isHiddenPreview = false,
  }) async {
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

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _metricsDebounce?.cancel();
    _pendingMediaPoll?.cancel();
    _notificationSubscription?.cancel();
    _eventQueue.clear();
    _scanningIds.clear();
    super.dispose();
  }
}
