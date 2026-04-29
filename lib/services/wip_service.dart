import 'package:dio/dio.dart';
import 'api_client.dart';

class WipService {
  final ApiClient _apiClient = ApiClient();

  /// Fetch WIP form data (status, stages, users)
  Future<Map<String, dynamic>> getWipFormData(String taskCode) async {
    try {
      final response = await _apiClient.dio.post(
        'https://purtainet.com/tasks_api/wip?format=json',
        data: {'code': taskCode},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['content']['Content'];
      } else {
        throw Exception('Failed to load WIP form data');
      }
    } on DioException catch (e) {
      throw Exception('Error loading WIP form: ${e.message}');
    }
  }

  /// Save WIP update
  Future<Map<String, dynamic>> saveWip({
    required String taskCode,
    required String statusId,
    required String stageId,
    required String content,
    required String reportingId,
    String currentLoc = '',
    List<dynamic> files = const [],
    int sendMail = 0,
  }) async {
    try {
      final response = await _apiClient.dio.post(
        'https://purtainet.com/tasks_api/wip_save?format=json',
        data: {
          'task_code': taskCode,
          'status_id': statusId,
          'stage_id': stageId,
          'content': content,
          'reporting_id': reportingId,
          'current_loc': currentLoc,
          'files': files,
          'send_mail': sendMail,
        },
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return response.data['content'];
      } else {
        throw Exception('Failed to save WIP');
      }
    } on DioException catch (e) {
      throw Exception('Error saving WIP: ${e.message}');
    }
  }
}
