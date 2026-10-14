import 'package:flutter/foundation.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/scan_repository.dart';

class SettingsProvider with ChangeNotifier {
  final SettingsRepository _settingsRepository;
  final ScanRepository _scanRepository;

  bool _isOnboardingCompleted = false;
  List<String> _enabledPackages = [];
  bool _remoteReputationEnabled = false;
  int _totalStoredRecords = 0;
  bool _isLoading = true;

  SettingsProvider({
    SettingsRepository? settingsRepository,
    ScanRepository? scanRepository,
  })  : _settingsRepository = settingsRepository ?? SettingsRepository(),
        _scanRepository = scanRepository ?? ScanRepository();

  bool get isOnboardingCompleted => _isOnboardingCompleted;
  List<String> get enabledPackages => _enabledPackages;
  bool get remoteReputationEnabled => _remoteReputationEnabled;
  int get totalStoredRecords => _totalStoredRecords;
  bool get isLoading => _isLoading;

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
    } catch (e) {
      debugPrint('SettingsProvider load error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> completeOnboarding() async {
    await _settingsRepository.setOnboardingCompleted(true);
    _isOnboardingCompleted = true;
    notifyListeners();
  }

  Future<void> togglePackage(String packageName, bool enable) async {
    if (enable && !_enabledPackages.contains(packageName)) {
      _enabledPackages.add(packageName);
    } else if (!enable && _enabledPackages.contains(packageName)) {
      _enabledPackages.remove(packageName);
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
