import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/main_nav_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'providers/attachment_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/scan_history_provider.dart';
import 'providers/settings_provider.dart';

class SafeShareApp extends StatelessWidget {
  const SafeShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NotificationProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
        ChangeNotifierProvider(create: (_) => AttachmentProvider()..loadAttachmentHistory()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..loadSettings()),
      ],
      child: MaterialApp(
        title: 'SafeShare',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AppRoot(),
      ),
    );
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    if (settings.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(strokeWidth: 2.0),
        ),
      );
    }

    if (settings.isOnboardingCompleted) {
      return const MainNavScreen();
    } else {
      return const OnboardingScreen();
    }
  }
}
