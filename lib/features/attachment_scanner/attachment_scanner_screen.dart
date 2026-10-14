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
      final files = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (files.isNotEmpty && files.first.path != null && mounted) {
        final file = File(files.first.path!);
        await context.read<AttachmentProvider>().scanFile(file);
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Attachment Scanner'),
        actions: [
          if (attachmentProvider.attachmentRecords.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.textSecondary),
              tooltip: 'Clear Attachment History',
              onPressed: () async {
                final confirmed = await ConfirmationDialog.show(
                  context: context,
                  title: 'Clear Attachment History',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.screenVertical,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Action Card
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
                      Icon(Icons.file_present_outlined, size: 20.0, color: AppColors.primary),
                      SizedBox(width: AppSpacing.xs),
                      Text(
                        'Local File & Image Inspection',
                        style: TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Select a document, image, or suspicious APK to analyze file signatures, disguise mechanisms, and deceptive double extensions.',
                    style: TextStyle(
                      fontSize: 13.0,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    height: 44.0,
                    child: ElevatedButton.icon(
                      onPressed: isScanning ? null : _pickAndScanFile,
                      icon: isScanning
                          ? const SizedBox(
                              width: 16.0,
                              height: 16.0,
                              child: CircularProgressIndicator(strokeWidth: 2.0, color: Colors.white),
                            )
                          : const Icon(Icons.upload_file, size: 18.0),
                      label: Text(isScanning ? 'Inspecting File...' : 'Select File to Scan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Scan Progress or Result Banner
            if (isScanning) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.borderRadiusMd,
                  border: Border.all(color: AppColors.border, width: 1.0),
                ),
                child: const Row(
                  children: [
                    CircularProgressIndicator(strokeWidth: 2.5),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Performing Structural Inspection',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Verifying magic bytes, double extensions, and SHA-256 checksum...',
                            style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ] else if (currentResult != null) ...[
              _buildScanResultCard(currentResult),
              const SizedBox(height: AppSpacing.md),
            ],

            // Section: Previous Inspections
            const Text(
              'Inspection History',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),

            if (attachmentProvider.attachmentRecords.isEmpty && currentResult == null)
              const EmptyStateView(
                icon: Icons.folder_open_outlined,
                title: 'No Files Inspected Yet',
                message: 'Files shared with SafeShare or chosen via file picker will appear here.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: attachmentProvider.attachmentRecords.length,
                separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final record = attachmentProvider.attachmentRecords[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppSpacing.borderRadiusMd,
                      border: Border.all(color: AppColors.border, width: 1.0),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.insert_drive_file_outlined, size: 18.0, color: AppColors.primary),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                record.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            RiskStatusLabel(category: record.resultCategory, isCompact: true),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Text(
                              record.formattedFileSize,
                              style: const TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              record.mimeType,
                              style: const TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 16.0, color: AppColors.textTertiary),
                              visualDensity: VisualDensity.compact,
                              onPressed: () => attachmentProvider.deleteAttachment(record.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanResultCard(AttachmentRecord result) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.borderRadiusMd,
        border: Border.all(color: result.resultCategory.borderColor, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RiskStatusLabel(category: result.resultCategory),
              const Spacer(),
              Text(
                'Risk Score: ${result.riskScore}/100',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                  color: result.resultCategory.textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            result.fileName,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2.0),
          Text(
            'Size: ${result.formattedFileSize} • Type: ${result.mimeType}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          if (result.sha256 != null) ...[
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              'SHA-256: ${result.sha256}',
              style: const TextStyle(fontSize: 11.0, color: AppColors.textTertiary, fontFamily: 'monospace'),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Findings & Disclaimers:',
            style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          ...result.findings.map(
            (finding) => Padding(
              padding: const EdgeInsets.only(bottom: 3.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 4.0),
                    child: Icon(Icons.circle, size: 6.0, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      finding,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
