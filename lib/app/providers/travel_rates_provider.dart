import 'package:flutter/material.dart';
import '../services/daily_logs_service.dart';

class TravelRatesProvider with ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  List<dynamic> _rates = [];
  List<dynamic> _vehicles = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<dynamic> get rates => _rates;
  List<dynamic> get vehicles => _vehicles;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<Map<String, dynamic>> loadRates({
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
      final response = await _service.getTravelRates(
        isDeleted: isDeleted,
        startingRecord: startingRecord,
        noOfRecords: noOfRecords,
        keyword: keyword,
        column: column,
      );

      if (response['success']) {
        _rates = response['data'];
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

  Future<void> loadVehicles() async {
    try {
      final response = await _service.getVehiclesList();
      if (response['success']) {
        _vehicles = response['data'];
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error loading vehicles: $e");
    }
  }

  Future<Map<String, dynamic>> loadRateDetails(String code) async {
    try {
      final response = await _service.getTravelRateDetails(code);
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
