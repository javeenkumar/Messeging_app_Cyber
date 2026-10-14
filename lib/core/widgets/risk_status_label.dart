import 'package:flutter/material.dart';
import '../../data/models/risk_level.dart';
import '../constants/app_spacing.dart';

class RiskStatusLabel extends StatelessWidget {
  final RiskCategory category;
  final bool isCompact;

  const RiskStatusLabel({
    super.key,
    required this.category,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? AppSpacing.xs : AppSpacing.sm,
        vertical: isCompact ? 3.0 : AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: category.backgroundColor,
        borderRadius: AppSpacing.borderRadiusSm,
        border: Border.all(
          color: category.borderColor,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            category.icon,
            size: isCompact ? 13.0 : 15.0,
            color: category.textColor,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            category.label,
            style: TextStyle(
              color: category.textColor,
              fontSize: isCompact ? 11.5 : 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
