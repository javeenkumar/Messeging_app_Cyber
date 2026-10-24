package com.safeshare.app.safeshare

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {

    private val METHOD_CHANNEL = "com.safeshare.app/notifications"
    private val EVENT_CHANNEL = "com.safeshare.app/notification_events"

    private var eventSink: EventChannel.EventSink? = null
    private var pendingSharedFilePath: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Method Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isNotificationAccessGranted" -> {
                    val isGranted = isNotificationListenerEnabled()
                    if (isGranted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        try {
                            val cn = ComponentName(applicationContext, SafeShareNotificationListener::class.java)
                            NotificationListenerService.requestRebind(cn)
                        } catch (e: Exception) {
                            android.util.Log.d("MainActivity", "requestRebind notice: ${e.message}")
                        }
                    }
                    result.success(isGranted)
                }
                "openNotificationAccessSettings" -> {
                    openNotificationListenerSettings()
                    result.success(true)
                }
                "getInstalledApps" -> {
                    val packagesToCheck = call.argument<List<String>>("packages") ?: emptyList()
                    val pm = applicationContext.packageManager
                    val installedList = mutableListOf<String>()

                    for (pkg in packagesToCheck) {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                pm.getPackageInfo(pkg, android.content.pm.PackageManager.PackageInfoFlags.of(0))
                            } else {
                                @Suppress("DEPRECATION")
                                pm.getPackageInfo(pkg, 0)
                            }
                            installedList.add(pkg)
                        } catch (e: android.content.pm.PackageManager.NameNotFoundException) {
                            // Not installed
                        } catch (e: Exception) {
                            android.util.Log.d("MainActivity", "getPackageInfo error for $pkg: ${e.message}")
                        }
                    }
                    result.success(installedList)
                }
                "getSharedFile" -> {
                    result.success(pendingSharedFilePath)
                }
                "clearSharedFile" -> {
                    pendingSharedFilePath = null
                    result.success(true)
                }
                "simulateNotification" -> {
                    val sourceApp = call.argument<String>("sourceApp") ?: "WhatsApp"
                    val packageName = call.argument<String>("packageName") ?: "com.whatsapp"
                    val sender = call.argument<String>("sender") ?: "Unknown Contact"
                    val text = call.argument<String>("text")
                    val isHidden = call.argument<Boolean>("isHiddenPreview") ?: false

                    val dbHelper = SafeShareDbHelper(applicationContext)
                    val id = dbHelper.insertNotification(
                        sourceApp = sourceApp,
                        packageName = packageName,
                        senderLabel = sender,
                        messageText = text,
                        receivedAt = System.currentTimeMillis(),
                        notificationKey = "sim_${System.currentTimeMillis()}",
                        isHiddenPreview = isHidden
                    )

                    val map = mapOf(
                        "id" to id,
                        "sourceApp" to sourceApp,
                        "packageName" to packageName,
                        "senderLabel" to sender,
                        "messageText" to text,
                        "receivedAt" to System.currentTimeMillis(),
                        "notificationKey" to "sim_${System.currentTimeMillis()}",
                        "isHiddenPreview" to isHidden
                    )
                    eventSink?.success(map)
                    result.success(id)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // Event Channel for real-time notification streams
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    SafeShareNotificationListener.liveEventListener = { map ->
                        runOnUiThread {
                            try {
                                eventSink?.success(HashMap(map))
                            } catch (e: Exception) {
                                android.util.Log.e("MainActivity", "EventSink failed: ${e.message}")
                            }
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    SafeShareNotificationListener.liveEventListener = null
                }
            }
        )

        // Handle initial intent
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action
        val type = intent.type

        if (Intent.ACTION_SEND == action && type != null) {
            val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            }

            if (uri != null) {
                val filePath = copyUriToInternalStorage(uri)
                if (filePath != null) {
                    pendingSharedFilePath = filePath
                }
            }
        }
    }

    private fun copyUriToInternalStorage(uri: Uri): String? {
        return try {
            val contentResolver = applicationContext.contentResolver
            val inputStream = contentResolver.openInputStream(uri) ?: return null

            // Determine file name
            val fileName = "shared_${System.currentTimeMillis()}"
            val destFile = File(cacheDir, fileName)

            FileOutputStream(destFile).use { output ->
                inputStream.copyTo(output)
            }
            inputStream.close()
            destFile.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val packageName = packageName
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
        if (!flat.isNullOrEmpty()) {
            val names = flat.split(":").toTypedArray()
            for (name in names) {
                val cn = ComponentName.unflattenFromString(name)
                if (cn != null && cn.packageName == packageName) {
                    return true
                }
            }
        }
        return NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName)
    }

    private fun openNotificationListenerSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).apply {
                val cn = ComponentName(packageName, SafeShareNotificationListener::class.java.name)
                putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, cn.flattenToString())
            }
        } else {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (e: Exception) {
            // Fallback to general notification listener settings
            val fallback = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
            fallback.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(fallback)
        }
    }
}
