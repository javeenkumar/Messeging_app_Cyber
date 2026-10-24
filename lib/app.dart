import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'features/navigation/main_nav_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'providers/attachment_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/scan_history_provider.dart';
import 'providers/settings_provider.dart';
import 'services/permission_service.dart';

class SafeShareApp extends StatelessWidget {
  const SafeShareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => ScanHistoryProvider()),
        ChangeNotifierProvider(create: (_) => AttachmentProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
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

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  @override
  void initState() {
    super.initState();
    // Safely initialize providers after the first frame completes to prevent build-time setState errors
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Request notification + file access permissions together on startup
      await PermissionService.requestStartupPermissions();
      if (!mounted) return;
      context.read<SettingsProvider>().loadSettings();
      context.read<NotificationProvider>().initialize();
      context.read<AttachmentProvider>().loadAttachmentHistory();
    });
  }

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
