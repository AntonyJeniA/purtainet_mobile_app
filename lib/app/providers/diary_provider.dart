import 'package:flutter/material.dart';
import '../services/diary_service.dart';
import '../services/profile_service.dart';
import '../../tokenstorage.dart';

class DiaryProvider extends ChangeNotifier {
  final DiaryService _diaryService = DiaryService();
  final TokenStorage _tokenStorage = TokenStorage();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  List<dynamic> _diaryList = [];
  List<dynamic> get diaryList => _diaryList;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  bool _isListView = true;
  bool get isListView => _isListView;

  String _searchKeyword = '';
  String get searchKeyword => _searchKeyword;

  int _currentPage = 1;
  int get currentPage => _currentPage;
  final int _itemsPerPage = 15;

  String _currentUserName = '';
  String get currentUserName => _currentUserName;

  String _isDeleted = "no"; // "no" for Existing, "yes" for Removed
  String get isDeleted => _isDeleted;

  Map<String, dynamic>? _viewSettings;
  Map<String, dynamic>? get viewSettings => _viewSettings;

  // View settings defaults
  final String _viewCode = "wqBuJQ";
  final String _qgsdbz = "kBUXd60QHWU0lJkL2FmDQg==";

  void setSearchKeyword(String value) {
    _searchKeyword = value;
    _currentPage = 1; // Reset to first page on search
    notifyListeners();
  }

  void setIsDeleted(String value) {
    _isDeleted = value;
    _currentPage = 1; // Reset to first page on toggle
    notifyListeners();
  }

  void setCurrentPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  int get totalPages => (_totalCount / _itemsPerPage).ceil() == 0 ? 1 : (_totalCount / _itemsPerPage).ceil();

