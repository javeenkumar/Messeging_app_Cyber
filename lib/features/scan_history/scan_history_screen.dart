import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/scan_record_tile.dart';
import '../../providers/notification_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../message_details/message_details_screen.dart';
import 'widgets/scan_filter_sheet.dart';

class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScanHistoryProvider>().loadRecords();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showFilterSheet() {
    final history = context.read<ScanHistoryProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ScanFilterSheet(
        currentCategory: history.selectedCategory,
        currentPackage: history.selectedPackage,
        onApply: (cat, pkg) {
          history.setCategoryFilter(cat);
          history.setPackageFilter(pkg);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<ScanHistoryProvider>();
    final hasActiveFilter = history.selectedCategory != null || history.selectedPackage != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Scan History'),
        actions: [
          if (history.records.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.textSecondary),
              tooltip: 'Clear All History',
              onPressed: () async {
                final confirmed = await ConfirmationDialog.show(
                  context: context,
                  title: 'Clear All History',
                  content:
                      'Are you sure you want to permanently delete all scanned message records? This action cannot be undone.',
                  confirmLabel: 'Clear All',
                  isDestructive: true,
                );
                if (confirmed && context.mounted) {
                  await history.clearAllHistory();
                  if (context.mounted) {
                    context.read<NotificationProvider>().refreshRecentRecords();
                  }
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search sender, message, or app...',
                      prefixIcon: const Icon(Icons.search, size: 20.0, color: AppColors.textSecondary),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18.0),
                              onPressed: () {
                                _searchController.clear();
                                history.setSearchQuery('');
                              },
                            )
                          : null,
                    ),
                    onChanged: (val) => history.setSearchQuery(val),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Stack(
                  children: [
                    IconButton.outlined(
                      onPressed: _showFilterSheet,
                      icon: const Icon(Icons.tune, size: 20.0),
                      style: IconButton.styleFrom(
                        side: BorderSide(
                          color: hasActiveFilter ? AppColors.primary : AppColors.border,
                        ),
                      ),
                    ),
                    if (hasActiveFilter)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Active filter indicator chip
          if (hasActiveFilter)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.xxs,
              ),
              child: Row(
                children: [
                  const Text(
                    'Active filter: ',
                    style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                  ),
                  if (history.selectedCategory != null)
                    Chip(
                      label: Text(history.selectedCategory!.label, style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () => history.setCategoryFilter(null),
                      visualDensity: VisualDensity.compact,
                    ),
                  const SizedBox(width: AppSpacing.xs),
                  if (history.selectedPackage != null)
                    Chip(
                      label: Text(history.selectedPackage!, style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () => history.setPackageFilter(null),
                      visualDensity: VisualDensity.compact,
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => history.resetFilters(),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: const Text('Reset', style: TextStyle(fontSize: 12.0)),
                  ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.xs),

          // List or Empty State
          Expanded(
            child: history.isLoading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.0))
                : history.records.isEmpty
                    ? EmptyStateView(
                        icon: Icons.history,
                        title: hasActiveFilter || _searchController.text.isNotEmpty
                            ? 'No Matching Results'
                            : 'No Scanned Messages Yet',
                        message: hasActiveFilter || _searchController.text.isNotEmpty
                            ? 'No scan records matched your search terms or active filters.'
                            : 'When notifications arrive from WhatsApp or supported messaging apps, their threat analysis will appear here.',
                        action: hasActiveFilter
                            ? OutlinedButton(
                                onPressed: () {
                                  _searchController.clear();
                                  history.resetFilters();
                                },
                                child: const Text('Clear Filters'),
                              )
                            : null,
                      )
                    : RefreshIndicator(
                        onRefresh: () => history.loadRecords(),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.screenHorizontal,
                            vertical: AppSpacing.xs,
                          ),
                          itemCount: history.records.length,
                          separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            final record = history.records[index];
                            return ScanRecordTile(
                              record: record,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => MessageDetailsScreen(
                                      record: record,
                                      onDelete: (id) async {
                                        await history.deleteRecord(id);
                                        if (context.mounted) {
                                          context.read<NotificationProvider>().refreshRecentRecords();
                                        }
                                      },
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
