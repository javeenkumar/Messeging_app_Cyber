package com.safeshare.app.safeshare

import android.app.Notification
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
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException
import java.util.concurrent.TimeUnit

class SafeShareNotificationListener : NotificationListenerService() {

    companion object {
        private const val TAG = "SafeShareNL"

        var liveEventListener: ((Map<String, Any?>) -> Unit)? = null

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

        // Retry delays (ms) while messaging apps finish downloading media
        private val MEDIA_RETRY_DELAYS_MS = longArrayOf(1000, 2000, 4000, 8000, 15000, 25000)
    }

    private lateinit var dbHelper: SafeShareDbHelper
    private val mainHandler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor { r ->
        Thread(r, "SafeShare-NL-Worker").apply { isDaemon = true }
    }
    private val retryScheduler = Executors.newSingleThreadScheduledExecutor { r ->
        Thread(r, "SafeShare-Media-Retry").apply { isDaemon = true }
    }

    override fun onCreate() {
        super.onCreate()
        try {
            dbHelper = SafeShareDbHelper(applicationContext)
            Log.i(TAG, "SafeShareNotificationListener initialized.")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to init DB helper: ${e.message}", e)
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        Log.i(TAG, "SafeShareNotificationListener connected.")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return
        try {
            worker.execute {
                try {
                    processNotification(sbn)
                } catch (e: Exception) {
                    Log.e(TAG, "processNotification failed: ${e.message}", e)
                }
            }
        } catch (e: RejectedExecutionException) {
            Log.e(TAG, "Worker rejected task: ${e.message}")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to enqueue notification: ${e.message}", e)
        }
    }

    private fun processNotification(sbn: StatusBarNotification) {
        if (!::dbHelper.isInitialized) return

        val packageName = sbn.packageName ?: return

        var sourceApp = SUPPORTED_PACKAGES[packageName]
        if (sourceApp == null) {
            sourceApp = when {
                packageName.contains("whatsapp", ignoreCase = true) -> "WhatsApp"
                packageName.contains("messaging", ignoreCase = true) ||
                    packageName.contains("mms", ignoreCase = true) -> "Messages"
                packageName.contains("telegram", ignoreCase = true) -> "Telegram"
                else -> return
            }
        }

        val notification = sbn.notification ?: return
        val extras = notification.extras ?: return

        var title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()

        var messageText: String? = null

        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
        if (!bigText.isNullOrBlank()) messageText = bigText.toString()

        if (messageText.isNullOrBlank()) {
            val normalText = extras.getCharSequence(Notification.EXTRA_TEXT)
            if (!normalText.isNullOrBlank()) messageText = normalText.toString()
        }

        if (messageText.isNullOrBlank()) {
            try {
                val messages = extras.getParcelableArray(Notification.EXTRA_MESSAGES)
                    ?: extras.getParcelableArray("android.messages")
                if (messages != null && messages.isNotEmpty()) {
                    for (i in messages.indices.reversed()) {
                        val msgBundle = messages[i] as? Bundle ?: continue
                        val text = msgBundle.getCharSequence("text")?.toString()
                        if (!text.isNullOrBlank()) {
                            messageText = text
                            val senderName = msgBundle.getCharSequence("sender")?.toString()
                            if (!senderName.isNullOrBlank()) title = senderName
                            break
                        }
                    }
                }
            } catch (e: Exception) {
                Log.d(TAG, "MessagingStyle parse skipped: ${e.message}")
            }
        }

        if (messageText.isNullOrBlank()) {
            try {
                val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
                if (textLines != null && textLines.isNotEmpty()) {
                    messageText = textLines.filterNotNull().lastOrNull()?.toString()
                        ?: textLines.filterNotNull().joinToString("\n") { it.toString() }
                }
            } catch (_: Exception) {
            }
        }

        if (messageText.isNullOrBlank()) {
            val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
            val infoText = extras.getCharSequence(Notification.EXTRA_INFO_TEXT)?.toString()
            if (!subText.isNullOrBlank()) messageText = subText
            else if (!infoText.isNullOrBlank()) messageText = infoText
        }

        if (messageText != null && messageText.length > 4000) {
            messageText = messageText.take(4000)
        }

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
        if (isGroupSummary && isHiddenPreview) return

        val notificationKey = sbn.key
        val receivedAt = sbn.postTime.takeIf { it > 0 } ?: System.currentTimeMillis()

        if (dbHelper.isDuplicate(packageName, messageText, receivedAt)) {
            Log.d(TAG, "Deduplicated repeated notification from $packageName")
            return
        }

        // 1) Notification bitmap preview (immediate, if present)
        var previewPath: String? = null
        try {
            val bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                extras.getParcelable(Notification.EXTRA_PICTURE, Bitmap::class.java)
            } else {
                @Suppress("DEPRECATION")
                extras.getParcelable(Notification.EXTRA_PICTURE) as? Bitmap
            }
            if (bitmap != null && bitmap.byteCount in 1..(8 * 1024 * 1024)) {
                val previewFile = File(cacheDir, "notif_img_${System.currentTimeMillis()}.jpg")
                FileOutputStream(previewFile).use { out ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 70, out)
                }
                previewPath = previewFile.absolutePath
            }
        } catch (e: Exception) {
            Log.d(TAG, "No notification image preview: ${e.message}")
        }

