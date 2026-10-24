import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Requests runtime permissions needed by SafeShare in one batch on first launch.
class PermissionService {
  /// Asks for notification + file/media access together.
  /// Notification Listener access still requires Android Settings (system restriction).
  static Future<Map<String, bool>> requestStartupPermissions() async {
    if (!Platform.isAndroid) {
      return {'notifications': true, 'storage': true};
    }

    try {
      final permissions = <Permission>[
        Permission.notification,
        Permission.photos,
        Permission.videos,
        Permission.audio,
        Permission.storage,
        // Needed to read WhatsApp/Telegram Media folders on Android 11+
        Permission.manageExternalStorage,
      ];

      final statuses = await permissions.request();

      final notificationGranted =
          statuses[Permission.notification]?.isGranted == true ||
              statuses[Permission.notification]?.isLimited == true;

      final storageGranted =
          statuses[Permission.photos]?.isGranted == true ||
              statuses[Permission.photos]?.isLimited == true ||
              statuses[Permission.videos]?.isGranted == true ||
              statuses[Permission.storage]?.isGranted == true ||
              statuses[Permission.storage]?.isLimited == true ||
              statuses[Permission.manageExternalStorage]?.isGranted == true;

      debugPrint(
        'SafeShare permissions — notifications: $notificationGranted, storage/media: $storageGranted',
      );

      return {
        'notifications': notificationGranted,
        'storage': storageGranted,
      };
    } catch (e) {
      debugPrint('PermissionService request error: $e');
      return {'notifications': false, 'storage': false};
    }
  }

  static Future<bool> openAppSettingsPage() => openAppSettings();
}
