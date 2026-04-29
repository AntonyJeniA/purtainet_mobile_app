import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';

class ViewDailyLogProvider with ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();

  // Loading states
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Error handling
  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  // Daily log details
  Map<String, dynamic>? _logDetails;
  Map<String, dynamic>? get logDetails => _logDetails;

  // Master data
  List<dynamic> _shifts = [];
  List<dynamic> _workTypes = [];
  List<dynamic> _projects = [];
  List<dynamic> _employees = [];
  List<dynamic> _attendanceTypes = [];

  List<dynamic> get shifts => _shifts;
  List<dynamic> get workTypes => _workTypes;
  List<dynamic> get projects => _projects;
  List<dynamic> get employees => _employees;
  List<dynamic> get attendanceTypes => _attendanceTypes;

  /// Load all data for viewing a daily log
  Future<void> loadDailyLogView(String code) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      // Call all 6 APIs in parallel for better performance
      final results = await Future.wait([
        _service.getDailyLogByCode(code),
        _service.getShiftDetails(),
        _service.getWorkTypes(),
        _service.getProjects(),
        _service.getEmployees(),
        _service.getAttendanceTypes(),
      ]);

      // Process results
      final logResult = results[0];
      final shiftsResult = results[1];
      final workTypesResult = results[2];
      final projectsResult = results[3];
      final employeesResult = results[4];
      final attendanceTypesResult = results[5];

      // Check if main log data loaded successfully
      if (logResult['success'] == true) {
        _logDetails = logResult['data'];
      } else {
        _errorMessage = logResult['message'] ?? 'Failed to load log details';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Load master data (these are optional, so we don't fail if they error)
      if (shiftsResult['success'] == true) {
        _shifts = shiftsResult['data'] ?? [];
      }
      if (workTypesResult['success'] == true) {
        _workTypes = workTypesResult['data'] ?? [];
      }
      if (projectsResult['success'] == true) {
        _projects = projectsResult['data'] ?? [];
      }
      if (employeesResult['success'] == true) {
        _employees = employeesResult['data'] ?? [];
      }
      if (attendanceTypesResult['success'] == true) {
        _attendanceTypes = attendanceTypesResult['data'] ?? [];
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error loading data: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get shift name by code
  String getShiftName(String? code) {
    if (code == null || code.isEmpty) return 'N/A';
    try {
      final shift = _shifts.firstWhere(
        (s) => s['code'] == code,
        orElse: () => null,
      );
      return shift?['shift_name'] ?? code;
    } catch (e) {
      return code;
    }
  }

  /// Get work type name by code
  String getWorkTypeName(String? code) {
    if (code == null || code.isEmpty) return 'N/A';
    try {
      final workType = _workTypes.firstWhere(
        (w) => w['code'] == code,
        orElse: () => null,
      );
      return workType?['shortnature_work'] ?? code;
    } catch (e) {
      return code;
    }
  }

  /// Get project name by code
  String getProjectName(String? code) {
    if (code == null || code.isEmpty) return 'N/A';
    try {
      final project = _projects.firstWhere(
        (p) => p['code'] == code,
        orElse: () => null,
      );
      return project?['name'] ?? code;
    } catch (e) {
      return code;
    }
  }

  /// Get employee name by code
  String getEmployeeName(String? code) {
    if (code == null || code.isEmpty) return 'N/A';
    try {
      final employee = _employees.firstWhere(
        (e) => e['code'] == code,
        orElse: () => null,
      );
      return employee?['ledger_name'] ?? code;
    } catch (e) {
      return code;
    }
  }

  /// Get attendance type name by code
  String getAttendanceTypeName(String? code) {
    if (code == null || code.isEmpty) return 'N/A';
    try {
      final attendanceType = _attendanceTypes.firstWhere(
        (a) => a['code'] == code,
        orElse: () => null,
      );
      return attendanceType?['name'] ?? code;
    } catch (e) {
      return code;
    }
  }

  /// Clear all data
  void clear() {
    _logDetails = null;
    _shifts = [];
    _workTypes = [];
    _projects = [];
    _employees = [];
    _attendanceTypes = [];
    _errorMessage = '';
    _isLoading = false;
    notifyListeners();
  }
}