        // 2) Resolve real downloaded file from messaging-app media folders
        val mediaHint = AppMediaFolders.inferHintFromText(messageText, receivedAt)
        var resolvedMediaPath: String? = null
        var mediaPending = false

        if (mediaHint != null) {
            val resolved = AppMediaFolders.resolveMedia(packageName, mediaHint)
            if (resolved != null && resolved.exists()) {
                resolvedMediaPath = resolved.absolutePath
                Log.i(TAG, "Media available immediately: $resolvedMediaPath")
            } else {
                mediaPending = true
                Log.i(TAG, "Media not downloaded yet — will retry for $packageName")
            }
        }

        val mediaPath = resolvedMediaPath ?: previewPath

        val recordId = dbHelper.insertNotification(
            sourceApp = sourceApp,
            packageName = packageName,
            senderLabel = title,
            messageText = messageText,
            receivedAt = receivedAt,
            notificationKey = notificationKey,
            isHiddenPreview = isHiddenPreview,
            mediaPath = mediaPath
        )

        Log.i(TAG, "Captured notification from $sourceApp (id: $recordId, mediaPending=$mediaPending)")

        val eventMap = HashMap<String, Any?>()
        eventMap["id"] = recordId
        eventMap["eventType"] = "notification"
        eventMap["sourceApp"] = sourceApp
        eventMap["packageName"] = packageName
        eventMap["senderLabel"] = title
        eventMap["messageText"] = messageText
        eventMap["receivedAt"] = receivedAt
        eventMap["notificationKey"] = notificationKey
        eventMap["isHiddenPreview"] = isHiddenPreview
        eventMap["previewPath"] = previewPath
        eventMap["mediaPath"] = mediaPath
        eventMap["mediaPending"] = mediaPending
        eventMap["hasMediaHint"] = mediaHint != null

        emitEvent(eventMap)

        // 3) If download still in progress, poll app media folders then emit mediaResolved
        if (mediaPending && mediaHint != null) {
            scheduleMediaRetries(recordId, packageName, mediaHint)
        }
    }

    private fun scheduleMediaRetries(
        recordId: String,
        packageName: String,
        hint: AppMediaFolders.MediaHint
    ) {
        for ((index, delayMs) in MEDIA_RETRY_DELAYS_MS.withIndex()) {
            retryScheduler.schedule({
                try {
                    // Stop if already resolved
                    val existing = dbHelper.getMediaPath(recordId)
                    if (!existing.isNullOrBlank() && File(existing).exists() &&
                        !existing.contains("notif_img_")
                    ) {
                        return@schedule
                    }

                    val resolved = AppMediaFolders.resolveMedia(packageName, hint)
                    if (resolved != null && resolved.exists()) {
                        dbHelper.updateMediaPath(recordId, resolved.absolutePath)
                        Log.i(TAG, "Media resolved on retry #$index → ${resolved.absolutePath}")

                        val map = HashMap<String, Any?>()
                        map["eventType"] = "mediaResolved"
                        map["id"] = recordId
                        map["packageName"] = packageName
                        map["mediaPath"] = resolved.absolutePath
                        map["fileName"] = resolved.name
                        map["fileSize"] = resolved.length()
                        emitEvent(map)
                    } else if (index == MEDIA_RETRY_DELAYS_MS.lastIndex) {
                        Log.w(TAG, "Media still unavailable after retries for $recordId")
                        val map = HashMap<String, Any?>()
                        map["eventType"] = "mediaUnresolved"
                        map["id"] = recordId
                        map["packageName"] = packageName
                        emitEvent(map)
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Media retry failed: ${e.message}", e)
                }
            }, delayMs, TimeUnit.MILLISECONDS)
        }
    }

    private fun emitEvent(map: Map<String, Any?>) {
        mainHandler.post {
            try {
                liveEventListener?.invoke(map)
            } catch (e: Exception) {
                Log.e(TAG, "liveEventListener failed: ${e.message}", e)
            }
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        super.onNotificationRemoved(sbn)
    }

    override fun onDestroy() {
        try {
            worker.shutdownNow()
            retryScheduler.shutdownNow()
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
