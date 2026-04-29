import 'package:flutter/material.dart';
import '../services/contact_service.dart';

class ContactProvider with ChangeNotifier {
  final ContactService _service = ContactService();

  List<dynamic> _contacts = [];
  bool _isLoading = false;
  int _totalCount = 0;
  String _errorMessage = '';

  // Filter State
  String _isDeleted = 'no';
  String _searchQuery = '';
  String _searchField = 'username'; // Default search field
  bool _isListView = true;

  // Pagination
  int _currentPage = 1;
  int _itemsPerPage = 25;
  
  List<dynamic> get contacts => _contacts;
  bool get isLoading => _isLoading;
  int get totalCount => _totalCount;
  String get errorMessage => _errorMessage;
  int get currentPage => _currentPage;
  int get totalPages => (_totalCount / _itemsPerPage).ceil();
  String get isDeleted => _isDeleted;
  String get searchQuery => _searchQuery;
  String get searchField => _searchField;
  bool get isListView => _isListView;

  void setIsDeleted(String value) {
    _isDeleted = value;
    _currentPage = 1;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _currentPage = 1;
    notifyListeners();
  }

  void setSearchField(String field) {
    _searchField = field;
    notifyListeners(); // Just update state, search usually waits for query input
  }

  void toggleView(bool value) {
    _isListView = value;
    notifyListeners();
  }

  void setCurrentPage(int page) {
    _currentPage = page;
    notifyListeners();
  }

  Future<void> fetchContacts({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _contacts = [];
    }

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final startingRecord = (_currentPage - 1) * _itemsPerPage;
      
      List<Map<String, dynamic>>? searchPayload;
      if (_searchQuery.isNotEmpty) {
        searchPayload = [
          {
            "incolumn": _searchField,
            "keyword": _searchQuery,
            "matchingtype": "like",
            "moreless": ""
          }
        ];
      }

      // Handle 'all' case by potentially passing empty or specific string if backend supports it
      // Assuming 'all' is passed as is, or maybe we shouldn't send is_deleted if all?
      // For now passing it as is.
      final result = await _service.getContacts(
        startingRecord: startingRecord,
        noOfRecords: _itemsPerPage,
        isDeleted: _isDeleted,
        search: searchPayload,
      );

      if (result['success']) {
        final content = result['data'];
        final newContacts = content['Content'] ?? [];
        
        // Parse total count
        if (content['totalcounts'] != null) {
          _totalCount = int.tryParse(content['totalcounts'].toString()) ?? 0;
        }

        if (refresh || _contacts.isEmpty) {
             _contacts = List.from(newContacts);
        } else {
             _contacts = List.from(newContacts);
        }

        // Sort A-Z by name automatically
        _contacts.sort((a, b) {
          String nameA = (a['username'] ?? a['name'] ?? '').toString().toLowerCase();
          String nameB = (b['username'] ?? b['name'] ?? '').toString().toLowerCase();
          return nameA.compareTo(nameB);
        });

        debugPrint("📋 List Updated: Found ${_contacts.length} contacts.");
        if (_contacts.isNotEmpty) {
           debugPrint("🔖 First contact in sorted list: ${_contacts.first['username'] ?? _contacts.first['name']}");
        }
      } else {
        _errorMessage = result['message'];
        _contacts = [];
      }
    } catch (e) {
      _errorMessage = e.toString();
      _contacts = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _isCreateLoading = false;
  bool get isCreateLoading => _isCreateLoading;

  Future<Map<String, dynamic>> createContact({
    required String name,
    required String phoneNo,
    required String email,
  }) async {
    _isCreateLoading = true;
    notifyListeners();

    try {
      final result = await _service.createContact(
        name: name, 
        phoneNo: phoneNo, 
        email: email
      );

      return result;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
      _isCreateLoading = false;
      notifyListeners();
    }
  }

  bool _isDetailLoading = false;
  bool get isDetailLoading => _isDetailLoading;

  Future<Map<String, dynamic>> fetchContactDetails(String id) async {
    _isDetailLoading = true;
    notifyListeners();
    try {
      return await _service.getContactById(id);
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  bool _isUpdateLoading = false;
  bool get isUpdateLoading => _isUpdateLoading;

  Future<Map<String, dynamic>> updateContact({
    required String contactId,
    required String username,
    required String phoneNo,
    required String email,
  }) async {
    _isUpdateLoading = true;
    notifyListeners();

    try {
      final result = await _service.updateContact(
        contactId: contactId,
        username: username,
        phoneNo: phoneNo,
        email: email,
      );

      return result;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      _isUpdateLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> removeContact(String code) async {
    try {
      final result = await _service.deleteContact(code);
      return result;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> importMultipleContacts(List<Map<String, dynamic>> contacts) async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _service.bulkCreateContacts(contacts);
      return result;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
