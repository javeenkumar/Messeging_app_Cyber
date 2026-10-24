import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/risk_status_label.dart';
import '../../data/models/attachment_record.dart';
import '../../data/models/risk_level.dart';
import '../../providers/attachment_provider.dart';
import '../../services/notification_bridge.dart';

class AttachmentScannerScreen extends StatefulWidget {
  final String? initialFilePath;

  const AttachmentScannerScreen({super.key, this.initialFilePath});

  @override
  State<AttachmentScannerScreen> createState() => _AttachmentScannerScreenState();
}

class _AttachmentScannerScreenState extends State<AttachmentScannerScreen> {
  final NotificationBridge _bridge = NotificationBridge();
  final Set<String> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AttachmentProvider>().loadAttachmentHistory();
      _checkIncomingSharedFile();
    });
  }

  Future<void> _checkIncomingSharedFile() async {
    final sharedPath = widget.initialFilePath ?? await _bridge.getSharedFile();
    if (sharedPath != null && mounted) {
      await _bridge.clearSharedFile();
      final file = File(sharedPath);
      if (await file.exists() && mounted) {
        context.read<AttachmentProvider>().scanFile(file);
      }
    }
  }

  Future<void> _pickAndScanFile() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);

      if (files.isNotEmpty && files.first.path != null && mounted) {
        final file = File(files.first.path!);
        final result = await context.read<AttachmentProvider>().scanFile(file);
        if (!mounted || result == null) return;

        final alert = result.resultCategory.preDownloadAlert;
        if (result.resultCategory.shouldBlockOpen) {
          await showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusXl),
              backgroundColor: AppColors.surface,
              title: const Row(
                children: [
                  Icon(Icons.dangerous_rounded, color: AppColors.alertRed, size: 24.0),
                  SizedBox(width: 8.0),
                  Text('Threat Isolated', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              content: Text('$alert\n\nThis file has been quarantined in the SafeShare sandbox.'),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else if (result.resultCategory.shouldWarnBeforeOpen) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.warningAmber,
              content: Text(alert),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.safeGreen,
              content: Text(alert),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File selection error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final attachmentProvider = context.watch<AttachmentProvider>();
    final currentResult = attachmentProvider.currentScanResult;
    final isScanning = attachmentProvider.isScanning;
    final records = attachmentProvider.attachmentRecords;

    final threatsCount = records.where((r) => r.resultCategory == RiskCategory.malicious).length;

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
                        Icons.shield_rounded,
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
                        'SafeShare Vault',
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
                            'QUARANTINE ACTIVE',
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
                  if (records.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.delete_sweep_outlined, size: 22.0, color: AppColors.textSecondary),
                      tooltip: 'Clear Vault History',
                      onPressed: () async {
                        final confirmed = await ConfirmationDialog.show(
                          context: context,
                          title: 'Clear Vault History',
                          content: 'Permanently remove all previous file inspection records from local storage?',
                          confirmLabel: 'Clear All',
                          isDestructive: true,
                        );
                        if (confirmed && mounted) {
                          await attachmentProvider.clearAllAttachments();
                        }
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Reassurance Pill / Status Pulse
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusPill,
                border: Border.all(color: AppColors.borderSubtle, width: 1.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6.5,
                        height: 6.5,
                        decoration: const BoxDecoration(
                          color: AppColors.alertRed,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      const Text(
                        'SANDBOX ACTIVE: 0 EXECUTIONS PERMITTED',
                        style: TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          fontFamily: 'monospace',
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'VAULT #409',
                    style: TextStyle(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12.0),

            // 2. Quarantine Overview Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: threatsCount > 0
                    ? AppColors.alertRedBg
                    : AppColors.surfaceContainerLow,
                borderRadius: AppSpacing.borderRadiusXl,
                border: Border.all(
                  color: threatsCount > 0
                      ? AppColors.alertRedBorder
                      : AppColors.borderSubtle,
                  width: 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44.0,
                        height: 44.0,
                        decoration: BoxDecoration(
                          color: threatsCount > 0
                              ? AppColors.alertRed.withOpacity(0.12)
                              : AppColors.primary.withOpacity(0.1),
                          borderRadius: AppSpacing.borderRadiusMd,
                        ),
                        child: Center(
                          child: Icon(
                            threatsCount > 0
                                ? Icons.shield_rounded
                                : Icons.verified_user_rounded,
                            size: 24.0,
                            color: threatsCount > 0
                                ? AppColors.alertRed
                                : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  threatsCount > 0
                                      ? '$threatsCount Isolated Threats'
                                      : 'Sealed Sandbox Vault',
                                  style: TextStyle(
                                    fontSize: 17.0,
                                    fontWeight: FontWeight.w700,
                                    color: threatsCount > 0
                                        ? AppColors.alertRedDeep
                                        : AppColors.textHeading,
                                  ),
                                ),
                                const SizedBox(width: 6.0),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
                                  decoration: BoxDecoration(
                                    color: threatsCount > 0
                                        ? AppColors.alertRed
                                        : AppColors.safeGreen,
                                    borderRadius: AppSpacing.borderRadiusPill,
                                  ),
                                  child: Text(
                                    threatsCount > 0 ? 'HIGH RISK' : 'SECURE',
                                    style: const TextStyle(
                                      fontSize: 9.0,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3.0),
                            Text(
                              threatsCount > 0
                                  ? 'These dangerous files have been neutralized and locked to protect your device. They cannot run or access storage.'
                                  : 'Safely inspect documents, APK packages, images, and archives in complete isolation before opening them.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isScanning ? null : _pickAndScanFile,
                          icon: isScanning
                              ? const SizedBox(
                                  width: 16.0,
                                  height: 16.0,
                                  child: CircularProgressIndicator(strokeWidth: 2.0, color: Colors.white),
                                )
                              : const Icon(Icons.file_open_rounded, size: 18.0),
                          label: Text(isScanning ? 'Inspecting...' : 'Select File to Scan'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: threatsCount > 0 ? AppColors.alertRed : AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusMd),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16.0),

            // 3. Live Scanner Progress Card (when scanning)
            if (isScanning) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusXl,
                  border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x06000000), blurRadius: 6.0, offset: Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Row(
                          children: [
                            SizedBox(
                              width: 16.0,
                              height: 16.0,
                              child: CircularProgressIndicator(strokeWidth: 2.0, color: AppColors.primary),
                            ),
                            SizedBox(width: 8.0),
                            Text(
                              'Inspecting payload sandbox...',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textHeading),
                            ),
                          ],
                        ),
                        Text(
                          'HEURISTIC',
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.primary, fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10.0),
                    const ClipRRect(
                      borderRadius: BorderRadius.all(Radius.circular(999)),
                      child: LinearProgressIndicator(
                        minHeight: 6.0,
                        backgroundColor: AppColors.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Heuristic sandbox: SHA-256 validation', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                        Text('ACTIVE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.safeGreen, fontFamily: 'monospace')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16.0),
            ],

            // 4. Current Scan Result Card (if just scanned)
            if (currentResult != null && !isScanning) ...[
              _buildVaultCard(currentResult, isHighlight: true),
              const SizedBox(height: 16.0),
            ],

            // 5. Quarantined Targets Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text(
                      'Quarantined Targets',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textHeading,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: AppSpacing.borderRadiusPill,
                      ),
                      child: Text(
                        records.length.toString(),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textHeading,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
                const Text(
                  'STRICT ISOLATION',
                  style: TextStyle(
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    fontFamily: 'monospace',
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10.0),

            // 6. Quarantined Files List
            if (records.isEmpty && currentResult == null)
              const EmptyStateView(
                icon: Icons.shield_outlined,
                title: 'No Quarantined Targets',
                message: 'Files downloaded from messaging apps or shared for local sandbox inspection will appear safely isolated here.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: records.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10.0),
                itemBuilder: (context, index) {
                  final record = records[index];
                  return _buildVaultCard(record);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVaultCard(AttachmentRecord record, {bool isHighlight = false}) {
    final isMalicious = record.resultCategory == RiskCategory.malicious;
    final isSuspicious = record.resultCategory == RiskCategory.suspicious || record.resultCategory == RiskCategory.caution;
    final isSafe = record.resultCategory == RiskCategory.noThreatDetected;

    final Color statusColor = isMalicious
        ? AppColors.alertRed
        : (isSuspicious ? AppColors.warningAmber : AppColors.safeGreen);

    final Color statusBg = isMalicious
        ? AppColors.alertRedBg
        : (isSuspicious ? AppColors.warningAmberBg : AppColors.safeGreenBg);

    final Color statusDeep = isMalicious
        ? AppColors.alertRedDeep
        : (isSuspicious ? AppColors.warningAmberDeep : AppColors.safeGreenDeep);

    final isExpanded = _expandedIds.contains(record.id);

    // Icon by file extension
    IconData fileIcon = Icons.insert_drive_file_rounded;
    final lowerName = record.fileName.toLowerCase();
    if (lowerName.endsWith('.apk')) {
      fileIcon = Icons.android_rounded;
    } else if (lowerName.endsWith('.pdf')) {
      fileIcon = Icons.picture_as_pdf_rounded;
    } else if (lowerName.endsWith('.xlsx') || lowerName.endsWith('.xls')) {
      fileIcon = Icons.table_chart_rounded;
    } else if (lowerName.endsWith('.exe') || lowerName.endsWith('.bat')) {
      fileIcon = Icons.terminal_rounded;
    } else if (lowerName.endsWith('.jpg') || lowerName.endsWith('.png')) {
      fileIcon = Icons.image_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border(
          left: BorderSide(color: statusColor, width: 4.5),
          top: BorderSide(
            color: isHighlight ? statusColor : AppColors.borderSubtle,
            width: isHighlight ? 1.5 : 1.0,
          ),
          right: BorderSide(
            color: isHighlight ? statusColor : AppColors.borderSubtle,
            width: isHighlight ? 1.5 : 1.0,
          ),
          bottom: BorderSide(
            color: isHighlight ? statusColor : AppColors.borderSubtle,
            width: isHighlight ? 1.5 : 1.0,
          ),
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x05000000), blurRadius: 4.0, offset: Offset(0, 1)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Icon + File Name + Status Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                          Container(
                            width: 38.0,
                            height: 38.0,
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: AppSpacing.borderRadiusMd,
                            ),
                            child: Center(
                              child: Icon(fileIcon, size: 20.0, color: statusColor),
                            ),
                          ),
                          const SizedBox(width: 10.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  record.fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textHeading,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(height: 2.0),
                                Text(
                                  '${record.formattedFileSize} • ${record.mimeType}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          RiskStatusLabel(category: record.resultCategory, isCompact: true),
                        ],
                      ),
                      const SizedBox(height: 10.0),

                      // Detected Signature / Verdict Tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: AppSpacing.borderRadiusSm,
                          border: Border.all(color: statusColor.withOpacity(0.2), width: 1.0),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isMalicious ? Icons.dangerous_rounded : (isSuspicious ? Icons.warning_rounded : Icons.check_circle_rounded),
                              size: 16.0,
                              color: statusColor,
                            ),
                            const SizedBox(width: 6.0),
                            Expanded(
                              child: Text(
                                record.findings.isNotEmpty
                                    ? record.findings.first
                                    : (isSafe ? 'Verified authentic file container structure' : 'Threat pattern match in header'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: statusDeep,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            Text(
                              isMalicious ? 'CRITICAL' : (isSuspicious ? 'REVIEW' : 'CLEAN'),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: statusDeep,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10.0),

                      // Action Buttons Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              setState(() {
                                if (isExpanded) {
                                  _expandedIds.remove(record.id);
                                } else {
                                  _expandedIds.add(record.id);
                                }
                              });
                            },
                            icon: Icon(
                              isExpanded ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              size: 15.0,
                            ),
                            label: Text(isExpanded ? 'Hide Telemetry' : 'Telemetry'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18.0, color: AppColors.alertRed),
                            tooltip: 'Delete Permanently',
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              final confirmed = await ConfirmationDialog.show(
                                context: context,
                                title: 'Delete Quarantined Target',
                                content: 'Permanently remove "${record.fileName}" from quarantine?',
                                confirmLabel: 'Delete',
                                isDestructive: true,
                              );
                              if (confirmed && mounted) {
                                context.read<AttachmentProvider>().deleteAttachment(record.id);
                              }
                            },
                          ),
                        ],
                      ),

                      // Expandable Telemetry Drawer
                      if (isExpanded) ...[
                        const SizedBox(height: 8.0),
                        Container(
                          padding: const EdgeInsets.all(10.0),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: AppSpacing.borderRadiusSm,
                            border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('SHA-256', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textMuted, fontFamily: 'monospace')),
                                  Text(
                                    record.sha256 != null && record.sha256!.length > 16
                                        ? '${record.sha256!.substring(0, 8)}...${record.sha256!.substring(record.sha256!.length - 8)}'
                                        : (record.sha256 ?? 'Unavailable'),
                                    style: const TextStyle(fontSize: 11.0, color: AppColors.textHeading, fontFamily: 'monospace'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4.0),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('RISK SCORE', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textMuted, fontFamily: 'monospace')),
                                  Text(
                                    '${record.riskScore} / 100',
                                    style: TextStyle(fontSize: 11.0, fontWeight: FontWeight.w700, color: statusColor, fontFamily: 'monospace'),
                                  ),
                                ],
                              ),
                              if (record.findings.length > 1) ...[
                                const SizedBox(height: 6.0),
                                const Text('ALL FINDINGS:', style: TextStyle(fontSize: 10.0, fontWeight: FontWeight.w700, color: AppColors.textMuted, fontFamily: 'monospace')),
                                const SizedBox(height: 3.0),
                                ...record.findings.map(
                                  (f) => Padding(
                                    padding: const EdgeInsets.only(bottom: 2.0),
                                    child: Text('• $f', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
          ],
        ),
      ),
    );
  }
}
