import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';
import '../models/scan_record.dart';
import '../models/attachment_record.dart';
import '../models/risk_level.dart';

class ScanRepository {
  final AppDatabase _appDatabase;

  ScanRepository({AppDatabase? appDatabase})
      : _appDatabase = appDatabase ?? AppDatabase();

  Future<Database> get _db async => await _appDatabase.database;

  /// Inserts a new scan record or replaces on conflict if ID matches.
  Future<void> insertScanRecord(ScanRecord record) async {
    final db = await _db;
    await db.insert(
      AppDatabase.tableScanRecords,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates an existing scan record.
  Future<void> updateScanRecord(ScanRecord record) async {
    final db = await _db;
    await db.update(
      AppDatabase.tableScanRecords,
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  /// Checks if an exact duplicate notification exists within a recent time threshold (5 seconds).
  Future<bool> isDuplicateNotification({
    String? notificationKey,
    required String packageName,
    String? messageText,
    required int receivedAt,
    int thresholdMs = 5000,
  }) async {
    final db = await _db;

    if (messageText != null && messageText.isNotEmpty) {
      final textMatches = await db.query(
        AppDatabase.tableScanRecords,
        where: 'packageName = ? AND messageText = ? AND receivedAt >= ? AND receivedAt <= ?',
        whereArgs: [packageName, messageText, receivedAt - thresholdMs, receivedAt + thresholdMs],
        limit: 1,
      );
      if (textMatches.isNotEmpty) return true;
    } else {
      final emptyMatches = await db.query(
        AppDatabase.tableScanRecords,
        where: 'packageName = ? AND (messageText IS NULL OR messageText = "") AND receivedAt >= ? AND receivedAt <= ?',
        whereArgs: [packageName, receivedAt - thresholdMs, receivedAt + thresholdMs],
        limit: 1,
      );
      if (emptyMatches.isNotEmpty) return true;
    }

    return false;
  }

  /// Fetches scan records ordered by [sortOrder] with optional filters and pagination.
  /// [sortOrder]: 'newest' (default), 'oldest', 'risk_desc'
  Future<List<ScanRecord>> getScanRecords({
    String? searchQuery,
    RiskCategory? categoryFilter,
    List<RiskCategory>? categoryFilters,
    String? packageFilter,
    String sortOrder = 'newest',
    int? limit,
    int? offset,
  }) async {
    final db = await _db;

    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      whereClauses.add('(messageText LIKE ? OR senderLabel LIKE ? OR sourceApp LIKE ?)');
      final pattern = '%${searchQuery.trim()}%';
      whereArgs.addAll([pattern, pattern, pattern]);
    }

    if (categoryFilters != null && categoryFilters.isNotEmpty) {
      final placeholders = List.filled(categoryFilters.length, '?').join(', ');
      whereClauses.add('resultCategory IN ($placeholders)');
      whereArgs.addAll(categoryFilters.map((c) => c.name));
    } else if (categoryFilter != null) {
      if (categoryFilter == RiskCategory.suspicious) {
        // Suspicious filter includes both suspicious and caution items so users see all flagged alerts
        whereClauses.add('resultCategory IN (?, ?)');
        whereArgs.addAll([RiskCategory.suspicious.name, RiskCategory.caution.name]);
      } else {
        whereClauses.add('resultCategory = ?');
        whereArgs.add(categoryFilter.name);
      }
    }

    if (packageFilter != null && packageFilter.isNotEmpty) {
      whereClauses.add('packageName = ?');
      whereArgs.add(packageFilter);
    }

    final whereString = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    // Map sort order to SQL ORDER BY clause
    final orderBy = switch (sortOrder) {
      'oldest' => 'receivedAt ASC',
      'risk_desc' => 'riskScore DESC, receivedAt DESC',
      _ => 'receivedAt DESC', // 'newest' is the default
    };

    final results = await db.query(
      AppDatabase.tableScanRecords,
      where: whereString,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );

    return results.map((map) => ScanRecord.fromMap(map)).toList();
  }

  /// Gets single scan record by ID.
  Future<ScanRecord?> getScanRecordById(String id) async {
    final db = await _db;
    final results = await db.query(
      AppDatabase.tableScanRecords,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return ScanRecord.fromMap(results.first);
  }

  /// Returns summary counts for the dashboard.
  Future<Map<String, int>> getScanMetrics() async {
    final db = await _db;
    final totalResult = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ${AppDatabase.tableScanRecords}'),
    ) ?? 0;

    final suspiciousResult = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ${AppDatabase.tableScanRecords} WHERE resultCategory IN (?, ?)',
        [RiskCategory.suspicious.name, RiskCategory.malicious.name],
      ),
    ) ?? 0;

    final cautionResult = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ${AppDatabase.tableScanRecords} WHERE resultCategory = ?',
        [RiskCategory.caution.name],
      ),
    ) ?? 0;

    final noThreatResult = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ${AppDatabase.tableScanRecords} WHERE resultCategory = ?',
        [RiskCategory.noThreatDetected.name],
      ),
    ) ?? 0;

    final notScannedResult = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM ${AppDatabase.tableScanRecords} WHERE resultCategory IN (?, ?)',
        [RiskCategory.notScanned.name, RiskCategory.scanError.name],
      ),
    ) ?? 0;

    return {
      'total': totalResult,
      'suspicious': suspiciousResult,
      'caution': cautionResult,
      'noThreat': noThreatResult,
      'notScanned': notScannedResult,
    };
  }

  /// Deletes a specific scan record.
  Future<int> deleteScanRecord(String id) async {
    final db = await _db;
    return await db.delete(
      AppDatabase.tableScanRecords,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Clears all stored scan records.
  Future<int> clearAllScanRecords() async {
    final db = await _db;
    return await db.delete(AppDatabase.tableScanRecords);
  }

  // --- Attachment operations ---

  Future<void> insertAttachmentRecord(AttachmentRecord record) async {
    final db = await _db;
    await db.insert(
      AppDatabase.tableAttachmentRecords,
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<AttachmentRecord>> getAttachmentRecords() async {
    final db = await _db;
    final results = await db.query(
      AppDatabase.tableAttachmentRecords,
      orderBy: 'scannedAt DESC',
    );
    return results.map((m) => AttachmentRecord.fromMap(m)).toList();
  }

  Future<int> deleteAttachmentRecord(String id) async {
    final db = await _db;
    return await db.delete(
      AppDatabase.tableAttachmentRecords,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> clearAllAttachmentRecords() async {
    final db = await _db;
    return await db.delete(AppDatabase.tableAttachmentRecords);
  }
}
