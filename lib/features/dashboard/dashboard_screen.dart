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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: AppSpacing.screenHorizontal,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5.0),
              decoration: const BoxDecoration(
                color: AppColors.primarySubtle,
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: const Icon(Icons.shield_outlined, size: 20.0, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.xs),
            const Text(
              'SafeShare',
              style: TextStyle(
                fontSize: 19.0,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 22.0),
            tooltip: 'Refresh Status',
            onPressed: () {
              notifProvider.checkPermissionStatus();
              notifProvider.syncPendingRecords();
              notifProvider.refreshRecentRecords();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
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
              // Page Title
              const Text(
                'Security Overview',
                style: TextStyle(
                  fontSize: 24.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Real-time protection against messaging fraud, malicious URLs, and social engineering.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // 1. Live Notification Monitoring Card
              MonitoringStatusCard(
                isMonitoringActive: isMonitoring,
                onOpenSettings: () => notifProvider.openSettings(),
                onRefresh: () => notifProvider.checkPermissionStatus(),
              ),
              const SizedBox(height: AppSpacing.md),

              // 2. Summary Metric Strip
              SummaryMetricStrip(
                metrics: metrics,
                onCategoryTap: (category) {
                  if (category != null && onNavigateTab != null) {
                    context.read<ScanHistoryProvider>().setCategoryFilter(category);
                    onNavigateTab!(1); // Navigate to history / received items tab
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // 3. File Scanner Quick Action
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.border, width: 1.0),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attachment, size: 20.0, color: AppColors.primary),
                    const SizedBox(width: AppSpacing.sm),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Document or APK File',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Inspect suspicious files and file signatures locally.',
                            style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AttachmentScannerScreen()),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Scan File', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 4. Recent Activity Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Activity',
                    style: TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (recentRecords.isNotEmpty)
                    TextButton(
                      onPressed: () => onNavigateTab?.call(1),
                      child: const Text('View All', style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // Recent records list or clean production empty state
              if (recentRecords.isEmpty)
                EmptyStateView(
                  icon: Icons.notifications_none_outlined,
                  title: 'No Notifications Scanned Yet',
                  message: isMonitoring
                      ? 'SafeShare is actively monitoring incoming messages from WhatsApp and supported apps. When a notification arrives, it will be analyzed and displayed here.'
                      : 'Enable notification access in Android Settings to allow SafeShare to analyze incoming notifications automatically.',
                  action: !isMonitoring
                      ? ElevatedButton.icon(
                          onPressed: () => notifProvider.openSettings(),
                          icon: const Icon(Icons.settings, size: 16.0),
                          label: const Text('Enable Notification Access'),
                        )
                      : null,
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentRecords.take(5).length,
                  separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.xs),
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
            ],
          ),
        ),
      ),
    );
  }
}
