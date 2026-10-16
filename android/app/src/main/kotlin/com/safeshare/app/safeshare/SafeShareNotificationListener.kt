package com.safeshare.app.safeshare

import android.app.Notification
import android.content.Context
import android.graphics.Bitmap
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import java.io.File
import java.io.FileOutputStream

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
            "org.thoughtcrime.securesms" to "Signal",
            "com.facebook.orca" to "Messenger",
            "com.instagram.android" to "Instagram Direct",
            "com.viber.voip" to "Viber",
            "com.discord" to "Discord"
        )
    }

    private lateinit var dbHelper: SafeShareDbHelper
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate() {
        super.onCreate()
        dbHelper = SafeShareDbHelper(applicationContext)
        Log.i(TAG, "SafeShareNotificationListener initialized.")
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.i(TAG, "SafeShareNotificationListener connected! Scanning current active notifications...")
        try {
            val active = activeNotifications
            if (active != null) {
                for (sbn in active) {
                    processNotification(sbn)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error fetching active notifications on connect: ${e.message}")
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return
        processNotification(sbn)
    }

    private fun processNotification(sbn: StatusBarNotification) {
        val packageName = sbn.packageName ?: return

        // Resolve source app with flexible matching for Samsung Dual Messenger / clones
        var sourceApp = SUPPORTED_PACKAGES[packageName]
        if (sourceApp == null) {
            if (packageName.contains("whatsapp", ignoreCase = true)) {
                sourceApp = "WhatsApp"
            } else if (packageName.contains("messaging", ignoreCase = true) || packageName.contains("mms", ignoreCase = true)) {
                sourceApp = "Messages"
            } else if (packageName.contains("telegram", ignoreCase = true)) {
                sourceApp = "Telegram"
            } else {
                return
            }
        }

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        // Extract title (Sender name or Conversation title)
        var title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()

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

        // 3. Check Android MessagingStyle (EXTRA_MESSAGES) - Crucial for WhatsApp & Telegram
        if (messageText.isNullOrBlank()) {
            val messages = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
                ?: extras.getParcelableArray("android.messages")
            if (messages != null && messages.isNotEmpty()) {
                for (i in messages.indices.reversed()) {
                    val msgBundle = messages[i] as? Bundle
                    if (msgBundle != null) {
                        val text = msgBundle.getCharSequence("text")?.toString()
                        if (!text.isNullOrBlank()) {
                            messageText = text
                            val senderName = msgBundle.getCharSequence("sender")?.toString()
                            if (!senderName.isNullOrBlank()) {
                                title = senderName
                            }
                            break
                        }
                    }
                }
            }
        }

        // 4. Fall back to text lines if multi-line message summary
        if (messageText.isNullOrBlank()) {
            val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            if (textLines != null && textLines.isNotEmpty()) {
                messageText = textLines.filterNotNull().lastOrNull()?.toString()
                    ?: textLines.filterNotNull().joinToString("\n") { it.toString() }
            }
        }

        // 5. Fall back to subtext or info text (e.g. "Photo", "Video", "Document")
        if (messageText.isNullOrBlank()) {
            val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
            val infoText = extras.getCharSequence(Notification.EXTRA_INFO_TEXT)?.toString()
            if (!subText.isNullOrBlank()) {
                messageText = subText
            } else if (!infoText.isNullOrBlank()) {
                messageText = infoText
            }
        }

        // 6. Handle hidden preview patterns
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

        val isGroupSummary = (notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0
        if (isGroupSummary && isHiddenPreview) {
            // Empty summary notification with no body content
            return
        }

        val notificationKey = sbn.key
        val receivedAt = sbn.postTime.takeIf { it > 0 } ?: System.currentTimeMillis()

        // Deduplication: prevent repeated saves of exact same message within 5s
        if (dbHelper.isDuplicate(packageName, messageText, receivedAt)) {
            Log.d(TAG, "Deduplicated repeated notification from $packageName")
            return
        }

        // 7. Extract picture preview if attached to notification
        var previewPath: String? = null
        try {
            val bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                extras.getParcelable(Notification.EXTRA_PICTURE, Bitmap::class.java)
            } else {
                @Suppress("DEPRECATION")
                extras.getParcelable(Notification.EXTRA_PICTURE) as? Bitmap
            }
            if (bitmap != null) {
                val previewFile = File(cacheDir, "notif_img_${System.currentTimeMillis()}.jpg")
                FileOutputStream(previewFile).use { out ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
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
            isHiddenPreview = isHiddenPreview,
            mediaPath = previewPath
        )

        Log.i(TAG, "Successfully captured notification from $sourceApp (id: $recordId, text: $messageText)")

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
