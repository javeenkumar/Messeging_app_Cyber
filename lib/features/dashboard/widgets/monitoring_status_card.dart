import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';

class MonitoringStatusCard extends StatelessWidget {
  final bool isMonitoringActive;
  final VoidCallback onOpenSettings;
  final VoidCallback onScanNewFile;
  final VoidCallback onRefresh;

  const MonitoringStatusCard({
    super.key,
    required this.isMonitoringActive,
    required this.onOpenSettings,
    required this.onScanNewFile,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: AppSpacing.borderRadiusXl,
        border: Border.all(
          color: isMonitoringActive
              ? AppColors.primary.withOpacity(0.12)
              : AppColors.warningAmberBorder,
          width: 1.0,
        ),
      ),
      child: Stack(
        children: [
          // Subtle Watermark Shield in top-right
          Positioned(
            right: 12.0,
            top: 12.0,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.08,
                child: Icon(
                  Icons.shield_rounded,
                  size: 96.0,
                  color: isMonitoringActive
                      ? AppColors.primary
                      : AppColors.warningAmber,
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Status Row: Pill + Auto-Guard label
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: isMonitoringActive
                            ? AppColors.safeGreenBg
                            : AppColors.warningAmberBg,
                        borderRadius: AppSpacing.borderRadiusPill,
                        border: Border.all(
                          color: isMonitoringActive
                              ? AppColors.safeGreenBorder
                              : AppColors.warningAmberBorder,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: isMonitoringActive
                                  ? AppColors.safeGreen
                                  : AppColors.warningAmber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          Text(
                            isMonitoringActive
                                ? 'PROTECTION ACTIVE'
                                : 'ACTION REQUIRED',
                            style: TextStyle(
                              color: isMonitoringActive
                                  ? AppColors.safeGreenDeep
                                  : AppColors.warningAmberDeep,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      isMonitoringActive ? 'Auto-guard ON' : 'Listener Paused',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12.0),

                // Title
                Text(
                  isMonitoringActive ? 'Your Device is Safe' : 'Security Protection Paused',
                  style: const TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textHeading,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4.0),

                // Body description
                Text(
                  isMonitoringActive
                      ? 'Real-time background scanning active for incoming downloads, shared links, and chat attachments across all messaging apps.'
                      : 'Notification listener permission is disabled. Grant access in Android Settings so SafeShare can intercept scam links and malicious files.',
                  style: const TextStyle(
                    fontSize: 13.0,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14.0),

                // Primary Hero Action Trigger
                if (isMonitoringActive)
                  SizedBox(
                    width: double.infinity,
                    height: 42.0,
                    child: ElevatedButton.icon(
                      onPressed: onScanNewFile,
                      icon: const Icon(Icons.file_open_rounded, size: 18.0),
                      label: const Text('Scan New File'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.borderRadiusMd,
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42.0,
                          child: ElevatedButton.icon(
                            onPressed: onOpenSettings,
                            icon: const Icon(Icons.admin_panel_settings_rounded, size: 18.0),
                            label: const Text('Enable in Settings'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadiusMd,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      IconButton.outlined(
                        onPressed: onRefresh,
                        tooltip: 'Check Status',
                        icon: const Icon(Icons.refresh_rounded, size: 20.0),
                        style: IconButton.styleFrom(
                          side: const BorderSide(color: AppColors.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.borderRadiusMd,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
