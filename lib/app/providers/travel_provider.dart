import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';

class TravelProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  List<Map<String, dynamic>> _travelList = [];
  List<Map<String, dynamic>> _vehicleTypes = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Map<String, dynamic>> get travelList => _travelList;
  List<Map<String, dynamic>> get vehicleTypes => _vehicleTypes;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadVehicleTypes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _service.getVehicleTypes();
    if (result['success']) {
      _vehicleTypes = List<Map<String, dynamic>>.from(result['data']);
    } else {
      _errorMessage = result['message'];
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> loadTravelList(String code) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _service.getTravelLists(code: code);
    if (result['success']) {
      _travelList = List<Map<String, dynamic>>.from(result['data']);
      _isLoading = false;
      notifyListeners();
      return {'success': true, 'message': 'Loaded successfully'};
    } else {
      _travelList = [];
      _errorMessage = result['message'];
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': _errorMessage};
    }
  }

  Future<Map<String, dynamic>> saveTravel({
    required String dailyLogCode,
    required String vehicleTypeCode,
    required String purpose,
    required String claimedDistance,
    required String approvedDistance,
  }) async {
    _isLoading = true;
    notifyListeners();

    final result = await _service.saveTravel(
      dailyLogCode: dailyLogCode,
      vehicleTypeCode: vehicleTypeCode,
      purpose: purpose,
      claimedDistance: claimedDistance,
      approvedDistance: approvedDistance,
    );

    _isLoading = false;
    notifyListeners();

    return result;
  }
}
