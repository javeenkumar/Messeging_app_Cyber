import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/risk_status_label.dart';
import '../../data/models/risk_level.dart';
import '../../data/models/scan_record.dart';
import '../attachment_scanner/attachment_scanner_screen.dart';

class MessageDetailsScreen extends StatefulWidget {
  final ScanRecord record;
  final Future<void> Function(String id)? onDelete;

  const MessageDetailsScreen({
    super.key,
    required this.record,
    this.onDelete,
  });

  @override
  State<MessageDetailsScreen> createState() => _MessageDetailsScreenState();
}

class _MessageDetailsScreenState extends State<MessageDetailsScreen> {
  bool _isSavingMedia = false;

  Future<bool> _confirmPreDownload(RiskCategory category) async {
    final alert = category.preDownloadAlert;

    if (category.shouldBlockOpen) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusXl),
          backgroundColor: AppColors.surface,
          title: const Row(
            children: [
              Icon(Icons.dangerous_rounded, color: AppColors.alertRed, size: 24.0),
              SizedBox(width: 8.0),
              Text('Download Blocked', style: TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          content: Text(alert),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return false;
    }

    if (category.shouldWarnBeforeOpen) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.borderRadiusXl),
          backgroundColor: AppColors.surface,
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.warningAmber, size: 24.0),
              SizedBox(width: 8.0),
              Text('Security Warning', style: TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          content: Text('$alert\n\nDo you still want to save or open this file?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.warningAmber),
              child: const Text('Proceed'),
            ),
          ],
        ),
      );
      return go == true;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.safeGreen,
          content: Text(alert),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    return true;
  }

  Future<void> _saveMediaToDownloads(String sourcePath) async {
    final allowed = await _confirmPreDownload(widget.record.resultCategory);
    if (!allowed) return;

    setState(() => _isSavingMedia = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final source = File(sourcePath);
      if (!await source.exists()) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Media file is no longer accessible on device.')),
        );
        return;
      }

      final fileName = 'SafeShare_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final downloadDir = Directory('/storage/emulated/0/Download');

      String destPath;
      if (await downloadDir.exists()) {
        destPath = '${downloadDir.path}/$fileName';
      } else {
        destPath = '${source.parent.path}/$fileName';
      }

      await source.copy(destPath);

      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.safeGreen,
          content: Text('Saved successfully to Downloads ($fileName)'),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.alertRed,
          content: Text('Failed to save media: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSavingMedia = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final bool hasLocalMedia = record.mediaPath != null &&
        record.mediaPath!.isNotEmpty &&
        File(record.mediaPath!).existsSync();

    final bool mentionsAttachment = record.messageText != null &&
        (record.messageText!.contains('.apk') ||
            record.messageText!.contains('.pdf') ||
            record.messageText!.contains('.zip') ||
            record.messageText!.toLowerCase().contains('photo') ||
            record.messageText!.toLowerCase().contains('document') ||
            record.messageText!.toLowerCase().contains('attachment'));

    final isMalicious = record.resultCategory == RiskCategory.malicious;
    final isSuspicious = record.resultCategory == RiskCategory.suspicious || record.resultCategory == RiskCategory.caution;

    final Color statusColor = isMalicious
        ? AppColors.alertRed
        : (isSuspicious ? AppColors.warningAmber : AppColors.safeGreen);

    final Color statusBg = isMalicious
        ? AppColors.alertRedBg
        : (isSuspicious ? AppColors.warningAmberBg : AppColors.safeGreenBg);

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
              padding: const EdgeInsets.symmetric(horizontal: 10.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, size: 22.0),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4.0),
                  const Text(
                    'Scan Analysis',
                    style: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textHeading,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.alertRed),
                    tooltip: 'Delete Record',
                    onPressed: () async {
                      final confirmed = await ConfirmationDialog.show(
                        context: context,
                        title: 'Delete Scan Record',
                        content:
                            'Are you sure you want to remove this record from local storage? This action cannot be undone.',
                        confirmLabel: 'Delete',
                        isDestructive: true,
                      );
                      if (confirmed && context.mounted) {
                        if (widget.onDelete != null) {
                          await widget.onDelete!(record.id);
                        }
                        if (context.mounted) {
                          Navigator.of(context).pop();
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Status and Severity Hero Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: AppSpacing.borderRadiusXl,
                border: Border.all(
                  color: statusColor.withOpacity(0.3),
                  width: 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RiskStatusLabel(category: record.resultCategory),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppSpacing.borderRadiusPill,
                          border: Border.all(color: statusColor.withOpacity(0.2)),
                        ),
                        child: Text(
                          'RISK SCORE: ${record.riskScore}/100',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    record.explanation,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textHeading,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // 2. Captured Media Preview (if available)
            if (hasLocalMedia) ...[
              _buildSection(
                title: 'CAPTURED MEDIA TELEMETRY',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Builder(
                      builder: (context) {
                        final path = record.mediaPath!;
                        final lower = path.toLowerCase();
                        final isImageFile = lower.endsWith('.jpg') ||
                            lower.endsWith('.jpeg') ||
                            lower.endsWith('.png') ||
                            lower.endsWith('.webp') ||
                            lower.endsWith('.bmp') ||
                            lower.endsWith('.gif');

                        if (!isImageFile) {
                          // Display non-image attachment card safely without ImageException
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: AppSpacing.borderRadiusMd,
                              border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48.0,
                                  height: 48.0,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    borderRadius: AppSpacing.borderRadiusMd,
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.insert_drive_file_rounded, size: 26.0, color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(width: 12.0),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        path.split(Platform.pathSeparator).last,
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
                                      const Text(
                                        'Non-image attachment captured by background monitor',
                                        style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ClipRRect(
                          borderRadius: AppSpacing.borderRadiusMd,
                          child: Image.file(
                            File(path),
                            width: double.infinity,
                            height: 200,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: double.infinity,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: AppSpacing.borderRadiusMd,
                                  border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.broken_image_outlined, size: 36.0, color: AppColors.textMuted),
                                    SizedBox(height: 6.0),
                                    Text(
                                      'Media preview unavailable or corrupted format',
                                      style: TextStyle(fontSize: 12.0, color: AppColors.textMuted),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10.0),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isSavingMedia
                            ? null
                            : () => _saveMediaToDownloads(record.mediaPath!),
                        icon: _isSavingMedia
                            ? const SizedBox(
                                width: 14.0,
                                height: 14.0,
                                child: CircularProgressIndicator(strokeWidth: 2.0),
                              )
                            : const Icon(Icons.download_rounded, size: 16.0),
                        label: Text(_isSavingMedia ? 'Saving...' : 'Save File to Downloads'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14.0),
            ],

            // 3. Message Content Card
            _buildSection(
              title: 'NOTIFICATION PAYLOAD',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: AppSpacing.borderRadiusPill,
                        ),
                        child: Text(
                          record.sourceApp,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      if (record.senderLabel != null && record.senderLabel!.isNotEmpty) ...[
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            'From: ${record.senderLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textHeading,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  const Divider(height: 1.0, color: AppColors.borderSubtle),
                  const SizedBox(height: 10.0),
                  SelectableText(
                    record.isPreviewHidden
                        ? AppStrings.hiddenContentNotice
                        : (record.messageText ?? 'No message body available.'),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: record.isPreviewHidden ? AppColors.textMuted : AppColors.textPrimary,
                      fontStyle: record.isPreviewHidden ? FontStyle.italic : FontStyle.normal,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // 4. Media Downloading State (if applicable)
            if (mentionsAttachment && !hasLocalMedia) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: AppSpacing.borderRadiusXl,
                  border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.folder_open_rounded, size: 18.0, color: AppColors.primary),
                        SizedBox(width: 8.0),
                        Text(
                          'Messaging App Shared Folder',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textHeading),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    const Text(
                      'SafeShare monitors WhatsApp, Telegram, and device download folders. Once the file finishes saving, open File Scanner to verify its sandbox verdict.',
                      style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary, height: 1.35),
                    ),
                    const SizedBox(height: 10.0),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AttachmentScannerScreen()),
                        );
                      },
                      icon: const Icon(Icons.security_rounded, size: 16.0),
                      label: const Text('Open in Sandbox Vault'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14.0),
            ],

            // 5. Threat Indicators Identified
            _buildSection(
              title: 'IDENTIFIED INDICATORS (${record.matchedIndicators.length})',
              child: record.matchedIndicators.isEmpty
                  ? const Text(
                      'No phishing patterns, extortion keywords, or known threat signatures were detected in this message.',
                      style: TextStyle(fontSize: 13.0, color: AppColors.textSecondary),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: record.matchedIndicators.map((ind) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 3.0),
                                child: Icon(
                                  Icons.label_important_rounded,
                                  size: 15.0,
                                  color: AppColors.alertRed,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: Text(
                                  ind,
                                  style: const TextStyle(
                                    fontSize: 13.0,
                                    color: AppColors.textHeading,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: 14.0),

            // 6. Detected URLs (if any)
            if (record.detectedUrls.isNotEmpty) ...[
              _buildSection(
                title: 'DETECTED URLS (${record.detectedUrls.length})',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: record.detectedUrls.map((url) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6.0),
                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppSpacing.borderRadiusMd,
                        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.link_rounded, size: 16.0, color: AppColors.primary),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: SelectableText(
                              url,
                              style: const TextStyle(
                                fontSize: 12.0,
                                color: AppColors.textHeading,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14.0),
            ],

            // 7. Technical Audit Metadata
            _buildSection(
              title: 'AUDIT TRAIL & SYSTEM TELEMETRY',
              child: Column(
                children: [
                  _buildMetadataRow('Engine Version', 'SafeShare Heuristic Core v4.2'),
                  _buildMetadataRow('Analysis Mode', record.analysisSource),
                  _buildMetadataRow('Received Timestamp', DateFormatter.formatFull(record.receivedDateTime)),
                  _buildMetadataRow('Scanned Timestamp', DateFormatter.formatFull(record.scannedDateTime)),
                  _buildMetadataRow('Package Identifier', record.packageName),
                  _buildMetadataRow('Scan Status', record.scanStatus),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // 8. Disclaimer Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(color: AppColors.borderSubtle, width: 1.0),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, size: 16.0, color: AppColors.textMuted),
                  SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      AppStrings.safeDisclaimer,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20.0),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusXl,
        border: Border.all(color: AppColors.borderSubtle, width: 1.0),
        boxShadow: const [
          BoxShadow(color: Color(0x05000000), blurRadius: 4.0, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              fontFamily: 'monospace',
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10.0),
          child,
        ],
      ),
    );
  }

  Widget _buildMetadataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: AppColors.textHeading,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
