import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';

class SettingsRepository {
  final AppDatabase _appDatabase;

  static const String keyOnboardingComplete = 'onboarding_complete';
  static const String keyEnabledPackages = 'enabled_packages';
  static const String keyRemoteReputationEnabled = 'remote_reputation_enabled';
  static const String keyAutoScanFiles = 'auto_scan_files';

  static const List<String> defaultPackages = [
    'com.whatsapp',
    'com.whatsapp.w4b',
    'com.google.android.apps.messaging',
    'org.telegram.messenger',
  ];

  SettingsRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db async => await _appDatabase.database;

  Future<String?> _getSetting(String key) async {
    final db = await _db;
    final results = await db.query(
      AppDatabase.tableAppSettings,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return results.first['value']?.toString();
  }

  Future<void> _setSetting(String key, String value) async {
    final db = await _db;
    await db.insert(
      AppDatabase.tableAppSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> isOnboardingCompleted() async {
    final val = await _getSetting(keyOnboardingComplete);
    return val == 'true';
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    await _setSetting(keyOnboardingComplete, completed.toString());
  }

  Future<List<String>> getEnabledPackages() async {
    final val = await _getSetting(keyEnabledPackages);
    if (val == null) return List.from(defaultPackages);
    try {
      final decoded = jsonDecode(val);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return List.from(defaultPackages);
  }

  Future<void> setEnabledPackages(List<String> packages) async {
    await _setSetting(keyEnabledPackages, jsonEncode(packages));
  }

  Future<bool> isRemoteReputationEnabled() async {
    final val = await _getSetting(keyRemoteReputationEnabled);
    return val == 'true'; // Defaults to false for strict privacy
  }

  Future<void> setRemoteReputationEnabled(bool enabled) async {
    await _setSetting(keyRemoteReputationEnabled, enabled.toString());
  }
}