  Future<void> fetchDiaryDetails({
    required String fromDate,
    required String toDate,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      List<Map<String, dynamic>>? search;
      if (_searchKeyword.isNotEmpty) {
        search = [
          {"incolumn": "subject", "keyword": _searchKeyword, "matchingtype": "", "moreless": ""}
        ];
      }

      final result = await _diaryService.getDiaryDetails(
        fromDate: fromDate,
        toDate: toDate,
        startingRecord: (_currentPage - 1) * _itemsPerPage,
        noOfRecords: _itemsPerPage,
        isDeleted: _isDeleted,
        search: search,
      );

      if (result['success']) {
        final content = result['data'];
        final resultData = content['ResultData'];
        
        if (resultData is List) {
          _diaryList = resultData;
          _totalCount = int.tryParse(content['total_count']?.toString() ?? '0') ?? 0;
          
          // DEBUG: Print the first item to understand permission fields
          if (_diaryList.isNotEmpty) {
            debugPrint("🔍 DIARY ITEM KEYS: ${_diaryList.first.keys.toList()}");
            debugPrint("🔍 DIARY ITEM DATA: ${_diaryList.first}");
          }
        } else {
          // Sometimes API returns a string like "No Records found....." instead of a list
          _diaryList = [];
          _totalCount = 0;
          _error = null; // No error label, just empty
        }
      } else {
        _error = result['message'];
        _diaryList = [];
        _totalCount = 0;
      }
    } catch (e) {
      _error = e.toString();
      _diaryList = [];
      _totalCount = 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _hasEditPermission = false;
  bool get hasEditPermission => _hasEditPermission;

  Future<void> fetchViewSettings(String userId) async {
    String? finalUserId = userId.isEmpty ? await _tokenStorage.getUserId() : userId;
    if (finalUserId == null || finalUserId.isEmpty) return;

    try {
      final result = await _diaryService.getViewSettings(
        userId: finalUserId,
        viewCode: _viewCode,
        qgsdbz: _qgsdbz,
      );

      if (result['success']) {
        _viewSettings = result['data'];
        final data = _viewSettings?['Data'];
        
        // Parse view settings to update list/grid state
        if (data != null) {
           if (data['grid_view'] == '1') {
             _isListView = false;
           } else if (data['list_view'] == '1') {
             _isListView = true;
           }
           
           // Check if user has edit permission from view settings
           if (data['filters'] != null && data['filters']['edit'] != null) {
             _hasEditPermission = data['filters']['edit'] == 1 || data['filters']['edit'] == '1';
             debugPrint('📝 User has edit permission: $_hasEditPermission');
           }
           
           // Ensure UI updates after setting the state
           notifyListeners();
        }
      }
    } catch (e) {
      debugPrint("Error fetching view settings: $e");
    }
  }

  /// Fetch current user's name from profile API
  Future<void> fetchCurrentUserName() async {
    try {
      final ProfileService profileService = ProfileService();
      final result = await profileService.getProfilePic();
      
      if (result['success']) {
        final content = result['data'];
        debugPrint('📋 Profile API response: $content');
        
        // The API might return the name in different fields
        if (content != null) {
          // Try multiple possible field names
          _currentUserName = content['user_name'] ?? 
                            content['name'] ?? 
                            content['full_name'] ??
                            content['employee_name'] ??
                            content['profile_name'] ??
                            '';
          
          debugPrint('👤 Current user name: "$_currentUserName"');
          
          if (_currentUserName.isEmpty) {
            debugPrint('⚠️ Could not find user name in profile response. Available keys: ${content.keys}');
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching current user name: $e');
    }
  }

  Future<void> toggleView(String userId, bool listView) async {
    _isListView = listView;
    notifyListeners();

    String? finalUserId = userId.isEmpty ? await _tokenStorage.getUserId() : userId;
    if (finalUserId == null || finalUserId.isEmpty) return;

    // Prepare payload for saving settings
    final viewData = {
      "view_code": _viewCode,
      "view_description": "SDLC Design View",
      "records_showing": 25,
      "filters": {
        "slno": true,
        "subject": true,
        "names_shared_by": true,
        "names_shared_to": true,
        "created_by": true,
        "created_at": true,
        "edit": true
      },
      "column_value": "subject",
      "list_view": listView,
      "grid_view": !listView,
      "options_collapse": false
    };

    try {
      await _diaryService.saveViewSettings(
        userId: finalUserId,
        viewData: viewData,
        qgsdbz: _qgsdbz,
      );
    } catch (e) {
      debugPrint("Error saving view settings: $e");
    }
  }

  // --- Diary Content Logic ---

  bool _isContentLoading = false;
  bool get isContentLoading => _isContentLoading;

  List<dynamic> _diaryContentList = [];
  List<dynamic> get diaryContentList => _diaryContentList;

  Future<void> fetchDiaryContent(String code) async {
    _isContentLoading = true;
    _diaryContentList = [];
    notifyListeners();

    try {
      final result = await _diaryService.getDiaryContentByCode(code: code);
      
      if (result['success']) {
        final content = result['data'];
        final data = content['Data'];
        if (data != null && data['list'] is List) {
          _diaryContentList = data['list'];
        }
      } else {
        debugPrint("Failed to load content: ${result['message']}");
      }
    } catch (e) {
      debugPrint("Error fetching diary content: $e");
    } finally {
      _isContentLoading = false;
      notifyListeners();
    }
  }

  // --- Edit Diary Logic ---

   bool _isEditLoading = false;
   bool get isEditLoading => _isEditLoading;
 
  bool _isCreateLoading = false;
  bool get isCreateLoading => _isCreateLoading;

  Future<Map<String, dynamic>> editDiary({
    required String code,
    required String subject,
    required List<String> descriptions,
  }) async {
    _isEditLoading = true;
    notifyListeners();
    try {
      final result = await _diaryService.editDiaryDetails(
          code: code, subject: subject, description: descriptions);
      
      return result;
    } catch (e) {
      return {'success': false, 'message': 'Provider Error: $e'};
    } finally {
      _isEditLoading = false;
      notifyListeners();
    }
  }

  // --- Delete Description Logic ---

  Future<Map<String, dynamic>> deleteDescription(String id) async {
    try {
      final result = await _diaryService.deleteDiaryDescription(id: id);
      return result;
    } catch (e) {
      return {'success': false, 'message': 'Provider Error: $e'};
    }
  }

  // --- Delete Diary Entry Logic ---

  Future<Map<String, dynamic>> deleteDiaryEntry(String code) async {
    try {
      final result = await _diaryService.deleteDiaryEntry(code: code);
      return result;
    } catch (e) {
      return {'success': false, 'message': 'Provider Error: $e'};
    }
  }

  // --- Add Diary entry logic ---

  Future<Map<String, dynamic>> createDiary({
    required String subject,
    required List<String> descriptions,
  }) async {
    _isCreateLoading = true;
    notifyListeners();
    try {
      final result = await _diaryService.addDiaryEntry(
          subject: subject, description: descriptions);
      return result;
    } catch (e) {
      return {'success': false, 'message': 'Provider Error: $e'};
    } finally {
      _isCreateLoading = false;
      notifyListeners();
    }
  }

  // --- Tag List (Sharing) Logic ---

  Future<Map<String, dynamic>> getSharedUsers(String code) async {
    return await _diaryService.getSharedUsers(code: code);
  }

  Future<Map<String, dynamic>> getProjectUsers() async {
    return await _diaryService.getProjectUsers();
  }

  Future<Map<String, dynamic>> shareDiary({
    required String code,
    required List<Map<String, dynamic>> users,
  }) async {
    return await _diaryService.shareDiaryEntry(code: code, users: users);
  }

  Future<Map<String, dynamic>> removeSharedAccess(String shareCode) async {
    return await _diaryService.removeSharedAccess(shareCode: shareCode);
  }
}
