import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';
import 'package:geolocator/geolocator.dart';

class AddDailyLogProvider with ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();

  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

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

  // Form State
  String? supervisorCode;
  List<String> employeeCodes = []; // Changed to list for multiple selection
  DateTime? startDate;
  DateTime? endDate;
  String? attendanceTypeCode;
  String attendancePortion = 'Full day';
  String? projectCode;
  String? worktypeCode;
  String? invertable;
  String? shiftCode;
  bool payOT = false;
  bool approve = false;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  AddDailyLogProvider() {
    startDate = DateTime.now();
    endDate = DateTime.now();
  }

  /// Initialize data for the new daily log form
  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getShiftDetails(),
        _service.getWorkTypes(),
        _service.getProjects(),
        _service.getEmployees(),
        _service.getAttendanceTypes(),
      ]);

      if (results[0]['success']) _shifts = results[0]['data'] ?? [];
      if (results[1]['success']) _workTypes = results[1]['data'] ?? [];
      if (results[2]['success']) _projects = results[2]['data'] ?? [];
      if (results[3]['success']) _employees = results[3]['data'] ?? [];
      if (results[4]['success']) _attendanceTypes = results[4]['data'] ?? [];

      // Set default shift (Regular)
      if (_shifts.isNotEmpty) {
        final regularShift = _shifts.firstWhere(
          (s) => s['shift_name'].toString().toLowerCase().contains('regular'),
          orElse: () => _shifts.first,
        );
        shiftCode = regularShift['code'];
      }

      // Set default attendance type to "Present"
      if (_attendanceTypes.isNotEmpty) {
        final presentType = _attendanceTypes.firstWhere(
          (a) => a['name'].toString().toLowerCase().contains('present'),
          orElse: () => _attendanceTypes.first,
        );
        attendanceTypeCode = presentType['code'];
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error loading master data: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Setters
  void setSupervisor(String? code) { supervisorCode = code; notifyListeners(); }
  void setEmployees(List<String> codes) { employeeCodes = codes; notifyListeners(); }
  void setStartDate(DateTime? date) { startDate = date; notifyListeners(); }
  void setEndDate(DateTime? date) { endDate = date; notifyListeners(); }
  void setAttendanceType(String? code) { attendanceTypeCode = code; notifyListeners(); }
  void setAttendancePortion(String value) { attendancePortion = value; notifyListeners(); }
  void setProject(String? code) { projectCode = code; notifyListeners(); }
  void setWorktype(String? code) { worktypeCode = code; notifyListeners(); }
  void setInvertable(String? value) { invertable = value; notifyListeners(); }
  void setShift(String? code) { shiftCode = code; notifyListeners(); }
  void setPayOT(bool value) { payOT = value; notifyListeners(); }
  void setApprove(bool value) { approve = value; notifyListeners(); }

  /// Save daily log
  Future<Map<String, dynamic>> save() async {
    // Validate required fields
    if (supervisorCode == null || supervisorCode!.isEmpty) {
      return {'success': false, 'message': 'Please select a supervisor'};
    }
    if (employeeCodes.isEmpty) {
      return {'success': false, 'message': 'Please select at least one employee'};
    }
    if (attendanceTypeCode == null || attendanceTypeCode!.isEmpty) {
      return {'success': false, 'message': 'Please select attendance type'};
    }
    if (projectCode == null || projectCode!.isEmpty) {
      return {'success': false, 'message': 'Please select a project'};
    }
    if (worktypeCode == null || worktypeCode!.isEmpty) {
      return {'success': false, 'message': 'Please select a worktype'};
    }
    if (shiftCode == null || shiftCode!.isEmpty) {
      return {'success': false, 'message': 'Please select a shift'};
    }

    try {
      // Get real location
      String locationStr = "0.0,0.0"; // Default fallback
      try {
        // Check if location service is enabled
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          return {'success': false, 'message': 'Location services are disabled. Please enable location.'};
        }

        // Check permission
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            return {'success': false, 'message': 'Location permissions are denied'};
          }
        }
        
        if (permission == LocationPermission.deniedForever) {
          return {'success': false, 'message': 'Location permissions are permanently denied'};
        }

        // Get current position
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        locationStr = "${position.latitude},${position.longitude}";
      } catch (e) {
        debugPrint("❌ Error getting location: $e");
        return {'success': false, 'message': 'Error getting location: $e'};
      }

      // Format dates
      final startDateTimeStr = startDate != null 
          ? '${startDate!.year}-${startDate!.month.toString().padLeft(2, '0')}-${startDate!.day.toString().padLeft(2, '0')} ${startDate!.hour.toString().padLeft(2, '0')}:${startDate!.minute.toString().padLeft(2, '0')}'
          : '';
      final endDateTimeStr = endDate != null
          ? '${endDate!.year}-${endDate!.month.toString().padLeft(2, '0')}-${endDate!.day.toString().padLeft(2, '0')} ${endDate!.hour.toString().padLeft(2, '0')}:${endDate!.minute.toString().padLeft(2, '0')}'
          : '';

      // Get employee details for the payload
      final employeesList = employeeCodes.map((code) {
        final selectedEmployee = _employees.firstWhere(
          (e) => e['code'] == code,
          orElse: () => {},
        );
        return {
          "code": code,
          "ledger_name": selectedEmployee['ledger_name'] ?? '',
          "emp_type": selectedEmployee['emp_type'] ?? '',
        };
      }).toList();

      // Get attendance type payable status
      final selectedAttType = _attendanceTypes.firstWhere(
        (a) => a['code'] == attendanceTypeCode,
        orElse: () => {},
      );
      final attPayable = selectedAttType['payable'] == 'y' ? '1' : '0';

      // Call the API
      final result = await _service.createDailyLog(
        supervisorCode: supervisorCode!,
        employees: employeesList,
        startDateTime: startDateTimeStr,
        endDateTime: endDateTimeStr,
        attendanceTypeCode: attendanceTypeCode!,
        attPayable: attPayable,
        payOvertime: payOT ? '1' : '0',
        attStartLoc: locationStr,
        attEndLoc: locationStr,
        approved: approve ? '1' : '0',
        invertable: invertable ?? '',
        projectCode: projectCode!,
        worktypeCode: worktypeCode!,
        shiftCode: shiftCode!,
      );

      return result;
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  void reset() {
    supervisorCode = null;
    employeeCodes = [];
    startDate = DateTime.now();
    endDate = DateTime.now();
    attendancePortion = 'Full day';
    projectCode = null;
    worktypeCode = null;
    invertable = null;
    
    // Reset to default shift
    if (_shifts.isNotEmpty) {
       final regularShift = _shifts.firstWhere(
          (s) => s['shift_name'].toString().toLowerCase().contains('regular'),
          orElse: () => _shifts.first,
        );
        shiftCode = regularShift['code'];
    }
    
    // Reset to default attendance type (Present)
    if (_attendanceTypes.isNotEmpty) {
      final presentType = _attendanceTypes.firstWhere(
        (a) => a['name'].toString().toLowerCase().contains('present'),
        orElse: () => _attendanceTypes.first,
      );
      attendanceTypeCode = presentType['code'];
    }
    
    payOT = false;
    approve = false;
    notifyListeners();
  }
}
