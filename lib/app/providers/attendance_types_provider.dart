import 'package:flutter/material.dart';
import '../services/daily_logs_service.dart';

class AttendanceTypesProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  List<dynamic> _types = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _totalCount = "0";

  List<dynamic> get types => _types;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get totalCount => _totalCount;

  Future<Map<String, dynamic>> loadAttendanceTypes({
    String isDeleted = "0",
    int startingRecord = 0,
    int noOfRecords = 25,
    String keyword = "",
    String column = "code",
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _service.getAttendanceTypesList(
        isDeleted: isDeleted,
        startingRecord: startingRecord,
        noOfRecords: noOfRecords,
        keyword: keyword,
        column: column,
      );

      if (response['success']) {
        _types = response['data'];
        _totalCount = response['count'];
        _isLoading = false;
        notifyListeners();
        return {'success': true};
      } else {
        _isLoading = false;
        _errorMessage = response['message'];
        notifyListeners();
        return {'success': false, 'message': _errorMessage};
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return {'success': false, 'message': _errorMessage};
    }
  }

  Future<Map<String, dynamic>> loadTypeDetails(String code) async {
    try {
      final response = await _service.getAttendanceTypeDetails(code);
      return response;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
