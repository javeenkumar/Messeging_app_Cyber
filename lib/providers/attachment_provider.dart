import 'dart:io';
import 'package:flutter/foundation.dart';
import '../data/models/attachment_record.dart';
import '../data/repositories/scan_repository.dart';
import '../services/attachment_scanner.dart';

class AttachmentProvider with ChangeNotifier {
  final ScanRepository _scanRepository;
  final AttachmentScanner _scanner;

  List<AttachmentRecord> _attachmentRecords = [];
  bool _isScanning = false;
  AttachmentRecord? _currentScanResult;
  String? _errorMessage;

  AttachmentProvider({
    ScanRepository? scanRepository,
    AttachmentScanner? scanner,
  })  : _scanRepository = scanRepository ?? ScanRepository(),
        _scanner = scanner ?? AttachmentScanner();

  List<AttachmentRecord> get attachmentRecords => _attachmentRecords;
  bool get isScanning => _isScanning;
  AttachmentRecord? get currentScanResult => _currentScanResult;
  String? get errorMessage => _errorMessage;

  Future<void> loadAttachmentHistory() async {
    _attachmentRecords = await _scanRepository.getAttachmentRecords();
    notifyListeners();
  }

  Future<AttachmentRecord?> scanFile(File file) async {
    _isScanning = true;
    _errorMessage = null;
    _currentScanResult = null;
    notifyListeners();

    try {
      final record = await _scanner.scanFile(file);
      await _scanRepository.insertAttachmentRecord(record);
      _currentScanResult = record;
      await loadAttachmentHistory();
      return record;
    } catch (e) {
      _errorMessage = 'Scan error: ${e.toString()}';
      return null;
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> deleteAttachment(String id) async {
    await _scanRepository.deleteAttachmentRecord(id);
    await loadAttachmentHistory();
  }

  Future<void> clearAllAttachments() async {
    await _scanRepository.clearAllAttachmentRecords();
    await loadAttachmentHistory();
  }
}
