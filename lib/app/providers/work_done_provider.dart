import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';
import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:purta_i_net/constant.dart';

class WorkDoneProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  final ApiClient _apiClient = ApiClient();
  
  List<dynamic> _workDoneList = [];
  List<dynamic> get workDoneList => _workDoneList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  int _totalCount = 0;
  int get totalCount => _totalCount;

  Future<Map<String, dynamic>?> getPlanningWorkdoneDetails(String code) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _service.getPlanningWorkdoneDetails(code);

      if (result['success'] == true) {
        return result['data'];
      } else {
        _errorMessage = result['message'] ?? 'Failed to load details';
        return null;
      }
    } catch (e) {
      _errorMessage = 'Error loading details: $e';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadWorkDoneList(String code) async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _service.getPlanningWorkdone(code: code);

      if (result['success'] == true) {
        _workDoneList = result['data'] ?? [];
        _totalCount = int.tryParse(result['count'].toString()) ?? 0;
      } else {
        _errorMessage = result['message'] ?? 'Failed to load list';
      }
    } catch (e) {
      _errorMessage = 'Error loading data: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> savePlanningWorkdone({
    required String dailyLogCode,
    required String plannedDatetime,
    required String plannedForWork,
    required String completedDatetime,
    required String workCompletedText, // Noted as "Completed Work" in UI but might be a text field
    required bool isWorkCompleted,
  }) async {
    try {
      // Note: The user hasn't provided the save API yet, 
      // but usually it's add_planning_workdone or similar.
      // I'll wait for the user to provide the save API before implementing the full payload.
      // For now, I'll just keep the placeholder logic derived from the list API.
      
      final url = '${baseUrlWeb}salary_api/add_planning_workdone?format=json'; // Guessing the endpoint
      
      final payload = {
        "daily_log_code": dailyLogCode,
        "planned_datetime": plannedDatetime,
        "planned_for_work": plannedForWork,
        "completed_datetime": completedDatetime,
        "work_completed": workCompletedText,
        "is_work_completed": isWorkCompleted ? "1" : "0",
      };

      debugPrint("========== SAVE PLANNING WORKDONE ==========");
      // Placeholder for now as I only have the GET API
      // final response = await _apiClient.dio.post(url, data: payload, ...);
      
      // Since I don't have the save API yet, I'll return a message suggesting to wait or just return success if it's a mock.
      // Actually, I'll just implement the loading part and wait for the user to give me the save API.
      return "Save API not yet provided. Please provide the save endpoint.";
    } catch (e) {
      return 'Error: $e';
    }
  }
}
