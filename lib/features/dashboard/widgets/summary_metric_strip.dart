import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/models/risk_level.dart';

class SummaryMetricStrip extends StatelessWidget {
  final Map<String, int> metrics;
  final ValueChanged<RiskCategory?>? onCategoryTap;

  const SummaryMetricStrip({
    super.key,
    required this.metrics,
    this.onCategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final suspiciousCount = metrics['suspicious'] ?? 0;
    final cautionCount = metrics['caution'] ?? 0;
    final noThreatCount = metrics['noThreat'] ?? 0;
    final notScannedCount = metrics['notScanned'] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _MetricItem(
                label: 'Suspicious',
                count: suspiciousCount,
                color: AppColors.alertRed,
                onTap: () => onCategoryTap?.call(RiskCategory.suspicious),
              ),
            ),
            const VerticalDivider(width: 1.0, color: AppColors.border),
            Expanded(
              child: _MetricItem(
                label: 'Caution',
                count: cautionCount,
                color: AppColors.warningAmber,
                onTap: () => onCategoryTap?.call(RiskCategory.caution),
              ),
            ),
            const VerticalDivider(width: 1.0, color: AppColors.border),
            Expanded(
              child: _MetricItem(
                label: 'No Threat',
                count: noThreatCount,
                color: AppColors.safeGreen,
                onTap: () => onCategoryTap?.call(RiskCategory.noThreatDetected),
              ),
            ),
            const VerticalDivider(width: 1.0, color: AppColors.border),
            Expanded(
              child: _MetricItem(
                label: 'Unscanned',
                count: notScannedCount,
                color: AppColors.neutralGray,
                onTap: () => onCategoryTap?.call(RiskCategory.notScanned),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _MetricItem({
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadiusMd,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
