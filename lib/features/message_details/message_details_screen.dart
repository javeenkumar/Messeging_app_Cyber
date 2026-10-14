import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/risk_status_label.dart';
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

  Future<void> _saveMediaToDownloads(String sourcePath) async {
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
        // Fallback: save to app cache / documents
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Scan Analysis'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.alertRed),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status and Severity Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: record.resultCategory.backgroundColor,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.all(
                  color: record.resultCategory.borderColor,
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
                      Text(
                        'Risk Score: ${record.riskScore}/100',
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w700,
                          color: record.resultCategory.textColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    record.explanation,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: record.resultCategory.textColor,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Captured Media Preview (if available)
            if (hasLocalMedia) ...[
              _buildSection(
                title: 'Captured Notification Image Preview',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: AppSpacing.borderRadiusSm,
                      child: Image.file(
                        File(record.mediaPath!),
                        width: double.infinity,
                        height: 200,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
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
                            : const Icon(Icons.download, size: 16.0),
                        label: Text(_isSavingMedia ? 'Saving...' : 'Save Image to Downloads'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Message Content Card
            _buildSection(
              title: 'Captured Notification Content',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Source:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        record.sourceApp,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (record.senderLabel != null && record.senderLabel!.isNotEmpty) ...[
                        const SizedBox(width: AppSpacing.md),
                        const Text(
                          'Sender:',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            record.senderLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    record.isPreviewHidden
                        ? AppStrings.hiddenContentNotice
                        : (record.messageText ?? 'No message body available.'),
                    style: TextStyle(
                      fontSize: 14.0,
                      color: record.isPreviewHidden ? AppColors.textSecondary : AppColors.textPrimary,
                      fontStyle: record.isPreviewHidden ? FontStyle.italic : FontStyle.normal,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Attachment or file inspection prompt if message mentions files
            if (mentionsAttachment && !hasLocalMedia) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.border, width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.attachment, size: 18.0, color: AppColors.primary),
                        SizedBox(width: AppSpacing.xs),
                        Text(
                          'Attachment Reference Detected',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'This message references a file or document. Android sandboxing protects private messaging storage; you can inspect the file safely in SafeShare using the File Scanner.',
                      style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.35),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AttachmentScannerScreen()),
                        );
                      },
                      icon: const Icon(Icons.security, size: 16.0),
                      label: const Text('Open in File Scanner'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Threat Indicators
            _buildSection(
              title: 'Indicators Identified (${record.matchedIndicators.length})',
              child: record.matchedIndicators.isEmpty
                  ? const Text(
                      'No configured scam indicators or suspicious patterns were detected in this message.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: record.matchedIndicators.map((ind) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 4.0),
                                child: Icon(
                                  Icons.label_important_outline,
                                  size: 15.0,
                                  color: AppColors.alertRed,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  ind,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textPrimary,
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
            const SizedBox(height: AppSpacing.md),

            // Detected URLs
            if (record.detectedUrls.isNotEmpty) ...[
              _buildSection(
                title: 'Detected URLs (${record.detectedUrls.length})',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: record.detectedUrls.map((url) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.neutralGrayBg,
                        borderRadius: AppSpacing.borderRadiusSm,
                        border: Border.all(color: AppColors.border, width: 1.0),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.link, size: 16.0, color: AppColors.primary),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: SelectableText(
                              url,
                              style: const TextStyle(
                                fontSize: 13.0,
                                color: AppColors.textPrimary,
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
              const SizedBox(height: AppSpacing.md),
            ],

            // Technical Audit Metadata
            _buildSection(
              title: 'Scan Metadata & Audit Trail',
              child: Column(
                children: [
                  _buildMetadataRow('Engine Version', 'SafeShare Rule-Based Heuristic v1.0'),
                  _buildMetadataRow('Analysis Mode', record.analysisSource),
                  _buildMetadataRow('Received Timestamp', DateFormatter.formatFull(record.receivedDateTime)),
                  _buildMetadataRow('Scanned Timestamp', DateFormatter.formatFull(record.scannedDateTime)),
                  _buildMetadataRow('Package Identifier', record.packageName),
                  _buildMetadataRow('Scan Status', record.scanStatus),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Disclaimer Banner
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                color: AppColors.neutralGrayBg,
                borderRadius: AppSpacing.borderRadiusMd,
                border: Border.fromBorderSide(BorderSide(color: AppColors.border, width: 1.0)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.shield_outlined, size: 16.0, color: AppColors.textSecondary),
                  SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      AppStrings.safeDisclaimer,
                      style: TextStyle(
                        fontSize: 12.0,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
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
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: AppColors.border, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }

  Widget _buildMetadataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
