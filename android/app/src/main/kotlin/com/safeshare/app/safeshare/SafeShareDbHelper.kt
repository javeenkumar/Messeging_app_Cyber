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
    1
) {
    companion object {
        const val TABLE_SCAN_RECORDS = "scan_records"
        const val TABLE_ATTACHMENT_RECORDS = "attachment_records"
        const val TABLE_APP_SETTINGS = "app_settings"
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
                notificationKey TEXT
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
        // Upgrade migrations if needed
    }

    /**
     * Checks if this notification is a duplicate within a time window (15 seconds)
     * or has identical notificationKey.
     */
    fun isDuplicate(notificationKey: String?, packageName: String, messageText: String?, receivedAt: Long): Boolean {
        val db = readableDatabase

        if (!notificationKey.isNullOrEmpty()) {
            val cursor = db.rawQuery(
                "SELECT id FROM $TABLE_SCAN_RECORDS WHERE notificationKey = ? LIMIT 1",
                arrayOf(notificationKey)
            )
            val exists = cursor.count > 0
            cursor.close()
            if (exists) return true
        }

        if (!messageText.isNullOrEmpty()) {
            val window = 15000L
            val cursor = db.rawQuery(
                "SELECT id FROM $TABLE_SCAN_RECORDS WHERE packageName = ? AND messageText = ? AND receivedAt >= ? AND receivedAt <= ? LIMIT 1",
                arrayOf(packageName, messageText, (receivedAt - window).toString(), (receivedAt + window).toString())
            )
            val exists = cursor.count > 0
            cursor.close()
            if (exists) return true
        }

        return false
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
        isHiddenPreview: Boolean
    ): String {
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
                put("explanation", "Captured in background. Pending threat analysis.")
            }
        }

        db.insertWithOnConflict(TABLE_SCAN_RECORDS, null, values, SQLiteDatabase.CONFLICT_REPLACE)
        return id
    }
}
