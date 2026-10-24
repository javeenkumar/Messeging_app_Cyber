import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/monitored_apps.dart';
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
    final enabledCount = settings.enabledPackages.length;
    final totalApps = MonitoredApps.allApps.length;
    final allEnabled = enabledCount >= totalApps;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60.0),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.borderSubtle, width: 1.0),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x06000000),
                offset: Offset(0, 1),
                blurRadius: 6.0,
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
              child: Row(
                children: [
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.tune_rounded,
                        size: 20.0,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Security Settings',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          letterSpacing: -0.3,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        'APP SENSORS & PRIVACY',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          fontFamily: 'monospace',
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        children: [
          // ── Section 1: Android Listener Permission Status ──────────────────
          _buildSectionHeader('NOTIFICATION ACCESS STATUS'),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusXl,
              border: Border.all(
                color: isMonitoring ? AppColors.safeGreenBorder : AppColors.warningAmberBorder,
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x05000000), blurRadius: 4.0, offset: Offset(0, 1)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40.0,
                  height: 40.0,
                  decoration: BoxDecoration(
                    color: isMonitoring ? AppColors.safeGreenBg : AppColors.warningAmberBg,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Center(
                    child: Icon(
                      isMonitoring ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                      color: isMonitoring ? AppColors.safeGreen : AppColors.warningAmber,
                      size: 22.0,
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            isMonitoring ? 'Listener Connected' : 'Access Required',
                            style: const TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textHeading,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: isMonitoring ? AppColors.safeGreenBg : AppColors.warningAmberBg,
                              borderRadius: AppSpacing.borderRadiusPill,
                            ),
                            child: Text(
                              isMonitoring ? 'ACTIVE' : 'OFF',
                              style: TextStyle(
                                fontSize: 9.0,
                                fontWeight: FontWeight.w700,
                                color: isMonitoring ? AppColors.safeGreenDeep : AppColors.warningAmberDeep,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        isMonitoring
                            ? 'SafeShare intercepts incoming message notifications.'
                            : 'Enable listener permission in Android Settings.',
                        style: const TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6.0),
                OutlinedButton(
                  onPressed: () => notifProvider.openSettings(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Configure', style: TextStyle(fontSize: 12.0)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // ── Section 2: All Messaging App Toggles ───────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _buildSectionHeader('MONITORED MESSAGING APPS'),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: AppSpacing.borderRadiusPill,
                ),
                child: Text(
                  '$enabledCount of $totalApps ACTIVE',
                  style: const TextStyle(
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFamily: 'monospace',
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),

          // Master Switch Banner: Toggle All Messaging Apps
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: AppSpacing.borderRadiusMd,
              border: Border.all(color: AppColors.borderSubtle, width: 1.0),
            ),
            child: Row(
              children: [
                const Icon(Icons.security_rounded, size: 20.0, color: AppColors.primary),
                const SizedBox(width: 10.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Master App Protection',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                        ),
                      ),
                      Text(
                        'Enable or disable all supported messaging platforms',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: allEnabled,
                  activeColor: AppColors.primary,
                  onChanged: (val) => settings.setAllPackages(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12.0),

          // 2A: Instant Messaging Category
          _buildAppCategoryGroup(
            categoryTitle: MonitoredApps.catInstantMessaging,
            categoryIcon: Icons.forum_rounded,
            apps: MonitoredApps.allApps
                .where((a) => a.category == MonitoredApps.catInstantMessaging)
                .toList(),
            settings: settings,
          ),
          const SizedBox(height: 12.0),

          // 2B: SMS & RCS Category
          _buildAppCategoryGroup(
            categoryTitle: MonitoredApps.catSmsRcs,
            categoryIcon: Icons.textsms_rounded,
            apps: MonitoredApps.allApps
                .where((a) => a.category == MonitoredApps.catSmsRcs)
                .toList(),
            settings: settings,
          ),
          const SizedBox(height: 12.0),

          // 2C: Social & Communities Category
          _buildAppCategoryGroup(
            categoryTitle: MonitoredApps.catSocialCommunities,
            categoryIcon: Icons.people_alt_rounded,
            apps: MonitoredApps.allApps
                .where((a) => a.category == MonitoredApps.catSocialCommunities)
                .toList(),
            settings: settings,
          ),
          const SizedBox(height: 20.0),

          // ── Section 3: Privacy & Local Storage ─────────────────────────────
          _buildSectionHeader('PRIVACY & LOCAL DATABASE'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusXl,
              border: Border.all(color: AppColors.borderSubtle, width: 1.0),
              boxShadow: const [
                BoxShadow(color: Color(0x05000000), blurRadius: 4.0, offset: Offset(0, 1)),
              ],
            ),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: settings.remoteReputationEnabled,
                  activeColor: AppColors.primary,
                  onChanged: (val) => settings.setRemoteReputation(val),
                  title: const Text(
                    'Online Threat Intelligence APIs',
                    style: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700, color: AppColors.textHeading),
                  ),
                  subtitle: const Text(
                    'Cross-reference detected URLs with external threat lookup services. Disabled by default for strict zero-trust privacy.',
                    style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                  ),
                ),
                const Divider(height: 1.0, color: AppColors.borderSubtle),
                ListTile(
                  leading: Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: const Center(
                      child: Icon(Icons.storage_rounded, size: 20.0, color: AppColors.textSecondary),
                    ),
                  ),
                  title: const Text(
                    'Local Device SQLite Storage',
                    style: TextStyle(fontSize: 14.0, fontWeight: FontWeight.w700, color: AppColors.textHeading),
                  ),
                  subtitle: Text(
                    '${settings.totalStoredRecords} message and media records stored locally on this phone.',
                    style: const TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                  ),
                  trailing: OutlinedButton(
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
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.alertRed,
                      side: const BorderSide(color: AppColors.alertRedBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Clear All', style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // ── Section 4: System & FYP Academic Info ──────────────────────────
          _buildSectionHeader('ABOUT SAFESHARE & ARCHITECTURE'),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.borderRadiusXl,
              border: Border.all(color: AppColors.borderSubtle, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32.0,
                      height: 32.0,
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        borderRadius: AppSpacing.borderRadiusMd,
                      ),
                      child: const Center(
                        child: Icon(Icons.school_rounded, size: 18.0, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Final Year Project (Cybersecurity)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textHeading,
                          ),
                        ),
                        Text(
                          'SafeShare Client v1.0.3+4 • Defense Engine v4.2',
                          style: TextStyle(
                            fontSize: 11.0,
                            color: AppColors.textMuted,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10.0),
                const Text(
                  'SafeShare is an automated pre-download mobile protection framework that analyzes incoming messaging attachments, links, and APK files locally via heuristic sandboxing without transmitting personal message content outside the device.',
                  style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24.0),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2.0, bottom: 6.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
          fontFamily: 'monospace',
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildAppCategoryGroup({
    required String categoryTitle,
    required IconData categoryIcon,
    required List<MonitoredAppInfo> apps,
    required SettingsProvider settings,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusXl,
        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
        boxShadow: const [
          BoxShadow(color: Color(0x05000000), blurRadius: 4.0, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Group Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14.0, 12.0, 14.0, 6.0),
            child: Row(
              children: [
                Icon(categoryIcon, size: 16.0, color: AppColors.textMuted),
                const SizedBox(width: 6.0),
                Text(
                  categoryTitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textHeading,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1.0, color: AppColors.borderSubtle),

          // List of apps in this category
          Column(
            children: [
              for (int i = 0; i < apps.length; i++) ...[
                if (i > 0) const Divider(height: 1.0, color: AppColors.borderSubtle),
                Builder(
                  builder: (context) {
                    final app = apps[i];
                    final isEnabled = settings.enabledPackages.contains(app.packageName);
                    final isInstalled = settings.isPackageInstalled(app.packageName);

                    return Opacity(
                      opacity: isInstalled ? 1.0 : 0.45,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        child: Row(
                          children: [
                            // Brand Icon
                            Container(
                              width: 38.0,
                              height: 38.0,
                              decoration: BoxDecoration(
                                color: isInstalled
                                    ? app.brandColor.withOpacity(0.12)
                                    : AppColors.surfaceContainerHigh,
                                borderRadius: AppSpacing.borderRadiusMd,
                              ),
                              child: Center(
                                child: Icon(
                                  app.icon,
                                  size: 20.0,
                                  color: isInstalled ? app.brandColor : AppColors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12.0),

                            // App Title & Package
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          app.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textHeading,
                                          ),
                                        ),
                                      ),
                                      if (isEnabled && isInstalled) ...[
                                        const SizedBox(width: 6.0),
                                        Container(
                                          width: 5.0,
                                          height: 5.0,
                                          decoration: const BoxDecoration(
                                            color: AppColors.safeGreen,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                      if (!isInstalled) ...[
                                        const SizedBox(width: 6.0),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5.0,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceSubtle,
                                            borderRadius: AppSpacing.borderRadiusPill,
                                            border: Border.all(
                                              color: AppColors.borderStrong,
                                              width: 1.0,
                                            ),
                                          ),
                                          child: const Text(
                                            'NOT INSTALLED',
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textMuted,
                                              fontFamily: 'monospace',
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2.0),
                                  Text(
                                    app.packageName,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textMuted,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  const SizedBox(height: 1.0),
                                  Text(
                                    isInstalled ? app.subtitle : 'Install the app to enable monitoring',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Switch Toggle
                            Switch.adaptive(
                              value: isEnabled && isInstalled,
                              activeColor: app.brandColor,
                              // disabled (grayed out) if not installed
                              onChanged: isInstalled
                                  ? (val) => settings.togglePackage(app.packageName, val)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
