import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const String databaseName = 'safeshare.db';
  static const int databaseVersion = 1;

  static const String tableScanRecords = 'scan_records';
  static const String tableAttachmentRecords = 'attachment_records';
  static const String tableAppSettings = 'app_settings';

  static AppDatabase? _instance;
  static Database? _database;

  AppDatabase._internal();

  factory AppDatabase() {
    _instance ??= AppDatabase._internal();
    return _instance!;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, databaseName);

    return await openDatabase(
      path,
      version: databaseVersion,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Migration strategy for future versions
      },
    );
  }

  static Future<void> _createTables(Database db) async {
    // Scan records table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableScanRecords (
        id TEXT PRIMARY KEY,
        sourceApp TEXT NOT NULL,
        packageName TEXT NOT NULL,
        senderLabel TEXT,
        messageText TEXT,
        receivedAt INTEGER NOT NULL,
        scannedAt INTEGER NOT NULL,
        resultCategory TEXT NOT NULL,
        riskScore INTEGER NOT NULL,
        matchedIndicators TEXT NOT NULL,
        detectedUrls TEXT NOT NULL,
        scanStatus TEXT NOT NULL,
        analysisSource TEXT NOT NULL,
        explanation TEXT NOT NULL,
        notificationKey TEXT
      )
    ''');

    // Attachments records table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableAttachmentRecords (
        id TEXT PRIMARY KEY,
        fileName TEXT NOT NULL,
        filePath TEXT,
        mimeType TEXT NOT NULL,
        fileSize INTEGER NOT NULL,
        scanStatus TEXT NOT NULL,
        resultCategory TEXT NOT NULL,
        riskScore INTEGER NOT NULL,
        findings TEXT NOT NULL,
        scannedAt INTEGER NOT NULL,
        sha256 TEXT
      )
    ''');

    // Settings key-value table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableAppSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // Helpful index on receivedAt for fast chronological sorting
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_scan_records_received ON $tableScanRecords (receivedAt DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_scan_records_key ON $tableScanRecords (notificationKey)',
    );
  }

  /// Closes database when needed.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
