import 'dart:convert';
import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class WipService {
  static final WipService _instance = WipService._internal();
  final ApiClient _apiClient = ApiClient();

  factory WipService() => _instance;

  WipService._internal();

  // Get WIP data for a ticket
  Future<Map<String, dynamic>> getWipData(String ticketCode) async {
    try {
      debugPrint("========== GET WIP DATA API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/wip?format=json");
      debugPrint("📤 Ticket Code: $ticketCode");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/wip?format=json',
        data: {
          'code': ticketCode,
        },
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      debugPrint("📥 Response Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = response.data;

        if (data is Map && data['success'] == true) {
          final content = data['content'];

          if (content is Map && content['Result'] == true) {
            final wipContent = content['Content'];

            if (wipContent != null) {
              debugPrint("✅ Loaded WIP data successfully");
              debugPrint("   Default Status: ${wipContent['default_status']}");
              debugPrint("   Default Stage: ${wipContent['default_stages']}");
              debugPrint(
                  "   Status count: ${wipContent['status']?.length ?? 0}");
              debugPrint(
                  "   Stages count: ${wipContent['stages']?.length ?? 0}");
              debugPrint(
                  "   Users count: ${wipContent['user_list']?.length ?? 0}");

              return {
                'success': true,
                'data': wipContent,
                'message': content['Message'] ?? 'WIP data loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load WIP data',
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
      };
    }
  }

  // Save WIP data
  Future<Map<String, dynamic>> saveWip({
    required String taskCode,
    required String statusId,
    required String stageId,
    required String content,
    required String reportingId,
    String currentLoc = "",
    List<dynamic> files = const [],
    int sendMail = 0,
  }) async {
    try {
      debugPrint("========== SAVE WIP API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/wip_save?format=json");
      debugPrint("📤 Task Code: $taskCode");
      debugPrint("📤 Status ID: $statusId");
      debugPrint("📤 Stage ID: $stageId");
      debugPrint("📤 Content: $content");
      debugPrint("📤 Reporting ID: $reportingId");

      // Prepare the payload - match the exact format from web version
      final Map<String, dynamic> payload = {
        'task_code': taskCode,
        'status_id': statusId,
        'stage_id': stageId,
        'content': content,
        'reporting_id': reportingId,
        'send_mail': sendMail,
        'files': files,
        'current_loc': currentLoc,
      };

      debugPrint("📦 Full Payload: $payload");
      debugPrint("📦 Payload JSON: ${jsonEncode(payload)}");

      // Send as JSON - this is what the web version actually does
      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/wip_save?format=json',
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      debugPrint("📥 Response Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = response.data;

        if (data is Map && data['success'] == true) {
          final content = data['content'];

          if (content is Map && content['Result'] == true) {
            debugPrint("✅ WIP saved successfully");
            debugPrint("   Message: ${content['Message']}");

            return {
              'success': true,
              'data': content['ResultData'],
              'message': content['Message'] ?? 'WIP saved successfully',
            };
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': content['Message'] ?? 'Failed to save WIP',
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to save WIP',
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
      };
    }
  }

  // Get All WIP Lists (Activities)
  // Endpoint: tasks_api/get_wip_lists?format=json
  Future<Map<String, dynamic>> getWipLists() async {
    try {
      debugPrint("========== GET WIP LISTS API CALL ==========");
      final url = '${baseUrlWeb}tasks_api/get_wip_lists?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        final content = response.data['content'];
        if (content != null && content['Result'] == true) {
          return {
            'success': true,
            'list': content['Data']['list'] ?? [],
            'total': content['TotalCount'] ?? 0,
          };
        }
      }
      
      return {
        'success': false,
        'message': 'Failed to fetch WIP lists',
        'list': [],
      };
    } catch (e) {
      debugPrint("❌ Error fetching WIP lists: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'list': [],
      };
    }
  }
}
