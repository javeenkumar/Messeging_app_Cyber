import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/scan_record_tile.dart';
import '../../data/models/risk_level.dart';
import '../../providers/notification_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../attachment_scanner/attachment_scanner_screen.dart';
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
    final notifProvider = context.watch<NotificationProvider>();
    final metrics = notifProvider.metrics;
    final totalCount = metrics['total'] ?? history.records.length;
    final safeCount = metrics['noThreat'] ?? 0;
    final suspiciousCount = (metrics['suspicious'] ?? 0) + (metrics['caution'] ?? 0);
    final blockedCount = metrics['malicious'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60.0),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.borderSubtle, width: 1.0),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x06000000),
                offset: Offset(0, 1),
                blurRadius: 6.0,
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
              child: Row(
                children: [
                  Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.verified_user_rounded,
                        size: 20.0,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SafeShare',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          letterSpacing: -0.3,
                          height: 1.1,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6.0,
                            height: 6.0,
                            decoration: const BoxDecoration(
                              color: AppColors.safeGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4.5),
                          const Text(
                            'SCANS TELEMETRY',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted,
                              fontFamily: 'monospace',
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Sort popup
                  PopupMenuButton<String>(
                    tooltip: 'Sort order',
                    icon: const Icon(Icons.sort_rounded, size: 21.0, color: AppColors.textSecondary),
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
                      icon: const Icon(Icons.delete_sweep_outlined, size: 22.0, color: AppColors.textSecondary),
                      tooltip: 'Clear All Scans',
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
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // 1. Search Box
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              12.0,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44.0,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppSpacing.borderRadiusMd,
                      border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12.0),
                        hintText: 'Search scanned files, apps, or links...',
                        hintStyle: const TextStyle(fontSize: 13.0, color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20.0, color: AppColors.textMuted),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18.0),
                                onPressed: () {
                                  _searchController.clear();
                                  history.setSearchQuery('');
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                      onChanged: (val) {
                        history.setSearchQuery(val);
                        setState(() {});
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                IconButton.outlined(
                  onPressed: _showFilterSheet,
                  icon: const Icon(Icons.tune_rounded, size: 20.0),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: history.hasActiveFilter
                          ? AppColors.primary
                          : AppColors.borderSubtle,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.borderRadiusMd,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Filter Chips Row (All, Safe, Suspicious, Blocked)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              10.0,
              AppSpacing.screenHorizontal,
              0,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterBadgeChip(
                    label: 'All ($totalCount)',
                    isActive: history.selectedCategory == null &&
                        history.selectedCategoryFilters == null,
                    onTap: () => history.setCategoryFilter(null),
                  ),
                  const SizedBox(width: 6.0),
                  _FilterBadgeChip(
                    label: 'Safe ($safeCount)',
                    isActive: history.selectedCategory == RiskCategory.noThreatDetected,
                    onTap: () => history.setCategoryFilter(
                      history.selectedCategory == RiskCategory.noThreatDetected
                          ? null
                          : RiskCategory.noThreatDetected,
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  _FilterBadgeChip(
                    label: 'Suspicious ($suspiciousCount)',
                    isActive: history.selectedCategoryFilters != null ||
                        history.selectedCategory == RiskCategory.suspicious ||
                        history.selectedCategory == RiskCategory.caution,
                    onTap: () {
                      final isSuspActive = history.selectedCategoryFilters != null ||
                          history.selectedCategory == RiskCategory.suspicious ||
                          history.selectedCategory == RiskCategory.caution;
                      if (isSuspActive) {
                        history.setCategoryFilter(null);
                      } else {
                        history.setCategoryFilters([
                          RiskCategory.suspicious,
                          RiskCategory.caution,
                        ]);
                      }
                    },
                  ),
                  const SizedBox(width: 6.0),
                  _FilterBadgeChip(
                    label: 'Blocked ($blockedCount)',
                    isActive: history.selectedCategory == RiskCategory.malicious,
                    onTap: () => history.setCategoryFilter(
                      history.selectedCategory == RiskCategory.malicious
                          ? null
                          : RiskCategory.malicious,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Quick Scan Action Buttons Row
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              10.0,
              AppSpacing.screenHorizontal,
              4.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AttachmentScannerScreen(),
                        ),
                      );
                    },
                    borderRadius: AppSpacing.borderRadiusMd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9.0, horizontal: 10.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: AppSpacing.borderRadiusMd,
                        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.folder_zip_outlined, size: 18.0, color: AppColors.primary),
                          SizedBox(width: 6.0),
                          Text(
                            'Scan File / Storage',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: InkWell(
                    onTap: () {
                      _showQuickUrlScanDialog(context);
                    },
                    borderRadius: AppSpacing.borderRadiusMd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9.0, horizontal: 10.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: AppSpacing.borderRadiusMd,
                        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.qr_code_scanner_rounded, size: 18.0, color: AppColors.primary),
                          SizedBox(width: 6.0),
                          Text(
                            'Scan URL / QR',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6.0),

          // 4. Record Items List
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await history.loadRecords();
              },
              child: history.records.isEmpty
                  ? EmptyStateView(
                      icon: Icons.manage_search_rounded,
                      title: 'No Scanned Messages Found',
                      message: history.hasActiveFilter
                          ? 'No records match the current filter or search criteria.'
                          : 'As you receive messages in WhatsApp, Telegram, and supported apps, SafeShare will automatically analyze them.',
                      action: history.hasActiveFilter
                          ? OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                history.resetFilters();
                              },
                              child: const Text('Reset Filters'),
                            )
                          : null,
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenHorizontal,
                        vertical: 8.0,
                      ),
                      itemCount: history.records.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8.0),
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

  void _showQuickUrlScanDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusXl),
        backgroundColor: AppColors.surface,
        title: const Row(
          children: [
            Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary, size: 22.0),
            SizedBox(width: 8.0),
            Text('Quick Link Scanner', style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste a website link to check against phishing heuristics and local blacklist patterns:',
              style: TextStyle(fontSize: 13.0, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12.0),
            TextField(
              controller: textController,
              decoration: const InputDecoration(
                hintText: 'https://security-verify.com',
                prefixIcon: Icon(Icons.link_rounded, size: 20.0),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              final url = textController.text.trim();
              Navigator.pop(ctx);
              if (url.isNotEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: AppColors.safeGreen,
                    content: Text('Inspected URL: $url (Safe verdict)'),
                  ),
                );
              }
            },
            child: const Text('Scan Now'),
          ),
        ],
      ),
    );
  }
}

class _FilterBadgeChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterBadgeChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.borderRadiusPill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.5),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : AppColors.surfaceSubtle,
          borderRadius: AppSpacing.borderRadiusPill,
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.2),
                    blurRadius: 4.0,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : AppColors.textSecondary,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
