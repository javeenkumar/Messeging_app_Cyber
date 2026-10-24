import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/models/risk_level.dart';
import '../data/models/scan_record.dart';
import '../data/repositories/scan_repository.dart';

class ScanHistoryProvider with ChangeNotifier {
  final ScanRepository _scanRepository;

  static const int _pageSize = 30;

  List<ScanRecord> _records = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;

  String _searchQuery = '';
  RiskCategory? _selectedCategory;
  List<RiskCategory>? _selectedCategoryFilters;
  String? _selectedPackage;
  String _sortOrder = 'newest'; // 'newest', 'oldest', 'risk_desc'

  Timer? _debounceTimer;

  ScanHistoryProvider({ScanRepository? scanRepository})
      : _scanRepository = scanRepository ?? ScanRepository();

  List<ScanRecord> get records => _records;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;
  String get searchQuery => _searchQuery;
  RiskCategory? get selectedCategory => _selectedCategory;
  List<RiskCategory>? get selectedCategoryFilters => _selectedCategoryFilters;
  String? get selectedPackage => _selectedPackage;
  String get sortOrder => _sortOrder;
  bool get hasActiveFilter =>
      _selectedCategory != null ||
      _selectedCategoryFilters != null ||
      _selectedPackage != null ||
      _sortOrder != 'newest';

  /// Loads the first page of results (resets pagination).
  Future<void> loadRecords() async {
    _isLoading = true;
    _currentPage = 0;
    _hasMore = true;
    notifyListeners();

    try {
      final results = await _scanRepository.getScanRecords(
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
        categoryFilter: _selectedCategory,
        categoryFilters: _selectedCategoryFilters,
        packageFilter: _selectedPackage,
        sortOrder: _sortOrder,
        limit: _pageSize,
        offset: 0,
      );
      _records = results;
      _hasMore = results.length == _pageSize;
      _currentPage = 1;
    } catch (e) {
      debugPrint('ScanHistoryProvider.loadRecords error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads the next page of results (appends to existing list).
  Future<void> loadMoreRecords() async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    notifyListeners();

    try {
      final results = await _scanRepository.getScanRecords(
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
        categoryFilter: _selectedCategory,
        categoryFilters: _selectedCategoryFilters,
        packageFilter: _selectedPackage,
        sortOrder: _sortOrder,
        limit: _pageSize,
        offset: _currentPage * _pageSize,
      );
      _records.addAll(results);
      _hasMore = results.length == _pageSize;
      _currentPage++;
    } catch (e) {
      debugPrint('ScanHistoryProvider.loadMoreRecords error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Debounced search — waits 350 ms after last keystroke before querying DB.
  void setSearchQuery(String query) {
    _searchQuery = query;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), loadRecords);
  }

  void setCategoryFilter(RiskCategory? category) {
    _selectedCategory = category;
    _selectedCategoryFilters = null;
    loadRecords();
  }

  void setCategoryFilters(List<RiskCategory>? categories) {
    _selectedCategoryFilters = categories;
    _selectedCategory = null;
    loadRecords();
  }

  void setPackageFilter(String? package) {
    _selectedPackage = package;
    loadRecords();
  }

  void setSortOrder(String order) {
    _sortOrder = order;
    loadRecords();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    _selectedCategoryFilters = null;
    _selectedPackage = null;
    _sortOrder = 'newest';
    _debounceTimer?.cancel();
    loadRecords();
  }

  Future<void> deleteRecord(String id) async {
    await _scanRepository.deleteScanRecord(id);
    _records.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  Future<void> clearAllHistory() async {
    await _scanRepository.clearAllScanRecords();
    _records = [];
    _hasMore = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
