import 'package:flutter/material.dart';
import '../../data/models/risk_level.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

class RiskStatusLabel extends StatelessWidget {
  final RiskCategory category;
  final bool isCompact;
  final String? customLabel;

  const RiskStatusLabel({
    super.key,
    required this.category,
    this.isCompact = false,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final displayText = customLabel ?? category.label;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8.0 : 10.0,
        vertical: isCompact ? 3.0 : 4.5,
      ),
      decoration: BoxDecoration(
        color: category.backgroundColor,
        borderRadius: AppSpacing.borderRadiusPill,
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
          const SizedBox(width: 5.0),
          Text(
            displayText,
            style: TextStyle(
              color: category.textColor,
              fontSize: isCompact ? 11.0 : 12.0,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
