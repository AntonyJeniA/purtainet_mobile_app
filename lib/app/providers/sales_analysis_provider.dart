import 'package:flutter/material.dart';
import 'package:purta_i_net/services/sales_analysis_service.dart';

class SalesAnalysisProvider with ChangeNotifier {
  final SalesAnalysisService _service = SalesAnalysisService();

  List<dynamic> _logs = [];
  bool _isLoading = false;
  String _errorMessage = '';
  
  // View Settings
  bool _isListView = true;
  String _viewCode = "M4ETBu";
  String _viewDescription = "Sales Analysis View";
  int _recordsShowing = 15;
  String _columnValue = "Ledger Address";
  List<String> _statusFilters = [];
  
  // Initialize with default filters to avoid empty map errors on save
  Map<String, dynamic> _filters = {
    "status": true,
    "ledger_address_name": true,
    "ledger_contact_name": true,
    "major_worktype": true,
    "lead_source_name": true,
    "expected_duration_signing": true,
    "expected_cost": true,
    "conversation": true,
    "edit": true
  };
  
  // Missing variables restored
  String _searchKey = "";
  int _currentPage = 1;
  
  // Getters
  List<dynamic> get logs => _logs;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  bool get isListView => _isListView;
  String get columnValue => _columnValue;
  String get searchKey => _searchKey;
  int get recordsShowing => _recordsShowing;
  Map<String, dynamic> get filters => _filters;

  Future<void> init() async {
    await fetchViewSettings();
    await fetchLogs();
  }

  // Setters
  void setSearchKey(String val) {
    _searchKey = val;
    _currentPage = 1;
    notifyListeners();
  }
  
  // Set the field to search against (e.g. 'ledger_address_name')
  void setSearchField(String val) {
    _columnValue = val;
    notifyListeners();
  }

  Future<void> setRecordsShowing(int val) async {
    _recordsShowing = val;
    _currentPage = 1;
    notifyListeners();
    
    // Fetch new data
    await fetchLogs(refresh: true);
    
    // Save new settings
    await _saveCurrentSettings();
  }
  
  void setFilter(String key, bool value) {
    _filters[key] = value;
    notifyListeners();
    _saveCurrentSettings(); // Save preference
  }
  
  bool isFieldVisible(String key) {
    // Default to true if not present in filters map
    return _filters[key] ?? true;
  }

  Future<void> fetchViewSettings() async {
    try {
      final result = await _service.getViewSettings();
      if (result['success'] == true && result['content'] != null) {
          final content = result['content'];
          // Check if Data exists and is a Map. API returns [] if empty.
          if (content['Data'] != null && content['Data'] is Map) {
              final data = content['Data'];
              _viewCode = data['view_code'] ?? _viewCode;
              _viewDescription = data['view_description'] ?? _viewDescription;
              _recordsShowing = int.tryParse(data['records_showing'].toString()) ?? 15;
              _columnValue = data['column_value'] ?? _columnValue;
              
              if (data['filters'] is Map) {
                _filters = Map<String, dynamic>.from(data['filters']);
              }
              
              // Handle grid_view/list_view flags
              final isGrid = data['grid_view'] == "1" || data['grid_view'] == true;
              final isList = data['list_view'] == "1" || data['list_view'] == true;
              
              // Prefer explicit flag, default to list if ambiguous
              if (isGrid) {
                 _isListView = false;
              } else if (isList) {
                 _isListView = true;
              }
          } else {
             debugPrint("View settings Data is null or not a map (likely empty list), keeping defaults.");
          }
      }
    } catch(e) {
      debugPrint("Error fetching settings: $e");
    }
  }

  Future<void> fetchLogs({bool refresh = false}) async {
    if (refresh) {
        _currentPage = 1;
        _logs = [];
    }
    
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
        final startingRecord = (_currentPage - 1) * _recordsShowing;
        // Debug print to confirm API call parameters
        debugPrint("Fetching logs: Start=$startingRecord, Count=$_recordsShowing, Key=$_searchKey, Column=$_columnValue");
        
        final result = await _service.getSalesList(
            startingRecord: startingRecord,
            noOfRecords: _recordsShowing,
            column: _columnValue,
            key: _searchKey,
            status: _statusFilters,
        );

        if (result['success'] == true) {
             final content = result['content'];
             if (content != null) {
                 if (content['Result'] == true) {
                     // Robust parsing for Data -> list structure
                     // Handle cases where Data might be the list itself or wrapped
                     if (content['Data'] != null) {
                        if (content['Data'] is Map && content['Data']['list'] is List) {
                            _logs = List<dynamic>.from(content['Data']['list']);
                        } else if (content['Data'] is List) {
                            _logs = List<dynamic>.from(content['Data']);
                        } else {
                           _logs = [];
                        }
                     } else if (content['list'] is List) {
                         _logs = List<dynamic>.from(content['list']);
                     } else {
                         _logs = [];
                     }
                 } else {
                    // "No records found" case - NOT AN ERROR
                    _logs = [];
                 }
             }
        } else {
            _errorMessage = result['message'] ?? 'Failed to fetch data';
        }
    } catch (e) {
        debugPrint("FetchLogs Error: $e");
        _errorMessage = e.toString();
        // If it's a 302, it might be auth related, but we just show the error for now
    } finally {
        _isLoading = false;
        notifyListeners();
    }
  }

  Future<void> _saveCurrentSettings() async {
      final viewData = {
        "view_code": _viewCode,
        "view_description": _viewDescription,
        "records_showing": _recordsShowing,
        "filters": _filters,
        "column_value": _columnValue,
        "list_view": _isListView,
        "grid_view": !_isListView,
        "options_collapse": false 
      };
      
      try {
        await _service.saveViewSettings(viewData: viewData);
      } catch (e) {
          debugPrint("Error saving settings: $e");
      }
  }

  Future<void> toggleViewMode(bool isList) async {
      _isListView = isList;
      notifyListeners();
      await _saveCurrentSettings();
  }
}

