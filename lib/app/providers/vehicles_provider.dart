import 'package:flutter/material.dart';
import '../services/daily_logs_service.dart';

class VehiclesProvider with ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  List<dynamic> _vehicles = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> get vehicles => _vehicles;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<Map<String, dynamic>> loadVehicles({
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
      // Re-using or slightly modifying getVehicleTypes from service
      // In this case, I'll use the specific payload provided by user
      final response = await _service.getVehicleTypesFiltered(
        isDeleted: isDeleted,
        startingRecord: startingRecord,
        noOfRecords: noOfRecords,
        keyword: keyword,
        column: column,
      );

      if (response['success']) {
        _vehicles = response['data'];
      } else {
        _errorMessage = response['message'];
      }
      return response;
    } catch (e) {
      _errorMessage = e.toString();
      return {'success': false, 'message': e.toString()};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> loadVehicleDetails(String code) async {
    try {
      final response = await _service.getVehicleTypeDetails(code);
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
