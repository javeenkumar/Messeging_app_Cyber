import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/risk_level.dart';
import '../../data/models/scan_record.dart';
import 'risk_status_label.dart';

class ScanRecordTile extends StatelessWidget {
  final ScanRecord record;
  final VoidCallback onTap;

  const ScanRecordTile({
    super.key,
    required this.record,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final sender = record.senderLabel?.trim();
    final hasSender = sender != null && sender.isNotEmpty;
    final isScanning =
        record.scanStatus == 'scanning' || record.scanStatus == 'pending';

    final messagePreview = record.isPreviewHidden
        ? 'Preview hidden by Android'
        : (record.messageText?.trim().isNotEmpty == true
            ? record.messageText!.trim()
            : 'Empty message text');

    final bool hasLocalMedia = record.mediaPath != null &&
        record.mediaPath!.isNotEmpty &&
        File(record.mediaPath!).existsSync();

    // Determine leading icon and icon container color
    IconData leadingIcon = Icons.chat_outlined;
    Color iconColor = AppColors.primary;
    Color iconBg = AppColors.surfaceContainerLow;

    final textLower = (record.messageText ?? '').toLowerCase();
    if (textLower.contains('.apk')) {
      leadingIcon = Icons.android_rounded;
      iconColor = AppColors.alertRed;
      iconBg = AppColors.alertRedBg;
    } else if (textLower.contains('.pdf')) {
      leadingIcon = Icons.picture_as_pdf_rounded;
      iconColor = const Color(0xFFDC2626);
      iconBg = const Color(0xFFFEF2F2);
    } else if (textLower.contains('.xlsx') || textLower.contains('.xls')) {
      leadingIcon = Icons.table_chart_rounded;
      iconColor = const Color(0xFF16A34A);
      iconBg = const Color(0xFFF0FDF4);
    } else if (hasLocalMedia || textLower.contains('.jpg') || textLower.contains('.png')) {
      leadingIcon = Icons.image_rounded;
      iconColor = const Color(0xFF4F46E5);
      iconBg = const Color(0xFFEEF2FF);
    } else if (textLower.contains('http://') || textLower.contains('https://')) {
      leadingIcon = Icons.link_rounded;
      iconColor = AppColors.secondary;
      iconBg = AppColors.surfaceContainer;
    }

    // Determine status badge label
    String? customStatus;
    if (isScanning) {
      customStatus = 'SCANNING';
    } else if (record.resultCategory == RiskCategory.malicious) {
      customStatus = 'THREAT BLOCKED';
    } else if (record.resultCategory == RiskCategory.suspicious) {
      customStatus = 'SUSPICIOUS';
    } else if (record.resultCategory == RiskCategory.caution) {
      customStatus = 'CAUTION';
    } else if (record.resultCategory == RiskCategory.noThreatDetected) {
      customStatus = 'SAFE';
    }

    // Metadata line
    final metaParts = <String>[];
    metaParts.add(record.sourceApp);
    if (hasLocalMedia) {
      metaParts.add('Attachment');
    }
    metaParts.add(DateFormatter.formatRelative(record.receivedDateTime));

    return Container(
      decoration: BoxDecoration(
        color: record.resultCategory == RiskCategory.malicious
            ? AppColors.alertRedBg.withOpacity(0.35)
            : AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(
          color: record.resultCategory == RiskCategory.malicious
              ? AppColors.alertRedBorder.withOpacity(0.6)
              : AppColors.borderSubtle,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppSpacing.borderRadiusMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.borderRadiusMd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Media or File Type Icon
                Container(
                  width: 42.0,
                  height: 42.0,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: AppSpacing.borderRadiusMd,
                  ),
                  child: Center(
                    child: Icon(leadingIcon, color: iconColor, size: 22.0),
                  ),
                ),
                const SizedBox(width: 12.0),

                // Main Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sender or App label
                      Text(
                        hasSender ? sender : record.sourceApp,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textHeading,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 2.0),

                      // Message snippet
                      Text(
                        messagePreview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          color: record.isPreviewHidden
                              ? AppColors.textMuted
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4.0),

                      // Meta items
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              metaParts.join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8.0),

                // Status Badge
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    RiskStatusLabel(
                      category: record.resultCategory,
                      isCompact: true,
                      customLabel: customStatus,
                    ),
                    const SizedBox(height: 6.0),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16.0,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
