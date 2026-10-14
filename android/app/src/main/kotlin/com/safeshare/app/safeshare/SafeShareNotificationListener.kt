package com.safeshare.app.safeshare

import android.app.Notification
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

class SafeShareNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "SafeShareNL"

        // Callback interface for live streaming events to Flutter foreground engine
        var liveEventListener: ((Map<String, Any?>) -> Unit)? = null

        // Default supported messaging apps
        val SUPPORTED_PACKAGES = mapOf(
            "com.whatsapp" to "WhatsApp",
            "com.whatsapp.w4b" to "WhatsApp Business",
            "com.google.android.apps.messaging" to "Google Messages",
            "com.android.mms" to "Messages (SMS)",
            "com.samsung.android.messaging" to "Samsung Messages",
            "org.telegram.messenger" to "Telegram",
            "org.thoughtcrime.securesms" to "Signal"
        )
    }

    private lateinit var dbHelper: SafeShareDbHelper
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate() {
        super.onCreate()
        dbHelper = SafeShareDbHelper(applicationContext)
        Log.i(TAG, "SafeShareNotificationListener created and ready.")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val packageName = sbn.packageName ?: return
        val sourceApp = SUPPORTED_PACKAGES[packageName]

        // Only process notifications from supported messaging applications
        if (sourceApp == null) {
            return
        }

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        // Ignore group summary notifications that do not hold distinct message bodies
        val isGroupSummary = (notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0

        // Extract title (Sender name or Group title)
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()

        // Extract message text with support for different messaging formats
        var messageText: String? = null

        // 1. Check big text
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
        if (!bigText.isNullOrBlank()) {
            messageText = bigText.toString()
        }

        // 2. Fall back to standard extra text
        if (messageText.isNullOrBlank()) {
            val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)
            if (!normalText.isNullOrBlank()) {
                messageText = normalText.toString()
            }
        }

        // 3. Fall back to text lines if multi-line messages
        if (messageText.isNullOrBlank()) {
            val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            if (textLines != null && textLines.isNotEmpty()) {
                messageText = textLines.filterNotNull().joinToString("\n") { it.toString() }
            }
        }

        // 4. Handle hidden preview patterns
        var isHiddenPreview = false
        if (messageText.isNullOrBlank()) {
            isHiddenPreview = true
        } else {
            val lower = messageText.lowercase().trim()
            if (lower == "new message" ||
                lower.matches(Regex("^\\d+\\s+new messages?$")) ||
                lower == "message received" ||
                lower == "incoming message" ||
                lower == "contents hidden"
            ) {
                isHiddenPreview = true
            }
        }

        if (isGroupSummary && isHiddenPreview) {
            // Group summaries with no distinct content are safe to ignore
            return
        }

        val notificationKey = sbn.key
        val receivedAt = sbn.postTime.takeIf { it > 0 } ?: System.currentTimeMillis()

        // Deduplication: prevent repeated saves from system broadcast spikes
        if (dbHelper.isDuplicate(notificationKey, packageName, messageText, receivedAt)) {
            Log.d(TAG, "Deduplicated repeated notification from $packageName")
            return
        }

        // 5. Extract picture preview if attached to notification
        var previewPath: String? = null
        try {
            val bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                extras.getParcelable(Notification.EXTRA_PICTURE, android.graphics.Bitmap::class.java)
            } else {
                @Suppress("DEPRECATION")
                extras.getParcelable(Notification.EXTRA_PICTURE) as? android.graphics.Bitmap
            }
            if (bitmap != null) {
                val previewFile = java.io.File(cacheDir, "notif_img_${System.currentTimeMillis()}.jpg")
                java.io.FileOutputStream(previewFile).use { out ->
                    bitmap.compress(android.graphics.Bitmap.CompressFormat.JPEG, 85, out)
                }
                previewPath = previewFile.absolutePath
            }
        } catch (e: Exception) {
            Log.d(TAG, "No notification image preview: ${e.message}")
        }

        // Persist natively into shared SQLite database so events are never lost
        val recordId = dbHelper.insertNotification(
            sourceApp = sourceApp,
            packageName = packageName,
            senderLabel = title,
            messageText = messageText,
            receivedAt = receivedAt,
            notificationKey = notificationKey,
            isHiddenPreview = isHiddenPreview
        )

        Log.i(TAG, "Captured notification from $sourceApp (id: $recordId, hidden: $isHiddenPreview)")

        // If Flutter UI is active, broadcast live event
        val eventMap = mapOf(
            "id" to recordId,
            "sourceApp" to sourceApp,
            "packageName" to packageName,
            "senderLabel" to title,
            "messageText" to messageText,
            "receivedAt" to receivedAt,
            "notificationKey" to notificationKey,
            "isHiddenPreview" to isHiddenPreview,
            "previewPath" to previewPath
        )

        mainHandler.post {
            liveEventListener?.invoke(eventMap)
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        super.onNotificationRemoved(sbn)
    }
}
