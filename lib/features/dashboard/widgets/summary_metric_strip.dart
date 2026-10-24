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
        borderRadius: AppSpacing.borderRadiusXl,
        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 4.0,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppSpacing.borderRadiusXl,
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: _DefenseMetricTile(
                  label: 'Suspicious',
                  count: suspiciousCount,
                  color: AppColors.alertRedDeep,
                  dotColor: AppColors.alertRed,
                  onTap: () => onCategoryTap?.call(RiskCategory.suspicious),
                ),
              ),
              const VerticalDivider(width: 1.0, color: AppColors.borderSubtle),
              Expanded(
                child: _DefenseMetricTile(
                  label: 'Caution',
                  count: cautionCount,
                  color: AppColors.warningAmberDeep,
                  dotColor: AppColors.warningAmber,
                  onTap: () => onCategoryTap?.call(RiskCategory.caution),
                ),
              ),
              const VerticalDivider(width: 1.0, color: AppColors.borderSubtle),
              Expanded(
                child: _DefenseMetricTile(
                  label: 'No Threat',
                  count: noThreatCount,
                  color: AppColors.safeGreenDeep,
                  dotColor: AppColors.safeGreen,
                  onTap: () => onCategoryTap?.call(RiskCategory.noThreatDetected),
                ),
              ),
              const VerticalDivider(width: 1.0, color: AppColors.borderSubtle),
              Expanded(
                child: _DefenseMetricTile(
                  label: 'Unscanned',
                  count: notScannedCount,
                  color: AppColors.textMuted,
                  dotColor: AppColors.neutralGray,
                  onTap: () => onCategoryTap?.call(RiskCategory.notScanned),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DefenseMetricTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color dotColor;
  final VoidCallback onTap;

  const _DefenseMetricTile({
    required this.label,
    required this.count,
    required this.color,
    required this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 6.0,
                    height: 6.0,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5.0),
                  Text(
                    count.toString(),
                    style: TextStyle(
                      fontSize: 19.0,
                      fontWeight: FontWeight.w700,
                      color: color,
                      letterSpacing: -0.4,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3.0),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
