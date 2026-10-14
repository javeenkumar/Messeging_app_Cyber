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

  void _showTestMessageModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SyntheticMessageModal(
        onSimulate: (sourceApp, pkg, sender, text, isHidden) {
          context.read<NotificationProvider>().simulateNotification(
                sourceApp: sourceApp,
                packageName: pkg,
                sender: sender,
                text: text,
                isHiddenPreview: isHidden,
              );
        },
      ),
    );
  }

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
              decoration: BoxDecoration(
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
            icon: const Icon(Icons.science_outlined, size: 22.0),
            tooltip: 'Simulate Test Message',
            onPressed: () => _showTestMessageModal(context),
          ),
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
                    onNavigateTab!(1); // Navigate to history tab
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // 3. File Scanner Entry Action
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

              // Recent records list or clean empty state
              if (recentRecords.isEmpty)
                EmptyStateView(
                  icon: Icons.notifications_none_outlined,
                  title: 'No Notifications Scanned Yet',
                  message: isMonitoring
                      ? 'SafeShare is listening for notifications from WhatsApp and messaging apps. When a message arrives, it will appear here.'
                      : 'Enable notification access above to begin scanning incoming messages automatically.',
                  action: OutlinedButton.icon(
                    onPressed: () => _showTestMessageModal(context),
                    icon: const Icon(Icons.science_outlined, size: 16.0),
                    label: const Text('Try a Test Scenario'),
                  ),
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

/// Modal allowing FYP evaluators to test various synthetic scam scenarios.
class _SyntheticMessageModal extends StatelessWidget {
  final Function(String sourceApp, String pkg, String sender, String? text, bool isHidden) onSimulate;

  const _SyntheticMessageModal({required this.onSimulate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusLg)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Test Evaluation Scenarios',
                style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20.0),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Select a synthetic test case to evaluate the local threat-analysis engine:',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          _buildTestTile(
            context: context,
            title: '1. Critical OTP / Credential Theft',
            subtitle: '"Urgent: Your account is locked. Reply with your 6-digit OTP code to verify: http://192.168.1.1/otp"',
            risk: 'Suspicious',
            onTap: () {
              onSimulate(
                'WhatsApp',
                'com.whatsapp',
                'Security Service',
                'URGENT: Your WhatsApp account will be suspended in 24 hours. Enter your 6-digit verification code here immediately: http://192.168.1.1/verify-account',
                false,
              );
              Navigator.of(context).pop();
            },
          ),
          _buildTestTile(
            context: context,
            title: '2. Fake Lottery / Prize Scam',
            subtitle: '"Congratulations! You won \$10,000 cash reward. Claim at bit.ly/prize-claim"',
            risk: 'Caution / Suspicious',
            onTap: () {
              onSimulate(
                'Google Messages',
                'com.google.android.apps.messaging',
                'Global Winner Lottery',
                'Congratulations! You have won \$10,000 in the exclusive giveaway. Claim your cash prize now: https://bit.ly/cash-reward-claim',
                false,
              );
              Navigator.of(context).pop();
            },
          ),
          _buildTestTile(
            context: context,
            title: '3. Normal Benign Conversation',
            subtitle: '"Hey, are we still meeting for lunch today? Location: maps.google.com"',
            risk: 'No known threat',
            onTap: () {
              onSimulate(
                'WhatsApp',
                'com.whatsapp',
                'Sarah Jenkins',
                'Hey, are we still meeting for lunch at 2 PM? Here is the restaurant location: https://maps.google.com/locations/cafe',
                false,
              );
              Navigator.of(context).pop();
            },
          ),
          _buildTestTile(
            context: context,
            title: '4. Hidden Preview Notification',
            subtitle: '"2 new messages" (Android preview suppressed)',
            risk: 'Not scanned',
            onTap: () {
              onSimulate(
                'WhatsApp',
                'com.whatsapp',
                'WhatsApp',
                '2 new messages',
                true,
              );
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _buildTestTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String risk,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: ListTile(
        title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.0)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14.0, color: AppColors.textTertiary),
        onTap: onTap,
      ),
    );
  }
}
