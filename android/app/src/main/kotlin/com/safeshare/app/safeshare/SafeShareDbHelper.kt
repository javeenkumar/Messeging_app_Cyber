package com.safeshare.app.safeshare

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import java.util.UUID

/**
 * Native SQLite helper sharing the same database file ("safeshare.db")
 * used by Flutter's sqflite plugin.
 * Ensures notifications captured while Flutter is closed are persisted safely.
 */
class SafeShareDbHelper(context: Context) : SQLiteOpenHelper(
    context,
    "safeshare.db",
    null,
    3
) {
    companion object {
        const val TABLE_SCAN_RECORDS = "scan_records"
        const val TABLE_ATTACHMENT_RECORDS = "attachment_records"
        const val TABLE_APP_SETTINGS = "app_settings"
        private val lock = Any()
    }

    override fun onConfigure(db: SQLiteDatabase) {
        super.onConfigure(db)
        try {
            db.enableWriteAheadLogging()
        } catch (_: Exception) {
        }
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS $TABLE_SCAN_RECORDS (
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
                notificationKey TEXT,
                mediaPath TEXT
            )
        """.trimIndent())

        db.execSQL("""
            CREATE TABLE IF NOT EXISTS $TABLE_ATTACHMENT_RECORDS (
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
        """.trimIndent())

        db.execSQL("""
            CREATE TABLE IF NOT EXISTS $TABLE_APP_SETTINGS (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            )
        """.trimIndent())

        db.execSQL("CREATE INDEX IF NOT EXISTS idx_scan_records_received ON $TABLE_SCAN_RECORDS (receivedAt DESC)")
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_scan_records_key ON $TABLE_SCAN_RECORDS (notificationKey)")
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_scan_records_category ON $TABLE_SCAN_RECORDS (resultCategory)")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) {
            try {
                db.execSQL("CREATE INDEX IF NOT EXISTS idx_scan_records_category ON $TABLE_SCAN_RECORDS (resultCategory)")
            } catch (_: Exception) {}
        }
        if (oldVersion < 3) {
            try {
                db.execSQL("ALTER TABLE $TABLE_SCAN_RECORDS ADD COLUMN mediaPath TEXT")
            } catch (_: Exception) {}
        }
    }

    /**
     * Checks if this notification is an exact duplicate received within a tight 5-second window.
     * Note: We do NOT filter solely by notificationKey, because WhatsApp reuses the same
     * notificationKey for all incoming messages from the same sender or conversation.
     */
    fun isDuplicate(packageName: String, messageText: String?, receivedAt: Long): Boolean {
        synchronized(lock) {
            val db = readableDatabase
            val window = 5000L

            if (!messageText.isNullOrEmpty()) {
                val cursor = db.rawQuery(
                    "SELECT id FROM $TABLE_SCAN_RECORDS WHERE packageName = ? AND messageText = ? AND receivedAt >= ? AND receivedAt <= ? LIMIT 1",
                    arrayOf(packageName, messageText, (receivedAt - window).toString(), (receivedAt + window).toString())
                )
                val exists = cursor.count > 0
                cursor.close()
                if (exists) return true
            } else {
                val cursor = db.rawQuery(
                    "SELECT id FROM $TABLE_SCAN_RECORDS WHERE packageName = ? AND (messageText IS NULL OR messageText = '') AND receivedAt >= ? AND receivedAt <= ? LIMIT 1",
                    arrayOf(packageName, (receivedAt - window).toString(), (receivedAt + window).toString())
                )
                val exists = cursor.count > 0
                cursor.close()
                if (exists) return true
            }

            return false
        }
    }

    /**
     * Inserts captured notification directly into local storage.
     */
    fun insertNotification(
        sourceApp: String,
        packageName: String,
        senderLabel: String?,
        messageText: String?,
        receivedAt: Long,
        notificationKey: String?,
        isHiddenPreview: Boolean,
        mediaPath: String? = null
    ): String {
        synchronized(lock) {
            val db = writableDatabase
            val id = UUID.randomUUID().toString()
            val values = ContentValues().apply {
                put("id", id)
                put("sourceApp", sourceApp)
                put("packageName", packageName)
                put("senderLabel", senderLabel)
                put("messageText", messageText)
                put("receivedAt", receivedAt)
                put("scannedAt", System.currentTimeMillis())
                put("notificationKey", notificationKey)
                put("mediaPath", mediaPath)
                put("detectedUrls", "[]")

                if (isHiddenPreview || messageText.isNullOrBlank()) {
                    put("resultCategory", "notScanned")
                    put("riskScore", 0)
                    put("matchedIndicators", "[\"Hidden notification preview\"]")
                    put("scanStatus", "not_scanned")
                    put("analysisSource", "local_rules")
                    put("explanation", "Notification preview is hidden or empty. Android exposed no message text.")
                } else {
                    put("resultCategory", "notScanned")
                    put("riskScore", 0)
                    put("matchedIndicators", "[]")
                    put("scanStatus", "pending")
                    put("analysisSource", "local_rules")
                    put("explanation", "Captured automatically. Pending local threat analysis.")
                }
            }

            db.insertWithOnConflict(TABLE_SCAN_RECORDS, null, values, SQLiteDatabase.CONFLICT_REPLACE)
            return id
        }
    }

    fun updateMediaPath(recordId: String, mediaPath: String) {
        synchronized(lock) {
            val db = writableDatabase
            val values = ContentValues().apply {
                put("mediaPath", mediaPath)
            }
            db.update(TABLE_SCAN_RECORDS, values, "id = ?", arrayOf(recordId))
        }
    }

    fun getMediaPath(recordId: String): String? {
        synchronized(lock) {
            val db = readableDatabase
            val cursor = db.rawQuery(
                "SELECT mediaPath FROM $TABLE_SCAN_RECORDS WHERE id = ? LIMIT 1",
                arrayOf(recordId)
            )
            return try {
                if (cursor.moveToFirst()) cursor.getString(0) else null
            } finally {
                cursor.close()
            }
        }
    }
}
