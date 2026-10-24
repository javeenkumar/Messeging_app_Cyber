package com.safeshare.app.safeshare

import android.os.Environment
import android.util.Log
import java.io.File

/**
 * Resolves downloaded media from messaging-app shared folders.
 * When WhatsApp/Telegram finishes downloading, files land in these paths —
 * SafeShare polls them to content-scan images/docs as they appear.
 */
object AppMediaFolders {
    private const val TAG = "SafeShareMedia"

    data class MediaHint(
        val fileName: String? = null,
        val kind: String = "any", // image | video | document | audio | any
        val receivedAt: Long = System.currentTimeMillis()
    )

    /** Returns candidate root folders for a messaging package. */
    fun foldersForPackage(packageName: String): List<File> {
        val storage = Environment.getExternalStorageDirectory() ?: return emptyList()
        val roots = mutableListOf<File>()

        fun add(vararg parts: String) {
            roots.add(File(storage, parts.joinToString(File.separator)))
        }

        when {
            packageName.contains("whatsapp", ignoreCase = true) -> {
                // Legacy path
                add("WhatsApp", "Media", "WhatsApp Images")
                add("WhatsApp", "Media", "WhatsApp Documents")
                add("WhatsApp", "Media", "WhatsApp Video")
                add("WhatsApp", "Media", "WhatsApp Audio")
                add("WhatsApp", "Media", "WhatsApp Animated Gifs")
                add("WhatsApp", "Media", "WhatsApp Stickers")
                // Android 11+ scoped media path
                add("Android", "media", "com.whatsapp", "WhatsApp", "Media", "WhatsApp Images")
                add("Android", "media", "com.whatsapp", "WhatsApp", "Media", "WhatsApp Documents")
                add("Android", "media", "com.whatsapp", "WhatsApp", "Media", "WhatsApp Video")
                add("Android", "media", "com.whatsapp", "WhatsApp", "Media", "WhatsApp Audio")
                add("Android", "media", "com.whatsapp.w4b", "WhatsApp Business", "Media", "WhatsApp Business Images")
                add("Android", "media", "com.whatsapp.w4b", "WhatsApp Business", "Media", "WhatsApp Business Documents")
                add("Android", "media", "com.whatsapp.w4b", "WhatsApp Business", "Media", "WhatsApp Business Video")
            }
            packageName.contains("telegram", ignoreCase = true) -> {
                add("Telegram", "Telegram Images")
                add("Telegram", "Telegram Documents")
                add("Telegram", "Telegram Video")
                add("Telegram", "Telegram Audio")
                add("Android", "media", "org.telegram.messenger", "Telegram", "Telegram Images")
                add("Android", "media", "org.telegram.messenger", "Telegram", "Telegram Documents")
                add("Android", "media", "org.telegram.messenger", "Telegram", "Telegram Video")
                add("Android", "media", "org.telegram.messenger", "Telegram", "Telegram Audio")
            }
            packageName.contains("signal", ignoreCase = true) ||
                packageName.contains("securesms", ignoreCase = true) -> {
                add("Signal")
                add("Android", "media", "org.thoughtcrime.securesms")
            }
            packageName.contains("viber", ignoreCase = true) -> {
                add("viber", "media")
                add("Android", "media", "com.viber.voip")
            }
            packageName.contains("discord", ignoreCase = true) -> {
                add("Download", "Discord")
                add("Android", "media", "com.discord")
            }
            packageName.contains("instagram", ignoreCase = true) -> {
                add("Android", "media", "com.instagram.android")
                add("Pictures", "Instagram")
            }
            packageName.contains("facebook.orca", ignoreCase = true) ||
                packageName.contains("messenger", ignoreCase = true) -> {
                add("Android", "media", "com.facebook.orca")
                add("Pictures", "Messenger")
            }
            packageName.contains("messaging", ignoreCase = true) ||
                packageName.contains("mms", ignoreCase = true) -> {
                add("Download")
                add("DCIM")
                add("Pictures")
                add("Documents")
            }
            else -> {
                add("Download")
                add("DCIM", "Camera")
                add("Pictures")
            }
        }

        // Always include common download landing spots as last resort
        add("Download")
        add("Downloads")

        return roots.distinctBy { it.absolutePath }
    }

