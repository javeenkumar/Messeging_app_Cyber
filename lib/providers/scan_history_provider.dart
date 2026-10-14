import 'package:flutter/foundation.dart';
import '../data/models/risk_level.dart';
import '../data/models/scan_record.dart';
import '../data/repositories/scan_repository.dart';

class ScanHistoryProvider with ChangeNotifier {
  final ScanRepository _scanRepository;

  List<ScanRecord> _records = [];
  bool _isLoading = false;
  String _searchQuery = '';
  RiskCategory? _selectedCategory;
  String? _selectedPackage;

  ScanHistoryProvider({ScanRepository? scanRepository})
      : _scanRepository = scanRepository ?? ScanRepository();

  List<ScanRecord> get records => _records;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  RiskCategory? get selectedCategory => _selectedCategory;
  String? get selectedPackage => _selectedPackage;

  Future<void> loadRecords() async {
    _isLoading = true;
    notifyListeners();

    _records = await _scanRepository.getScanRecords(
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      categoryFilter: _selectedCategory,
      packageFilter: _selectedPackage,
    );

    _isLoading = false;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    loadRecords();
  }

  void setCategoryFilter(RiskCategory? category) {
    _selectedCategory = category;
    loadRecords();
  }

  void setPackageFilter(String? package) {
    _selectedPackage = package;
    loadRecords();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _selectedPackage = null;
    loadRecords();
  }

  Future<void> deleteRecord(String id) async {
    await _scanRepository.deleteScanRecord(id);
    await loadRecords();
  }

  Future<void> clearAllHistory() async {
    await _scanRepository.clearAllScanRecords();
    await loadRecords();
  }
}
