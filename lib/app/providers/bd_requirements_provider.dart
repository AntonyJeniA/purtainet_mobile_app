import 'package:flutter/material.dart';
import '../services/bd_requirements_service.dart';

class BdRequirementsProvider with ChangeNotifier {
  final BdRequirementsService _service = BdRequirementsService();

  List<Map<String, dynamic>> _requirements = [];
  bool _isLoading = false;
  int _totalCount = 0;
  String _errorMessage = '';
  
  // View State
  bool _isListView = true;
  bool get isListView => _isListView;

  void setListView(bool isList) {
    _isListView = isList;
    notifyListeners();
  }

  // Pagination
  int _currentPage = 1;
  int _itemsPerPage = 25;

  // Filters
  String _searchKey = "";
  String _searchColumn = ""; 

  // Getters
  List<Map<String, dynamic>> get requirements => _requirements;
  bool get isLoading => _isLoading;
  int get totalCount => _totalCount;
  String get errorMessage => _errorMessage;
  int get currentPage => _currentPage;
  int get totalPages => (_totalCount / _itemsPerPage).ceil();

  // Filter Getters
  String get searchKey => _searchKey;
  String get searchColumn => _searchColumn;

  // Filter Options (Mapping UI Label to API Column)
  final Map<String, String> filterColumns = {
    'Project': 'name',
    'Key': 'p_key',
    'Billing Address': 'billing_name',
    'Delivery Address': 'delivery_name',
    'Description': 'details',
    'Requirements': 'reqs',
    'Added By': 'added_by',
  };

  final Set<String> _selectedFilters = {};
  Set<String> get selectedFilters => _selectedFilters;

  void toggleFilter(String key) {
    if (_selectedFilters.contains(key)) {
      _selectedFilters.remove(key);
    } else {
      _selectedFilters.add(key);
    }
    notifyListeners();
  }

  void setSearchKey(String value) {
    _searchKey = value;
    notifyListeners();
  }

  void setSearchColumn(String label) {
    _searchColumn = filterColumns[label] ?? "";
    notifyListeners();
    fetchRequirements(refresh: true); // Auto refresh on filter change
  }

  Future<void> fetchRequirements({bool refresh = false, bool isPaging = false}) async {
    if (refresh) {
      _currentPage = 1;
    }
    
    // If refreshing or paging, we clear logic will be handled by replacing data
    if (refresh || isPaging) {
      _isLoading = true;
      notifyListeners();
      // Logic decision: should we clear _requirements immediately? 
      // Often better UX to keep old data until new data arrives to avoid flicker.
      // But if we want to show loading spinner in center...
      if (refresh) _requirements = []; 
    } else {
       // Loading more (infinite scroll)
       _isLoading = true;
       notifyListeners();
    }

    try {
      final startingRecord = (_currentPage - 1) * _itemsPerPage;
      
      final result = await _service.getBdLists(
        startingRecord: startingRecord,
        noOfRecords: _itemsPerPage,
        key: _searchKey,
        column: _searchColumn,
      );

      if (result['success']) {
        final content = result['content'];
        if (content != null && content['Data'] != null) {
          final listData = content['Data']['list'];
          if (listData is List) {
             final newItems = List<Map<String, dynamic>>.from(listData);
             if (refresh || isPaging) {
               _requirements = newItems;
             } else {
               _requirements.addAll(newItems);
             }
          }
          final recCount = content['rec_count'];
          _totalCount = int.tryParse(recCount?.toString() ?? '0') ?? 0;
        }
      } else {
        _errorMessage = result['message'] ?? 'Failed to fetch requirements';
      }
    } catch (e) {
      _errorMessage = "Error: $e";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void goToNextPage() {
    if (currentPage < totalPages) {
      _currentPage++;
      fetchRequirements(isPaging: true);
    }
  }

  void goToPreviousPage() {
    if (_currentPage > 1) {
      _currentPage--;
      fetchRequirements(isPaging: true);
    }
  }

  // Removed infinite scroll loadMore as we are using pagination
}
