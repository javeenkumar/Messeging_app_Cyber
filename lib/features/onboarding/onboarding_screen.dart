import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/permission_service.dart';
import '../navigation/main_nav_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with WidgetsBindingObserver {
  bool _runtimeNotificationsGranted = false;
  bool _storageGranted = false;
  bool _requestingPermissions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestAllPermissions();
      if (mounted) {
        context.read<NotificationProvider>().checkPermissionStatus();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<NotificationProvider>().checkPermissionStatus();
    }
  }

  Future<void> _requestAllPermissions() async {
    if (_requestingPermissions) return;
    setState(() => _requestingPermissions = true);
    try {
      final result = await PermissionService.requestStartupPermissions();
      if (!mounted) return;
      setState(() {
        _runtimeNotificationsGranted = result['notifications'] == true;
        _storageGranted = result['storage'] == true;
      });
    } finally {
      if (mounted) setState(() => _requestingPermissions = false);
    }
  }

  Future<void> _handleContinue() async {
    // Ensure permissions were prompted before entering the app
    if (!_runtimeNotificationsGranted || !_storageGranted) {
      await _requestAllPermissions();
    }
    if (!mounted) return;
    await context.read<SettingsProvider>().completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifProvider = context.watch<NotificationProvider>();
    final isListenerGranted = notifProvider.isMonitoringActive;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.screenVertical,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: AppColors.primarySubtle,
                      borderRadius: AppSpacing.borderRadiusSm,
                      border: Border.all(color: AppColors.border, width: 1.0),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      size: 24.0,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SafeShare',
                        style: TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        'Security & Privacy Onboarding',
                        style: TextStyle(
                          fontSize: 12.0,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              const Text(
                'AI-Powered Message Scam Protection',
                style: TextStyle(
                  fontSize: 22.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'SafeShare analyzes incoming notification text from WhatsApp and messaging apps to alert you to phishing links, OTP theft, and financial fraud.',
                style: TextStyle(
                  fontSize: 14.0,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              Expanded(
                child: ListView(
                  children: [
                    _buildInfoTile(
                      icon: Icons.lock_outline,
                      title: '100% Local Processing',
                      description:
                          'All threat checks run completely on your device. Your conversations are never uploaded to any remote cloud servers.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _buildInfoTile(
                      icon: Icons.notifications_active_outlined,
                      title: 'Why Notification Access is Needed',
                      description:
                          'Android requires explicit permission for SafeShare to read notification preview text. SafeShare cannot and will not access other apps\' private databases.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _buildInfoTile(
                      icon: Icons.folder_open_outlined,
                      title: 'Why File Access is Needed',
                      description:
                          'File access lets SafeShare scan shared documents/APKs and save safe media previews to Downloads.',
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Runtime permissions batch status
                    _buildPermissionStatusCard(
                      title: 'App Permissions',
                      granted: _runtimeNotificationsGranted && _storageGranted,
                      grantedText: 'Notification and file access permissions granted.',
                      deniedText:
                          'Allow notification and file access when Android prompts you. Both are requested together.',
                      actionLabel: _requestingPermissions ? 'Requesting…' : 'Allow Permissions',
                      onAction: _requestingPermissions ? null : _requestAllPermissions,
                      details: [
                        'Notifications: ${_runtimeNotificationsGranted ? 'Granted' : 'Needed'}',
                        'File / Media: ${_storageGranted ? 'Granted' : 'Needed'}',
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Notification listener (system settings — cannot be runtime dialog)
                    _buildPermissionStatusCard(
                      title: isListenerGranted
                          ? 'Notification Listener Granted'
                          : 'Notification Listener Required',
                      granted: isListenerGranted,
                      grantedText:
                          'SafeShare is authorized to inspect notifications from supported messaging applications.',
                      deniedText:
                          'Open Android Settings and enable SafeShare under Notification access so messages can be scanned automatically.',
                      actionLabel: 'Open Android Settings',
                      onAction: isListenerGranted ? null : () => notifProvider.openSettings(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 48.0,
                child: ElevatedButton(
                  onPressed: _handleContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: Text(
                    isListenerGranted
                        ? 'Continue to SafeShare'
                        : 'Continue (Manual Scanning Mode)',
                    style: const TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Center(
                child: Text(
                  'You can modify permissions anytime in Settings.',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionStatusCard({
    required String title,
    required bool granted,
    required String grantedText,
    required String deniedText,
    required String actionLabel,
    VoidCallback? onAction,
    List<String>? details,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: granted ? AppColors.safeGreenBg : AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(
          color: granted ? AppColors.safeGreenBorder : AppColors.border,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                granted ? Icons.check_circle_outline : Icons.info_outline,
                size: 18.0,
                color: granted ? AppColors.safeGreen : AppColors.warningAmber,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                    color: granted ? AppColors.safeGreen : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            granted ? grantedText : deniedText,
            style: const TextStyle(
              fontSize: 13.0,
              color: AppColors.textSecondary,
            ),
          ),
          if (details != null) ...[
            const SizedBox(height: AppSpacing.xs),
            ...details.map(
              (line) => Text(
                '• $line',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ),
          ],
          if (onAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.security, size: 16.0),
                label: Text(actionLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20.0, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
