import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';
import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:purta_i_net/constant.dart';

class AdditionalLogProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  final ApiClient _apiClient = ApiClient(); // Direct client as fallback
  
  List<dynamic> _additionalLogs = [];
  List<dynamic> get additionalLogs => _additionalLogs;

  List<dynamic> _employees = []; 
  List<dynamic> get employees => _employees;

  bool _isSearchingContractors = false;
  bool get isSearchingContractors => _isSearchingContractors;
  
  List<dynamic> _searchResults = [];
  List<dynamic> get searchResults => _searchResults;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  Future<void> loadAdditionalLogs(String code) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final additionalResult = await _service.getDailyLogAdditional(code: code);

      if (additionalResult['success'] == true) {
        _additionalLogs = additionalResult['data'] ?? [];
      } else {
        _errorMessage = additionalResult['message'] ?? 'Failed to load list';
      }
    } catch (e) {
      _errorMessage = 'Error loading data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchContractors(String query) async {
    if (query.length < 2) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isSearchingContractors = true;
    notifyListeners();

    try {
      final result = await _service.getGlobalAddressSearch(query);
      if (result['success'] == true) {
        _searchResults = result['data'] ?? [];
      } else {
        _searchResults = [];
      }
    } catch (e) {
      print("Error searching: $e");
      _searchResults = [];
    } finally {
      _isSearchingContractors = false;
      notifyListeners();
    }
  }

  void clearSearchResults() {
    _searchResults = [];
    notifyListeners();
  }

  Future<String?> saveAdditionalLog({
    required String contractorName,
    required String contractorCode,
    required String remarks,
    required String dailyLogCode,
  }) async {
    try {
      final payload = {
        "project_contractor_name": contractorName,
        "project_contractor_code": contractorCode,
        "remarks": remarks,
        "daily_log_code": dailyLogCode
      };

      debugPrint("========== SAVE ADDITIONAL LOG ==========");
      final url = '${baseUrlWeb}dailylogs_api/add_daily_log_additional?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        
        // Handle PHP/SQL Text Errors
        if (data is String) {
          final lowerData = data.toLowerCase();
          if (lowerData.contains('error') || lowerData.contains('sql') || lowerData.contains('insert into')) {
            debugPrint("❌ Save failed with text error (MASKED UI): $data");
            return 'Unable to save details. A server error occurred.';
          }
        } 
        
        // Handle JSON Maps
        if (data is Map) {
           if (data['success'] == false) {
             return data['message']?.toString() ?? 'Failed to save';
           }
        }

        // Success
        loadAdditionalLogs(dailyLogCode);
        return null; // Null means success
      }
      
      return 'Server Error: ${response.statusCode}';
    } catch (e) {
      debugPrint("❌ Error saving log: $e");
      return 'Connection Error: $e';
    }
  }
}
