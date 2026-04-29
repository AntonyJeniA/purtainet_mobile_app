import 'dart:convert';
import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class ElapseService {
  static final ElapseService _instance = ElapseService._internal();
  final ApiClient _apiClient = ApiClient();

  factory ElapseService() => _instance;

  ElapseService._internal();

  // Get current project users list
  Future<Map<String, dynamic>> getCurrentProjectUsers() async {
    try {
      debugPrint("========== GET CURRENT PROJECT USERS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json',
        data: {},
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
            final users = content['ResultData'] as List?;

            debugPrint("✅ Loaded ${users?.length ?? 0} users");

            return {
              'success': true,
              'users': users ?? [],
              'message': content['Message'] ?? 'Users loaded successfully',
            };
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': content['Message'] ?? 'Failed to load users',
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load users',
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

  // Get elapse report for a user and date
  Future<Map<String, dynamic>> getElapseReport({
    required String userId,
    required DateTime date,
  }) async {
    try {
      debugPrint("========== GET ELAPSE REPORT API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}user_reports_api/view_elapse_report?format=json");
      debugPrint("📤 User ID: $userId");
      debugPrint("📤 Date: ${date.toIso8601String()}");

      final payload = {
        'date': date.toIso8601String(),
        'user_id': userId,
      };

      debugPrint("📦 Payload: ${jsonEncode(payload)}");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}user_reports_api/view_elapse_report?format=json',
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

        // Check if response is HTML (error page)
        if (data is String && data.contains('You have an error in your SQL syntax')) {
          debugPrint("❌ SQL Error in API response");
          return {
            'success': false,
            'message': 'Invalid user ID or database error. Please try selecting a different user.',
          };
        }

        if (data is Map && data['success'] == true) {
          final content = data['content'];

          if (content is Map && content['Result'] == true) {
            final reportData = content['Data'];

            debugPrint("✅ Elapse report loaded successfully");

            return {
              'success': true,
              'data': reportData,
              'message': content['Message'] ?? 'Report loaded successfully',
            };
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': content['Message'] ?? 'Failed to load report',
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load report',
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
