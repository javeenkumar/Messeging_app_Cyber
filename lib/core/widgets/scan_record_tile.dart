import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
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
    final messagePreview = record.isPreviewHidden
        ? 'Preview hidden by Android (content unavailable)'
        : (record.messageText?.trim().isNotEmpty == true
            ? record.messageText!.trim()
            : 'Empty message text');

    final bool hasLocalMedia = record.mediaPath != null &&
        record.mediaPath!.isNotEmpty &&
        File(record.mediaPath!).existsSync();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.borderRadiusMd,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main text & info column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: App name + Sender + Time
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                          decoration: const BoxDecoration(
                            color: AppColors.primarySubtle,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          child: Text(
                            record.sourceApp,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (hasSender) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              sender,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ] else ...[
                          const Spacer(),
                        ],
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          DateFormatter.formatRelative(record.receivedDateTime),
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    // Message Body (Primary content)
                    Text(
                      messagePreview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: record.isPreviewHidden ? AppColors.textTertiary : AppColors.textPrimary,
                        fontStyle: record.isPreviewHidden ? FontStyle.italic : FontStyle.normal,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Bottom row: Risk label + Matched indicator count or score
                    Row(
                      children: [
                        RiskStatusLabel(
                          category: record.resultCategory,
                          isCompact: true,
                        ),
                        const Spacer(),
                        if (record.matchedIndicators.isNotEmpty && !record.isPreviewHidden)
                          Text(
                            '${record.matchedIndicators.length} indicator(s)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        const SizedBox(width: AppSpacing.xxs),
                        const Icon(
                          Icons.chevron_right,
                          size: 16.0,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Thumbnail preview if available
              if (hasLocalMedia) ...[
                const SizedBox(width: AppSpacing.sm),
                ClipRRect(
                  borderRadius: AppSpacing.borderRadiusSm,
                  child: Image.file(
                    File(record.mediaPath!),
                    width: 52.0,
                    height: 52.0,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
