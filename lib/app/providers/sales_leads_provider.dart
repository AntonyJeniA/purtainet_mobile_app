import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/sales_leads_service.dart';

class SalesLeadsProvider with ChangeNotifier {
  final SalesLeadsService _service = SalesLeadsService();
  
  List<Map<String, dynamic>> _leads = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _offset = 0;
  final int _limit = 25;
  int _totalRecords = 0;
  
  // Search state
  String _searchColumn = "company_name";
  String _searchKey = "";
  
  // View state
  bool _isListView = true;
  String _isDeleted = 'no'; // 'no', 'yes', 'all'

  // Getters
  bool get isListView => _isListView;
  String get isDeleted => _isDeleted;
  String get searchColumn => _searchColumn; 
  List<Map<String, dynamic>> get leads => _leads;
  bool get isLoading => _isLoading;

  // Search Column Mapping
  final Map<String, String> searchColumns = {
    'Company Name': 'company_name',
    'Category': 'category', 
    'Location': 'location',
    'Company Type': 'company_type',
    'Web Link': 'web_link',
    'Contact Name': 'contact_name',
    'Designation': 'designation',
    'Email Id': 'email_id',
    'Contact Number': 'contact_number',
    'Company Profile Sent?': 'company_profile_sent', 
    'Remarks': 'remarks',
    'Updated By': 'updated_by',
    'Updated On': 'updated_on'
  };

  int get currentPage => (_offset ~/ _limit) + 1;
  int get totalPages => (_totalRecords / _limit).ceil();

  // Setters
  void setIsDeleted(String value) {
     _isDeleted = value;
     fetchLeads(refresh: true);
  }

  void setSearchColumn(String displayColumn) {
     if (searchColumns.containsKey(displayColumn)) {
        _searchColumn = searchColumns[displayColumn]!;
        fetchLeads(refresh: true);
     }
  }

  void setSearchKey(String key) {
     _searchKey = key;
     // Debounce could be added here, but for now we rely on explicit refresh or just updating state
     // If FilterBar sends Submit, we fetch.
  }
  
  void goToNextPage() {
     if (_hasMore) {
        fetchLeads();
     }
  }
  
  void goToPreviousPage() {
     if (_offset >= _limit) {
        // This logic is tricky with infinite scroll "append" style vs "page" style.
        // BdRequirements seems to be "Page" style (since it has numbers)?
        // If it's page style, we should replace _leads, not append.
        // I'll assume Page style for consistency with FilterBar pagination.
        _offset -= _limit;
        _manualPageFetch();
     }
  }
  
  Future<void> _manualPageFetch() async {
      _isLoading = true;
      notifyListeners();
      try {
        final response = await _service.getSalesLeads(
          offset: _offset,
          limit: _limit,
          column: _searchColumn,
          key: _searchKey,
        );
        if (response['success'] == true && response['content'] != null) {
             final content = response['content'];
             if (content is Map) {
                final dataContainer = content['Data'];
                final recCount = content['rec_count'] ?? 0;
                _totalRecords = int.tryParse(recCount.toString()) ?? 0;
                
                List<Map<String, dynamic>> newItems = [];
                if (dataContainer is Map && dataContainer['list'] is List) {
                   final list = dataContainer['list'] as List;
                   newItems = List<Map<String, dynamic>>.from(list.map((e) => Map<String, dynamic>.from(e)));
                } else if (dataContainer is List) {
                   newItems = List<Map<String, dynamic>>.from(dataContainer.map((e) => Map<String, dynamic>.from(e)));
                }
                
                // For Page Style, we REPLACE leads
                _leads = newItems; 
                _hasMore = _offset + _leads.length < _totalRecords;
             }
        }
      } finally {
         _isLoading = false;
         notifyListeners();
      }
  }
  
  @override
  Future<void> fetchLeads({bool refresh = false}) async {
    if (refresh) {
      _offset = 0;
      _leads = []; // Clear leads to trigger loading state in UI
    }
    
    _isLoading = true;
    notifyListeners();
    
    try {
      final response = await _service.getSalesLeads(
        offset: _offset,
        limit: _limit,
        column: _searchColumn,
        key: _searchKey,
      );
      
      debugPrint("SalesLeadsProvider: Response received: $response");

      final success = response['success'] == true || response['success'] == 'true';
      final content = response['content'];
      
      if (success && content != null) {
         debugPrint("SalesLeadsProvider: Content found: $content");
         
         if (content is Map) {
            // Also check internal Result flag if present
            // final result = content['Result'] == true || content['Result'] == 'true';
            
            final dataContainer = content['Data'];
            debugPrint("SalesLeadsProvider: Data container: $dataContainer");

            final recCount = content['rec_count'] ?? 0;
            _totalRecords = int.tryParse(recCount.toString()) ?? 0;
            debugPrint("SalesLeadsProvider: Total Records: $_totalRecords");
            
            List<Map<String, dynamic>> newItems = [];
            
            // Handle Data as Map with 'list' key (New Format)
            if (dataContainer is Map && dataContainer['list'] is List) {
               debugPrint("SalesLeadsProvider: Parsing Data as Map -> list");
               final list = dataContainer['list'] as List;
               newItems = List<Map<String, dynamic>>.from(list.map((e) => Map<String, dynamic>.from(e)));
            }
            // Handle Data as List (Fallback/Old Format)
            else if (dataContainer is List) {
               debugPrint("SalesLeadsProvider: Parsing Data as List");
               newItems = List<Map<String, dynamic>>.from(dataContainer.map((e) => Map<String, dynamic>.from(e)));
            } else {
               debugPrint("SalesLeadsProvider: Data container is of unexpected type: ${dataContainer.runtimeType}");
            }
            
            debugPrint("SalesLeadsProvider: Parsed items count: ${newItems.length}");

            // WE are supporting Pagination Bar "1, 2, 3", so we must replace data, not append logic?
            // If the original provider used "Load More" infinite scroll, append is fine.
            // But FilterBar has "< 1 >".
            // So it expects Page View.
            // So we REPLACE data.
            _leads = newItems;
            
            // _hasMore logic
            _hasMore = (_offset + _limit) < _totalRecords;
         } else {
             debugPrint("SalesLeadsProvider: Content is NOT a Map");
         }
      } else {
          debugPrint("SalesLeadsProvider: Success is false or content null");
      }
    } catch (e) {
       debugPrint("Provider Error: $e");
    } finally {
       _isLoading = false;
       notifyListeners();
    }
  }
  
  void setListView(bool isList) {
     _isListView = isList;
     notifyListeners();
  }
}
