import 'package:flutter/material.dart';
import '../services/daily_logs_service.dart';
import '../services/attendance_service.dart';

class DailyLogsProvider with ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  final AttendanceService _attendanceService = AttendanceService();

  List<Map<String, dynamic>> _logs = [];
  bool _isLoading = false;
  int _totalCount = 0;
  String _errorMessage = '';

  // Filter Data (Options)
  List<Map<String, dynamic>> _supervisors = [];
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _workTypes = [];
  List<Map<String, dynamic>> _employees = [];

  // Current Filter State
  String? _selectedSupervisorCode;
  String? _selectedProjectCode;
  String? _selectedWorkTypeCode;
  String? _selectedEmployeeCode;
  DateTime? _selectedDate;
  int? _selectedMonth;
  int? _selectedYear;
  bool _showMyAndTaggedLogs = true;
  String _searchQuery = '';
  String _searchField = 'employee_name'; // Default search by employee name

  // Pagination
  int _currentPage = 1;
  int _itemsPerPage = 25;

  // Getters
  List<Map<String, dynamic>> get logs => _logs;
  bool get isLoading => _isLoading;
  int get totalCount => _totalCount;
  String get errorMessage => _errorMessage;
  int get currentPage => _currentPage;
  int get totalPages => (_totalCount / _itemsPerPage).ceil();

  List<Map<String, dynamic>> get supervisors => _supervisors;
  List<Map<String, dynamic>> get projects => _projects;
  List<Map<String, dynamic>> get workTypes => _workTypes;
  List<Map<String, dynamic>> get employees => _employees;

  String? get selectedSupervisorCode => _selectedSupervisorCode;
  String? get selectedProjectCode => _selectedProjectCode;
  String? get selectedWorkTypeCode => _selectedWorkTypeCode;
  String? get selectedEmployeeCode => _selectedEmployeeCode;
  DateTime? get selectedDate => _selectedDate;
  int? get selectedMonth => _selectedMonth;
  int? get selectedYear => _selectedYear;
  bool get showMyAndTaggedLogs => _showMyAndTaggedLogs;
  String get searchQuery => _searchQuery;
  String get searchField => _searchField;

  String _isDeleted = "no"; // "no" for Existing, "yes" for Removed
  String get isDeleted => _isDeleted;

  String _isApproved = "both"; // "yes", "no", "both"
  String get isApproved => _isApproved;

  String _logType = "all"; // "Vehicle", "Travel", "Attendance", "all"
  String get logType => _logType;

  bool _isListView = true;
  bool get isListView => _isListView;

  DailyLogsProvider() {
    _selectedDate = DateTime.now();
    _selectedMonth = _selectedDate!.month;
    _selectedYear = _selectedDate!.year;
  }

  // Setters with notification
  void setSupervisor(String? code) { _selectedSupervisorCode = code; notifyListeners(); }
  void setProject(String? code) { _selectedProjectCode = code; notifyListeners(); }
  void setWorkType(String? code) { _selectedWorkTypeCode = code; notifyListeners(); }
  void setEmployee(String? code) { _selectedEmployeeCode = code; notifyListeners(); }
  void setDate(DateTime? date) {
    _selectedDate = date;
    if (date != null) {
      _selectedMonth = date.month;
      _selectedYear = date.year;
    }
    notifyListeners();
  }
  void setMonth(int? month) { _selectedMonth = month; notifyListeners(); }
  void setYear(int? year) { _selectedYear = year; notifyListeners(); }
  void setShowMyAndTagged(bool value) { _showMyAndTaggedLogs = value; notifyListeners(); }
  void setSearchQuery(String query) { _searchQuery = query; _currentPage = 1; notifyListeners(); }
  void setSearchField(String field) { _searchField = field; notifyListeners(); }
  void setCurrentPage(int page) { _currentPage = page; notifyListeners(); }
  
  void setIsDeleted(String value) { _isDeleted = value; _currentPage = 1; notifyListeners(); }
  void setIsApproved(String value) { _isApproved = value; _currentPage = 1; notifyListeners(); }
  void setLogType(String value) { _logType = value; _currentPage = 1; notifyListeners(); }
  void setListView(bool value) { _isListView = value; notifyListeners(); }

  /// Load filter options (supervisors, projects, etc.)
  Future<void> loadFilterOptions() async {
    try {
      final results = await Future.wait([
        _attendanceService.getSupervisors(),
        _attendanceService.getProjects(),
        _attendanceService.getWorkTypes(),
        // Employee list is same as supervisors for now
      ]);

      if (results[0]['success']) _supervisors = List<Map<String, dynamic>>.from(results[0]['data'] ?? []);
      if (results[1]['success']) {
          final pData = results[1]['data'];
          if (pData is List) {
            _projects = List<Map<String, dynamic>>.from(pData);
          } else if (pData is Map && pData.containsKey('list')) {
            _projects = List<Map<String, dynamic>>.from(pData['list']);
          }
      }
      if (results[2]['success']) _workTypes = List<Map<String, dynamic>>.from(results[2]['data'] ?? []);
      
      _employees = _supervisors;

      notifyListeners();
    } catch (e) {
      debugPrint("Error loading filter options: $e");
    }
  }

  /// Fetch Daily Logs
  Future<void> fetchLogs({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
    }

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final startingRecord = (_currentPage - 1) * _itemsPerPage;
      
      // Build search payload for filters
      List<Map<String, dynamic>> searchPayload = [];
      
      if (_searchQuery.isNotEmpty) {
        searchPayload.add({
          "incolumn": _searchField,
          "keyword": _searchQuery,
          "matchingtype": "like",
        });
      }

      if (_selectedSupervisorCode != null) {
         searchPayload.add({"incolumn": "supervisor_code", "keyword": _selectedSupervisorCode, "matchingtype": "="});
      }
      if (_selectedProjectCode != null) {
         searchPayload.add({"incolumn": "project_code", "keyword": _selectedProjectCode, "matchingtype": "="});
      }
      if (_selectedWorkTypeCode != null) {
         searchPayload.add({"incolumn": "worktype_code", "keyword": _selectedWorkTypeCode, "matchingtype": "="});
      }
      if (_selectedEmployeeCode != null) {
         searchPayload.add({"incolumn": "employee_code", "keyword": _selectedEmployeeCode, "matchingtype": "="});
      }
      final requestDate = _selectedDate ?? DateTime.now();

      final result = await _service.getDailyLogs(
        startingRecord: startingRecord,
        noOfRecords: _itemsPerPage,
        date: requestDate,
        type: _isApproved == 'yes' ? '1' : '0', // 1 = approved, 0 = unapproved
        search: searchPayload,
      );

      if (result['success']) {
        final content = result['data'];
        
        // Structure from user: content -> Data -> list
        if (content['Data'] != null && content['Data']['list'] != null) {
          _logs = List<Map<String, dynamic>>.from(content['Data']['list']);
        } else if (content['list'] != null) {
          _logs = List<Map<String, dynamic>>.from(content['list']);
        } else {
          _logs = [];
        }

        // Handle the "No records found" structured content from your payload example
        if (content['Result'] == false) {
          _logs = [];
          _totalCount = 0;
          // Don't set errorMessage - let the UI handle empty state gracefully
        } else {
          // Count logic
          if (content['Count'] != null) {
            _totalCount = int.tryParse(content['Count'].toString()) ?? _logs.length;
          } else {
            _totalCount = _logs.length;
          }
        }
      } else {
        _errorMessage = result['message'];
        _logs = [];
        _totalCount = 0;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _logs = [];
      _totalCount = 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Remove a log
  Future<Map<String, dynamic>> removeLog(String code) async {
    try {
      final result = await _service.deleteDailyLog(code);
      if (result['success']) {
        fetchLogs(refresh: false); // Refresh current page
      }
      return result;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
