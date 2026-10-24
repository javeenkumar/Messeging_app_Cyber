import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/monitored_apps.dart';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusXl)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 36.0,
                  height: 4.0,
                  margin: const EdgeInsets.only(bottom: 16.0),
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: AppSpacing.borderRadiusPill,
                  ),
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter Threat Telemetry',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHeading,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedCategory = null;
                        _selectedPackage = null;
                      });
                    },
                    child: const Text('Reset All'),
                  ),
                ],
              ),
              const SizedBox(height: 14.0),

              // Category filter
              const Text(
                'RISK STATUS',
                style: TextStyle(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  fontFamily: 'monospace',
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  ChoiceChip(
                    label: const Text('All Risk Levels'),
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
              const SizedBox(height: 18.0),

              // Package source app filter
              const Text(
                'MESSAGING APPLICATION',
                style: TextStyle(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  fontFamily: 'monospace',
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: [
                  ChoiceChip(
                    label: const Text('All Applications'),
                    selected: _selectedPackage == null,
                    onSelected: (val) {
                      if (val) setState(() => _selectedPackage = null);
                    },
                  ),
                  ...MonitoredApps.allApps.map((app) {
                    final isSelected = _selectedPackage == app.packageName;
                    return ChoiceChip(
                      avatar: Icon(app.icon, size: 15.0, color: app.brandColor),
                      label: Text(app.name),
                      selected: isSelected,
                      onSelected: (val) {
                        setState(() => _selectedPackage = val ? app.packageName : null);
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 24.0),

              // Apply button
              SizedBox(
                width: double.infinity,
                height: 44.0,
                child: ElevatedButton(
                  onPressed: () {
                    widget.onApply(_selectedCategory, _selectedPackage);
                    Navigator.pop(context);
                  },
                  child: const Text('Apply Filter'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
