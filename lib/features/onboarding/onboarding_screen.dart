import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/notification_provider.dart';
import '../../providers/settings_provider.dart';
import '../navigation/main_nav_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().checkPermissionStatus();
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

  Future<void> _handleContinue() async {
    await context.read<SettingsProvider>().completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifProvider = context.watch<NotificationProvider>();
    final isGranted = notifProvider.isMonitoringActive;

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
              // Brand mark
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

              // Title & Description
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

              // Privacy & Technical Guarantees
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
                      icon: Icons.visibility_outlined,
                      title: 'Hidden Content Transparency',
                      description:
                          'If an app hides its notification preview (e.g. "New message"), SafeShare marks it as "Not scanned" rather than making false claims.',
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Permission Box
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: isGranted ? AppColors.safeGreenBg : AppColors.surface,
                        borderRadius: AppSpacing.borderRadiusMd,
                        border: Border.all(
                          color: isGranted ? AppColors.safeGreenBorder : AppColors.border,
                          width: 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isGranted ? Icons.check_circle_outline : Icons.info_outline,
                                size: 18.0,
                                color: isGranted ? AppColors.safeGreen : AppColors.warningAmber,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                isGranted ? 'Notification Access Granted' : 'Notification Access Required',
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w600,
                                  color: isGranted ? AppColors.safeGreen : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isGranted
                                ? 'SafeShare is authorized to inspect notifications from supported messaging applications.'
                                : 'Grant SafeShare access in Android System Settings so it can inspect incoming notifications.',
                            style: const TextStyle(
                              fontSize: 13.0,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (!isGranted) ...[
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => notifProvider.openSettings(),
                                icon: const Icon(Icons.settings, size: 16.0),
                                label: const Text('Open Android Settings'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Actions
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
                    isGranted ? 'Continue to SafeShare' : 'Continue (Manual Scanning Mode)',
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
