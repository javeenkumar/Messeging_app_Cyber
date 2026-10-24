import 'package:flutter/foundation.dart';
import '../core/constants/monitored_apps.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/scan_repository.dart';
import '../services/notification_bridge.dart';

class SettingsProvider with ChangeNotifier {
  final SettingsRepository _settingsRepository;
  final ScanRepository _scanRepository;
  final NotificationBridge _bridge;

  bool _isOnboardingCompleted = false;
  List<String> _enabledPackages = [];
  Set<String> _installedPackages = {};
  bool _hasCheckedInstalledPackages = false;
  bool _remoteReputationEnabled = false;
  int _totalStoredRecords = 0;
  bool _isLoading = true;

  SettingsProvider({
    SettingsRepository? settingsRepository,
    ScanRepository? scanRepository,
    NotificationBridge? bridge,
  })  : _settingsRepository = settingsRepository ?? SettingsRepository(),
        _scanRepository = scanRepository ?? ScanRepository(),
        _bridge = bridge ?? NotificationBridge();

  bool get isOnboardingCompleted => _isOnboardingCompleted;
  List<String> get enabledPackages => _enabledPackages;
  Set<String> get installedPackages => _installedPackages;
  bool get hasCheckedInstalledPackages => _hasCheckedInstalledPackages;
  bool get remoteReputationEnabled => _remoteReputationEnabled;
  int get totalStoredRecords => _totalStoredRecords;
  bool get isLoading => _isLoading;

  /// Returns true if the package is installed on the device (or if checks haven't completed).
  bool isPackageInstalled(String packageName) {
    if (!_hasCheckedInstalledPackages) return true; // optimistic default until checked
    return _installedPackages.contains(packageName);
  }

  Future<void> loadSettings({bool forceReload = false}) async {
    if (_isLoading == false && !forceReload) {
      // Already loaded — skip redundant DB round-trip
      return;
    }
    try {
      _isOnboardingCompleted = await _settingsRepository.isOnboardingCompleted();
      _enabledPackages = await _settingsRepository.getEnabledPackages();
      _remoteReputationEnabled = await _settingsRepository.isRemoteReputationEnabled();

      final metrics = await _scanRepository.getScanMetrics();
      _totalStoredRecords = metrics['total'] ?? 0;

      await checkInstalledPackages();
    } catch (e) {
      debugPrint('SettingsProvider load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Queries Android OS to determine which messaging packages are currently installed.
  Future<void> checkInstalledPackages() async {
    try {
      final allKnown = MonitoredApps.allPackageNames;
      final installedList = await _bridge.getInstalledApps(allKnown);
      _installedPackages = installedList.toSet();
      _hasCheckedInstalledPackages = true;
    } catch (e) {
      debugPrint('checkInstalledPackages error: $e');
      _installedPackages = MonitoredApps.allPackageNames.toSet();
      _hasCheckedInstalledPackages = true;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _settingsRepository.setOnboardingCompleted(true);
    _isOnboardingCompleted = true;
    notifyListeners();
  }

  bool isPackageEnabled(String packageName) =>
      _enabledPackages.contains(packageName);

  bool get areAllPackagesEnabled =>
      _enabledPackages.length >= SettingsRepository.defaultPackages.length;

  Future<void> togglePackage(String packageName, bool enable) async {
    if (enable && !_enabledPackages.contains(packageName)) {
      _enabledPackages.add(packageName);
    } else if (!enable && _enabledPackages.contains(packageName)) {
      _enabledPackages.remove(packageName);
    }
    await _settingsRepository.setEnabledPackages(_enabledPackages);
    notifyListeners();
  }

  Future<void> setAllPackages(bool enable) async {
    if (enable) {
      _enabledPackages = List.from(SettingsRepository.defaultPackages);
    } else {
      _enabledPackages.clear();
    }
    await _settingsRepository.setEnabledPackages(_enabledPackages);
    notifyListeners();
  }

  Future<void> setRemoteReputation(bool enable) async {
    _remoteReputationEnabled = enable;
    await _settingsRepository.setRemoteReputationEnabled(enable);
    notifyListeners();
  }

  Future<void> refreshStorageInfo() async {
    final metrics = await _scanRepository.getScanMetrics();
    _totalStoredRecords = metrics['total'] ?? 0;
    notifyListeners();
  }
}
