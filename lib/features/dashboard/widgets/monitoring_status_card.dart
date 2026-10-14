import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';

class MonitoringStatusCard extends StatelessWidget {
  final bool isMonitoringActive;
  final VoidCallback onOpenSettings;
  final VoidCallback onRefresh;

  const MonitoringStatusCard({
    super.key,
    required this.isMonitoringActive,
    required this.onOpenSettings,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isMonitoringActive ? AppColors.safeGreen : AppColors.warningAmber;
    final statusBg = isMonitoringActive ? AppColors.safeGreenBg : AppColors.warningAmberBg;
    final statusBorder = isMonitoringActive ? AppColors.safeGreenBorder : AppColors.warningAmberBorder;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8.0,
                height: 8.0,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                isMonitoringActive ? 'Monitoring Active' : 'Notification Access Needed',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.1,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: AppSpacing.borderRadiusSm,
                  border: Border.all(color: statusBorder, width: 1.0),
                ),
                child: Text(
                  isMonitoringActive ? 'Listening' : 'Action Required',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isMonitoringActive
                ? 'SafeShare is securely listening for incoming messages from WhatsApp and enabled messaging apps to analyze scam patterns.'
                : 'Android notification listener permission is currently disabled. Enable access in Android settings so SafeShare can intercept and analyze scam messages.',
            style: const TextStyle(
              fontSize: 13.0,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          if (!isMonitoringActive) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_outlined, size: 16.0),
                  label: const Text('Enable in Settings'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 8.0),
                    textStyle: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                OutlinedButton(
                  onPressed: onRefresh,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 8.0),
                  ),
                  child: const Text('Check Status', style: TextStyle(fontSize: 13.0)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
