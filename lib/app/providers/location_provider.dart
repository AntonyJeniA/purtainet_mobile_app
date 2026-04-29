import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';

class LocationProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  String _errorMessage = '';
  String get errorMessage => _errorMessage;
  
  LatLng? _startLocation;
  LatLng? get startLocation => _startLocation;
  
  LatLng? _endLocation;
  LatLng? get endLocation => _endLocation;
  
  Map<String, dynamic>? _rawLocationData;

  Future<void> fetchLocations(String logCode) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _service.getMapLocations(logCode);
      if (result['success'] == true) {
        _rawLocationData = result['data'];
        
        final data = result['data'];
        if (data != null) {
          final startLat = double.tryParse(data['att_start_lat']?.toString() ?? '');
          final startLng = double.tryParse(data['att_start_long']?.toString() ?? '');
          
          final endLat = double.tryParse(data['att_end_lat']?.toString() ?? '');
          final endLng = double.tryParse(data['att_end_long']?.toString() ?? '');

          if (startLat != null && startLng != null) {
            _startLocation = LatLng(startLat, startLng);
          }
          
          if (endLat != null && endLng != null) {
            _endLocation = LatLng(endLat, endLng);
          }
        }
      } else {
        _errorMessage = result['message'] ?? 'Failed to load locations';
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
