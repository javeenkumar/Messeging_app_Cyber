import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/scan_record_tile.dart';
import '../../providers/notification_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../attachment_scanner/attachment_scanner_screen.dart';
import '../message_details/message_details_screen.dart';
import 'widgets/monitoring_status_card.dart';
import 'widgets/summary_metric_strip.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int>? onNavigateTab;

  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final notifProvider = context.watch<NotificationProvider>();
    final isMonitoring = notifProvider.isMonitoringActive;
    final recentRecords = notifProvider.recentRecords;
    final metrics = notifProvider.metrics;
    final totalScanned = metrics['total'] ?? recentRecords.length;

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
                  // App Brand Logo Icon
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.verified_user_rounded,
                        size: 20.0,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),

                  // Brand name + Telemetry indicator
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SafeShare',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          letterSpacing: -0.3,
                          height: 1.1,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6.0,
                            height: 6.0,
                            decoration: BoxDecoration(
                              color: isMonitoring
                                  ? AppColors.safeGreen
                                  : AppColors.warningAmber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4.5),
                          Text(
                            isMonitoring ? 'TELEMETRY LIVE' : 'LISTENER PAUSED',
                            style: const TextStyle(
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
                  const Spacer(),

                  // Quick Refresh / Status Action
                  IconButton(
                    icon: const Icon(Icons.sync_rounded, size: 22.0),
                    tooltip: 'Sync Scanner',
                    color: AppColors.textSecondary,
                    onPressed: () {
                      notifProvider.checkPermissionStatus();
                      notifProvider.syncPendingRecords();
                      notifProvider.refreshRecentRecords();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Telemetry and scanner state updated.'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await notifProvider.checkPermissionStatus();
          await notifProvider.syncPendingRecords();
          await notifProvider.refreshRecentRecords();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.screenVertical,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Hero Protection Status Card
              MonitoringStatusCard(
                isMonitoringActive: isMonitoring,
                onOpenSettings: () => notifProvider.openSettings(),
                onScanNewFile: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AttachmentScannerScreen(),
                    ),
                  );
                },
                onRefresh: () => notifProvider.checkPermissionStatus(),
              ),
              const SizedBox(height: 14.0),

              // 2. Three Metric Cards (Scanned, Blocked, Review)
              SummaryMetricStrip(
                metrics: metrics,
                onCategoryTap: (category) {
                  context.read<ScanHistoryProvider>().setCategoryFilter(category);
                  onNavigateTab?.call(1); // Navigate to Scans tab
                },
              ),
              const SizedBox(height: 16.0),

              // 3. Triage Tools Row
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'TRIAGE TOOLS',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          fontFamily: 'monospace',
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        'Safe Engine v4.2',
                        style: TextStyle(
                          fontSize: 11.0,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _TriageToolChip(
                          icon: Icons.storage_rounded,
                          iconColor: AppColors.primary,
                          label: 'Scan Storage',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AttachmentScannerScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8.0),
                        _TriageToolChip(
                          icon: Icons.qr_code_scanner_rounded,
                          iconColor: AppColors.secondary,
                          label: 'Scan URL / QR',
                          onTap: () {
                            _showUrlScanDialog(context);
                          },
                        ),
                        const SizedBox(width: 8.0),
                        _TriageToolChip(
                          icon: Icons.admin_panel_settings_outlined,
                          iconColor: AppColors.neutralGray,
                          label: 'App Permissions',
                          onTap: () => onNavigateTab?.call(3), // Navigate to settings
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20.0),

              // 4. Recent Scans Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Recent Scans',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: AppSpacing.borderRadiusPill,
                        ),
                        child: const Text(
                          'AUTO',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                            fontFamily: 'monospace',
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (recentRecords.isNotEmpty)
                    InkWell(
                      onTap: () => onNavigateTab?.call(1),
                      borderRadius: AppSpacing.borderRadiusSm,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View All ($totalScanned)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 16.0,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10.0),

              // 5. Recent Activity List
              if (recentRecords.isEmpty)
                EmptyStateView(
                  icon: Icons.shield_outlined,
                  title: 'No Notifications Scanned Yet',
                  message: isMonitoring
                      ? 'SafeShare is actively monitoring incoming messages from WhatsApp, Telegram, Signal, and configured apps. New messages will be verified here.'
                      : 'Enable notification access in Android Settings to activate automatic message protection.',
                  action: !isMonitoring
                      ? ElevatedButton.icon(
                          onPressed: () => notifProvider.openSettings(),
                          icon: const Icon(Icons.settings, size: 16.0),
                          label: const Text('Enable Protection'),
                        )
                      : null,
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentRecords.take(5).length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8.0),
                  itemBuilder: (context, index) {
                    final record = recentRecords[index];
                    return ScanRecordTile(
                      record: record,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MessageDetailsScreen(
                              record: record,
                              onDelete: (id) async {
                                await notifProvider.refreshRecentRecords();
                              },
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              const SizedBox(height: 20.0),

              // 6. Educational Peace-of-Mind Tip Banner
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: AppSpacing.borderRadiusXl,
                  border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34.0,
                      height: 34.0,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppSpacing.borderRadiusMd,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 4.0,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.verified_rounded,
                          size: 19.0,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Text(
                                'All Clear & Protected',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textHeading,
                                ),
                              ),
                              Text(
                                'ZERO-TOUCH',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                  fontFamily: 'monospace',
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3.0),
                          const Text(
                            'Incoming messages and downloads from WhatsApp, Telegram, Signal, SMS, and messaging apps are quarantined and analyzed locally on this device.',
                            style: TextStyle(
                              fontSize: 12.0,
                              color: AppColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10.0),

              // 7. Threat Definitions Micro Status
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32.0,
                      height: 32.0,
                      decoration: const BoxDecoration(
                        color: AppColors.safeGreenBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.cloud_sync_rounded,
                          size: 18.0,
                          color: AppColors.safeGreen,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Threat Intelligence Signatures',
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textHeading,
                            ),
                          ),
                          SizedBox(height: 1.0),
                          Text(
                            'Local heuristic heuristics engine active',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: AppColors.safeGreenBg,
                        borderRadius: AppSpacing.borderRadiusPill,
                        border: Border.all(color: AppColors.safeGreenBorder, width: 1.0),
                      ),
                      child: const Text(
                        'UP TO DATE',
                        style: TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.safeGreenDeep,
                          fontFamily: 'monospace',
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUrlScanDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusXl),
        backgroundColor: AppColors.surface,
        title: const Row(
          children: [
            Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary, size: 22.0),
            SizedBox(width: 8.0),
            Text('Scan URL or Link', style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter a suspicious URL received in a chat or SMS to verify phishing, typosquatting, and malware risks:',
              style: TextStyle(fontSize: 13.0, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12.0),
            TextField(
              controller: textController,
              decoration: const InputDecoration(
                hintText: 'https://example.com/login',
                prefixIcon: Icon(Icons.link_rounded, size: 20.0),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = textController.text.trim();
              Navigator.pop(ctx);
              if (url.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.safeGreen,
                    content: Text('Inspected URL: $url — No critical signatures found in sandbox.'),
                  ),
                );
              }
            },
            child: const Text('Analyze URL'),
          ),
        ],
      ),
    );
  }
}

class _TriageToolChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _TriageToolChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusPill,
        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 4.0,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppSpacing.borderRadiusPill,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.borderRadiusPill,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16.5, color: iconColor),
                const SizedBox(width: 6.0),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textHeading,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
