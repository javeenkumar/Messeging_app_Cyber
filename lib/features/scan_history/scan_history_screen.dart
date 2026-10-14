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
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ScanHistoryProvider>().loadRecords();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<ScanHistoryProvider>().loadMoreRecords();
    }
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
    final hasActiveFilter = history.hasActiveFilter || _searchController.text.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Received Items'),
        actions: [
          // Sort order popup
          PopupMenuButton<String>(
            tooltip: 'Sort order',
            icon: const Icon(Icons.sort, size: 22.0),
            initialValue: history.sortOrder,
            onSelected: (val) => history.setSortOrder(val),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'newest', child: Text('Newest first')),
              PopupMenuItem(value: 'oldest', child: Text('Oldest first')),
              PopupMenuItem(value: 'risk_desc', child: Text('Highest risk first')),
            ],
          ),
          if (history.records.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.textSecondary),
              tooltip: 'Clear All History',
              onPressed: () async {
                final confirmed = await ConfirmationDialog.show(
                  context: context,
                  title: 'Clear All History',
                  content:
                      'Permanently delete all scanned message records? This action cannot be undone.',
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
          // ── Search & Filter Bar ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
              AppSpacing.screenHorizontal,
              0,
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
                                setState(() {}); // update suffix icon visibility
                              },
                            )
                          : null,
                    ),
                    onChanged: (val) {
                      history.setSearchQuery(val);
                      setState(() {}); // refresh clear button
                    },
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
                          color: history.hasActiveFilter
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                    ),
                    if (history.hasActiveFilter)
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

          // ── Active Filter Chips ──────────────────────────────────────────
          if (history.selectedCategory != null || history.selectedPackage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.xxs,
                AppSpacing.screenHorizontal,
                0,
              ),
              child: Row(
                children: [
                  const Text(
                    'Filter: ',
                    style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                  ),
                  if (history.selectedCategory != null)
                    Chip(
                      label: Text(history.selectedCategory!.label,
                          style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () => history.setCategoryFilter(null),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (history.selectedCategory != null && history.selectedPackage != null)
                    const SizedBox(width: AppSpacing.xs),
                  if (history.selectedPackage != null)
                    Chip(
                      label: Text(history.selectedPackage!,
                          style: const TextStyle(fontSize: 11.5)),
                      onDeleted: () => history.setPackageFilter(null),
                      visualDensity: VisualDensity.compact,
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      history.resetFilters();
                    },
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: const Text('Reset', style: TextStyle(fontSize: 12.0)),
                  ),
                ],
              ),
            ),

          // ── Result count ────────────────────────────────────────────────
          if (!history.isLoading && history.records.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
                AppSpacing.screenHorizontal,
                0,
              ),
              child: Row(
                children: [
                  Text(
                    '${history.records.length}${history.hasMore ? '+' : ''} result(s)',
                    style: const TextStyle(
                      fontSize: 12.0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  if (history.sortOrder != 'newest')
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                      decoration: BoxDecoration(
                        color: AppColors.primarySubtle,
                        borderRadius: AppSpacing.borderRadiusSm,
                      ),
                      child: Text(
                        history.sortOrder == 'oldest' ? 'Oldest first' : 'Highest risk first',
                        style: const TextStyle(
                          fontSize: 11.0,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          const SizedBox(height: AppSpacing.xs),

          // ── List or Empty State ──────────────────────────────────────────
          Expanded(
            child: history.isLoading && history.records.isEmpty
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2.0))
                : history.records.isEmpty
                    ? EmptyStateView(
                        icon: Icons.history,
                        title: hasActiveFilter
                            ? 'No Matching Results'
                            : 'No Scanned Messages Yet',
                        message: hasActiveFilter
                            ? 'No scan records matched your search or active filters. Try adjusting the filters.'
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
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            0,
                            AppSpacing.screenHorizontal,
                            AppSpacing.lg,
                          ),
                          itemCount: history.records.length + (history.hasMore ? 1 : 0),
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.xs),
                          itemBuilder: (context, index) {
                            // Pagination footer
                            if (index == history.records.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                                child: Center(
                                  child: CircularProgressIndicator(strokeWidth: 2.0),
                                ),
                              );
                            }
                            final record = history.records[index];
                            return ScanRecordTile(
                              key: ValueKey(record.id),
                              record: record,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => MessageDetailsScreen(
                                      record: record,
                                      onDelete: (id) async {
                                        history.deleteRecord(id);
                                        if (context.mounted) {
                                          context
                                              .read<NotificationProvider>()
                                              .refreshRecentRecords();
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
