// lib/app/services/notification_api_service.dart

import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class NotificationApiService {
  static final NotificationApiService _instance = NotificationApiService._internal();
  final ApiClient _apiClient = ApiClient();

  factory NotificationApiService() => _instance;

  NotificationApiService._internal();

  /// Fetch Notifications
  /// Endpoint: notification_api/get_list_notifications?format=json
  Future<Map<String, dynamic>> fetchNotifications() async {
    try {
      debugPrint("========== FETCH NOTIFICATIONS API CALL ==========");
      final url = '${baseUrlWeb}notification_api/get_list_notifications?format=json';
      
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: {}");

      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      // debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        final content = response.data['content'];
        if (content != null && content['Result'] == true) {
          return {
            'success': true,
            'list': content['Data']['list'] ?? [],
            'unreadCount': content['Data']['unread_notifications'] ?? '0',
          };
        }
      }
      
      return {
        'success': false,
        'message': 'Failed to fetch notifications',
        'list': [],
      };
    } catch (e) {
      debugPrint("❌ Error fetching notifications: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'list': [],
      };
    }
  }
}
