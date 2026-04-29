import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class TicketDetailsService {
  static final TicketDetailsService _instance =
      TicketDetailsService._internal();
  final ApiClient _apiClient = ApiClient();

  factory TicketDetailsService() => _instance;

  TicketDetailsService._internal();

  // Get ticket details by code
  Future<Map<String, dynamic>> getTicketDetails(String ticketCode) async {
    try {
      debugPrint("========== GET TICKET DETAILS ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/view_task_gallery?format=json");
      debugPrint("📦 Ticket Code: $ticketCode");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/view_task_gallery?format=json',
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
            final taskReport = content['Data']?['task_report'];

            if (taskReport != null) {
              debugPrint("✅ Ticket details loaded successfully");
              debugPrint("   Task Name: ${taskReport['task_name']}");
              debugPrint("   Company: ${taskReport['address_name']}");

              return {
                'success': true,
                'data': taskReport,
                'message': 'Ticket details loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response structure");
          return {
            'success': false,
            'message': 'Unexpected response format',
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load ticket details',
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
}
