import 'dart:async';
import 'package:flutter/services.dart';

class NotificationBridge {
  static const MethodChannel _methodChannel =
      MethodChannel('com.safeshare.app/notifications');
  static const EventChannel _eventChannel =
      EventChannel('com.safeshare.app/notification_events');

  Stream<Map<String, dynamic>>? _notificationStream;

  /// Checks if Android has granted notification listener permission to SafeShare.
  Future<bool> isNotificationAccessGranted() async {
    try {
      final bool granted =
          await _methodChannel.invokeMethod('isNotificationAccessGranted') ?? false;
      return granted;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Android system settings directly to the notification listener screen.
  Future<bool> openNotificationAccessSettings() async {
    try {
      final bool success =
          await _methodChannel.invokeMethod('openNotificationAccessSettings') ?? false;
      return success;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Retrieves file path if app was opened via Android share menu.
  Future<String?> getSharedFile() async {
    try {
      final String? path = await _methodChannel.invokeMethod('getSharedFile');
      return path;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Clears pending shared file reference.
  Future<void> clearSharedFile() async {
    try {
      await _methodChannel.invokeMethod('clearSharedFile');
    } catch (_) {}
  }

  /// Simulates a synthetic test notification (for unit/integration testing & demos).
  Future<String?> simulateNotification({
    required String sourceApp,
    required String packageName,
    required String sender,
    String? text,
    bool isHiddenPreview = false,
  }) async {
    try {
      final String? id = await _methodChannel.invokeMethod('simulateNotification', {
        'sourceApp': sourceApp,
        'packageName': packageName,
        'sender': sender,
        'text': text,
        'isHiddenPreview': isHiddenPreview,
      });
      return id;
    } catch (_) {
      return null;
    }
  }

  /// Real-time stream of incoming notification events when app is active.
  Stream<Map<String, dynamic>> get notificationStream {
    _notificationStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
    return _notificationStream!;
  }
}