    /**
     * Infer media kind from notification text (Photo, Video, Document, etc.).
     */
    fun inferHintFromText(text: String?, receivedAt: Long): MediaHint? {
        if (text.isNullOrBlank()) return null
        val t = text.trim()
        val lower = t.lowercase()

        // Explicit filename in notification
        val fileMatch = Regex(
            """([\w.\-]+\.(?:jpg|jpeg|png|gif|webp|mp4|mkv|avi|mov|pdf|doc|docx|xls|xlsx|ppt|pptx|apk|zip|rar|7z|txt|csv|mp3|m4a|ogg|opus|aac))""",
            RegexOption.IGNORE_CASE
        ).find(t)

        val kind = when {
            lower.contains("video") || lower.contains("🎥") -> "video"
            lower.contains("audio") || lower.contains("voice") || lower.contains("🎵") || lower.contains("🎤") -> "audio"
            lower.contains("document") || lower.contains("📄") || lower.contains("pdf") ||
                lower.contains("file") || lower.endsWith(".apk") || lower.contains("zip") -> "document"
            lower.contains("photo") || lower.contains("image") || lower.contains("📷") ||
                lower.contains("picture") || lower.contains("sticker") || lower.contains("gif") -> "image"
            fileMatch != null -> kindFromExtension(fileMatch.groupValues[1])
            else -> null
        }

        if (kind == null && fileMatch == null) return null

        return MediaHint(
            fileName = fileMatch?.groupValues?.get(1),
            kind = kind ?: "any",
            receivedAt = receivedAt
        )
    }

    private fun kindFromExtension(name: String): String {
        val ext = name.substringAfterLast('.', "").lowercase()
        return when (ext) {
            "jpg", "jpeg", "png", "gif", "webp" -> "image"
            "mp4", "mkv", "avi", "mov" -> "video"
            "mp3", "m4a", "ogg", "opus", "aac" -> "audio"
            else -> "document"
        }
    }

    /**
     * Finds the best matching file in app media folders near [hint.receivedAt].
     */
    fun resolveMedia(packageName: String, hint: MediaHint): File? {
        val folders = foldersForPackage(packageName)
        val windowStart = hint.receivedAt - 120_000L // 2 min before
        val windowEnd = hint.receivedAt + 180_000L // 3 min after (download lag)

        val candidates = mutableListOf<File>()

        for (folder in folders) {
            if (!folder.exists() || !folder.isDirectory) continue
            if (!folderMatchesKind(folder.name, hint.kind)) continue

            try {
                val files = folder.listFiles() ?: continue
                for (f in files) {
                    if (!f.isFile || f.length() <= 0L) continue
                    if (hint.fileName != null) {
                        if (f.name.equals(hint.fileName, ignoreCase = true) ||
                            f.name.contains(hint.fileName.substringBeforeLast('.'), ignoreCase = true)
                        ) {
                            candidates.add(f)
                        }
                    } else {
                        val modified = f.lastModified()
                        if (modified in windowStart..windowEnd && extensionMatchesKind(f.name, hint.kind)) {
                            candidates.add(f)
                        }
                    }
                }
            } catch (e: SecurityException) {
                Log.d(TAG, "No access to ${folder.absolutePath}: ${e.message}")
            } catch (e: Exception) {
                Log.d(TAG, "Scan folder failed ${folder.absolutePath}: ${e.message}")
            }
        }

        if (candidates.isEmpty()) {
            // Broader fallback: newest file in matching folders within 5 minutes
            val looseStart = hint.receivedAt - 60_000L
            val looseEnd = hint.receivedAt + 300_000L
            for (folder in folders) {
                if (!folder.exists() || !folder.isDirectory) continue
                if (!folderMatchesKind(folder.name, hint.kind) && hint.kind != "any") continue
                try {
                    val files = folder.listFiles() ?: continue
                    for (f in files) {
                        if (!f.isFile || f.length() <= 0L) continue
                        if (f.lastModified() in looseStart..looseEnd &&
                            extensionMatchesKind(f.name, hint.kind)
                        ) {
                            candidates.add(f)
                        }
                    }
                } catch (_: Exception) {
                }
            }
        }

        val best = candidates.maxByOrNull { it.lastModified() }
        if (best != null) {
            Log.i(TAG, "Resolved media for $packageName → ${best.absolutePath}")
        }
        return best
    }

    private fun folderMatchesKind(folderName: String, kind: String): Boolean {
        if (kind == "any") return true
        val n = folderName.lowercase()
        return when (kind) {
            "image" -> n.contains("image") || n.contains("photo") || n.contains("picture") ||
                n.contains("sticker") || n.contains("gif") || n == "dcim" || n == "download" || n == "downloads"
            "video" -> n.contains("video") || n == "download" || n == "downloads" || n == "dcim"
            "audio" -> n.contains("audio") || n.contains("voice") || n == "download" || n == "downloads"
            "document" -> n.contains("document") || n.contains("download") || n == "documents"
            else -> true
        }
    }

    private fun extensionMatchesKind(fileName: String, kind: String): Boolean {
        val ext = fileName.substringAfterLast('.', "").lowercase()
        if (ext.isEmpty()) return kind == "any" || kind == "document"
        return when (kind) {
            "image" -> ext in setOf("jpg", "jpeg", "png", "gif", "webp", "bmp", "heic")
            "video" -> ext in setOf("mp4", "mkv", "avi", "mov", "3gp", "webm")
            "audio" -> ext in setOf("mp3", "m4a", "ogg", "opus", "aac", "wav", "amr")
            "document" -> ext in setOf(
                "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "csv",
                "apk", "zip", "rar", "7z", "bin", "dat"
            )
            else -> true
        }
    }
}
