import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../data/models/risk_level.dart';

class ScanFilterSheet extends StatefulWidget {
  final RiskCategory? currentCategory;
  final String? currentPackage;
  final Function(RiskCategory? category, String? package) onApply;

  const ScanFilterSheet({
    super.key,
    required this.currentCategory,
    required this.currentPackage,
    required this.onApply,
  });

  @override
  State<ScanFilterSheet> createState() => _ScanFilterSheetState();
}

class _ScanFilterSheetState extends State<ScanFilterSheet> {
  RiskCategory? _selectedCategory;
  String? _selectedPackage;

  final Map<String, String> _packages = {
    'com.whatsapp': 'WhatsApp',
    'com.whatsapp.w4b': 'WhatsApp Business',
    'com.google.android.apps.messaging': 'Google Messages',
    'org.telegram.messenger': 'Telegram',
  };

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.currentCategory;
    _selectedPackage = widget.currentPackage;
  }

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
                'Filter History',
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedCategory = null;
                    _selectedPackage = null;
                  });
                },
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Category filter
          const Text(
            'Risk Category',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('All Categories'),
                selected: _selectedCategory == null,
                onSelected: (val) {
                  if (val) setState(() => _selectedCategory = null);
                },
              ),
              ...RiskCategory.values.map((cat) {
                return ChoiceChip(
                  label: Text(cat.label),
                  selected: _selectedCategory == cat,
                  onSelected: (val) {
                    setState(() => _selectedCategory = val ? cat : null);
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Application filter
          const Text(
            'Messaging Application',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: const Text('All Apps'),
                selected: _selectedPackage == null,
                onSelected: (val) {
                  if (val) setState(() => _selectedPackage = null);
                },
              ),
              ..._packages.entries.map((entry) {
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: _selectedPackage == entry.key,
                  onSelected: (val) {
                    setState(() => _selectedPackage = val ? entry.key : null);
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Apply button
          SizedBox(
            width: double.infinity,
            height: 48.0,
            child: ElevatedButton(
              onPressed: () {
                widget.onApply(_selectedCategory, _selectedPackage);
                Navigator.of(context).pop();
              },
              child: const Text('Apply Filters'),
            ),
          ),
        ],
      ),
    );
  }
}
