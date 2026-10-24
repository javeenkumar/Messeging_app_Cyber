import 'package:flutter/material.dart';

class MonitoredAppInfo {
  final String packageName;
  final String name;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color brandColor;

  const MonitoredAppInfo({
    required this.packageName,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.brandColor,
  });
}

class MonitoredApps {
  MonitoredApps._();

  static const String catInstantMessaging = 'Instant Messaging';
  static const String catSmsRcs = 'SMS & RCS';
  static const String catSocialCommunities = 'Social & Communities';

  static const List<MonitoredAppInfo> allApps = [
    // Instant Messaging & Encrypted Chat
    MonitoredAppInfo(
      packageName: 'com.whatsapp',
      name: 'WhatsApp',
      subtitle: 'Chats, groups & received media downloads',
      category: catInstantMessaging,
      icon: Icons.chat_rounded,
      brandColor: Color(0xFF25D366),
    ),
    MonitoredAppInfo(
      packageName: 'com.whatsapp.w4b',
      name: 'WhatsApp Business',
      subtitle: 'Commercial messages & customer attachments',
      category: catInstantMessaging,
      icon: Icons.store_rounded,
      brandColor: Color(0xFF128C7E),
    ),
    MonitoredAppInfo(
      packageName: 'org.telegram.messenger',
      name: 'Telegram',
      subtitle: 'Cloud chats, public channels & APK files',
      category: catInstantMessaging,
      icon: Icons.send_rounded,
      brandColor: Color(0xFF2AABEE),
    ),
    MonitoredAppInfo(
      packageName: 'org.thoughtcrime.securesms',
      name: 'Signal',
      subtitle: 'End-to-end encrypted private messaging',
      category: catInstantMessaging,
      icon: Icons.lock_rounded,
      brandColor: Color(0xFF3A76F0),
    ),
    MonitoredAppInfo(
      packageName: 'com.viber.voip',
      name: 'Viber',
      subtitle: 'Rakuten Viber messaging & shared links',
      category: catInstantMessaging,
      icon: Icons.phone_in_talk_rounded,
      brandColor: Color(0xFF7360F2),
    ),

    // SMS & RCS Carrier Messaging
    MonitoredAppInfo(
      packageName: 'com.google.android.apps.messaging',
      name: 'Google Messages',
      subtitle: 'Carrier SMS, MMS & RCS rich messages',
      category: catSmsRcs,
      icon: Icons.textsms_rounded,
      brandColor: Color(0xFF1A73E8),
    ),
    MonitoredAppInfo(
      packageName: 'com.samsung.android.messaging',
      name: 'Samsung Messages',
      subtitle: 'Default Samsung Galaxy SMS application',
      category: catSmsRcs,
      icon: Icons.message_rounded,
      brandColor: Color(0xFF0072C6),
    ),
    MonitoredAppInfo(
      packageName: 'com.android.mms',
      name: 'Android Messages (AOSP)',
      subtitle: 'Stock Android SMS & MMS carrier application',
      category: catSmsRcs,
      icon: Icons.sms_rounded,
      brandColor: Color(0xFF5F6368),
    ),

    // Social & Communities
    MonitoredAppInfo(
      packageName: 'com.facebook.orca',
      name: 'Messenger (Facebook)',
      subtitle: 'Meta direct messages & file attachments',
      category: catSocialCommunities,
      icon: Icons.forum_rounded,
      brandColor: Color(0xFF0084FF),
    ),
    MonitoredAppInfo(
      packageName: 'com.instagram.android',
      name: 'Instagram Direct',
      subtitle: 'Direct messages, stories & shared links',
      category: catSocialCommunities,
      icon: Icons.camera_alt_rounded,
      brandColor: Color(0xFFE1306C),
    ),
    MonitoredAppInfo(
      packageName: 'com.discord',
      name: 'Discord',
      subtitle: 'Servers, channels, bots & direct messages',
      category: catSocialCommunities,
      icon: Icons.sports_esports_rounded,
      brandColor: Color(0xFF5865F2),
    ),
  ];

  static List<String> get allPackageNames =>
      allApps.map((a) => a.packageName).toList();

  static MonitoredAppInfo? findByPackage(String packageName) {
    for (final app in allApps) {
      if (app.packageName == packageName) return app;
    }
    return null;
  }
}
