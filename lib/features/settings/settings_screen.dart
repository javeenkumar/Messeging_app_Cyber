import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../providers/notification_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SettingsProvider>().loadSettings();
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
      context.read<SettingsProvider>().refreshStorageInfo();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final isMonitoring = notifProvider.isMonitoringActive;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings & Privacy'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        children: [
          // Section: Monitoring
          _buildSectionHeader('Notification Monitoring'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.border, width: 1.0),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    isMonitoring ? Icons.notifications_active : Icons.notifications_off_outlined,
                    color: isMonitoring ? AppColors.safeGreen : AppColors.warningAmber,
                  ),
                  title: const Text('Listener Permission Status', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    isMonitoring ? 'Active — capturing notifications' : 'Disabled in Android Settings',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isMonitoring ? AppColors.safeGreen : AppColors.warningAmber,
                    ),
                  ),
                  trailing: OutlinedButton(
                    onPressed: () => notifProvider.openSettings(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Configure', style: TextStyle(fontSize: 12.0)),
                  ),
                ),
                const Divider(height: 1.0),
                const Padding(
                  padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xxs),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Monitored Messaging Applications:',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    ),
                  ),
                ),
                _buildAppSwitchTile(
                  title: 'WhatsApp',
                  package: 'com.whatsapp',
                  enabled: settings.enabledPackages.contains('com.whatsapp'),
                  onChanged: (val) => settings.togglePackage('com.whatsapp', val),
                ),
                _buildAppSwitchTile(
                  title: 'WhatsApp Business',
                  package: 'com.whatsapp.w4b',
                  enabled: settings.enabledPackages.contains('com.whatsapp.w4b'),
                  onChanged: (val) => settings.togglePackage('com.whatsapp.w4b', val),
                ),
                _buildAppSwitchTile(
                  title: 'Google Messages (SMS)',
                  package: 'com.google.android.apps.messaging',
                  enabled: settings.enabledPackages.contains('com.google.android.apps.messaging'),
                  onChanged: (val) => settings.togglePackage('com.google.android.apps.messaging', val),
                ),
                _buildAppSwitchTile(
                  title: 'Telegram',
                  package: 'org.telegram.messenger',
                  enabled: settings.enabledPackages.contains('org.telegram.messenger'),
                  onChanged: (val) => settings.togglePackage('org.telegram.messenger', val),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Section: Privacy & Data Retention
          _buildSectionHeader('Privacy & Local Storage'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.border, width: 1.0),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  value: settings.remoteReputationEnabled,
                  onChanged: (val) => settings.setRemoteReputation(val),
                  title: const Text('Online Threat Reputation Checks', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                    'When enabled, detected URLs can optionally be cross-referenced with external threat intelligence APIs. Off by default for privacy.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                ),
                const Divider(height: 1.0),
                ListTile(
                  leading: const Icon(Icons.storage_outlined, color: AppColors.textSecondary),
                  title: const Text('Local SQLite Storage', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${settings.totalStoredRecords} message scan records currently saved on this device.',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final historyProvider = context.read<ScanHistoryProvider>();
                      final confirmed = await ConfirmationDialog.show(
                        context: context,
                        title: 'Erase All Scan History',
                        content:
                            'This will delete all saved scan records and attachment logs from the internal SQLite database.',
                        confirmLabel: 'Erase All',
                        isDestructive: true,
                      );
                      if (confirmed && mounted) {
                        await historyProvider.clearAllHistory();
                        if (!mounted) return;
                        await notifProvider.refreshRecentRecords();
                        await settings.refreshStorageInfo();
                        messenger.showSnackBar(
                          const SnackBar(content: Text('All scan history erased.')),
                        );
                      }
                    },
                    child: const Text('Clear', style: TextStyle(color: AppColors.alertRed, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Section: About & Limitations
          _buildSectionHeader('About & Final Year Project'),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.border, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield, size: 18.0, color: AppColors.primary),
                    SizedBox(width: AppSpacing.xs),
                    Text(
                      'SafeShare — Final Year Project (FYP)',
                      style: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                const Text(
                  'Version: ${AppStrings.projectVersion}',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Platform Limitations & Academic Context:',
                  style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                const Text(
                  '• SafeShare relies on Android\'s NotificationListenerService to read notification preview text.\n'
                  '• If a messaging app suppresses notification previews (e.g. "2 new messages"), SafeShare marks the content as "Not scanned".\n'
                  '• Attachments cannot be intercepted through notifications due to Android sandboxing; files must be explicitly shared or selected.\n'
                  '• Heuristic scores estimate scam risk and do not guarantee safety.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs, left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14.0,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  Widget _buildAppSwitchTile({
    required String title,
    required String package,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      value: enabled,
      onChanged: onChanged,
      dense: true,
      title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
      subtitle: Text(package, style: const TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
    );
  }
}
