// lib/allreminderfunctions.dart

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/endpoint.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/auth_interceptor.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import 'package:purta_i_net/app/models/reminder_type_model.dart';
import 'package:purta_i_net/app/models/user_list_model.dart';
import 'dart:convert';
import 'dart:math' as math;

class ReminderService {
  static final ReminderService _instance = ReminderService._internal();
  final Dio _dio = Dio();
  bool _isInterceptorAdded = false;

  factory ReminderService() => _instance;

  ReminderService._internal() {
    // Configure Dio with base options
    _dio.options.validateStatus = (status) {
      // Accept all status codes to handle them in interceptors
      return status != null && status < 500;
    };
    _dio.options.followRedirects = false;
    
    _dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      error: true,
      logPrint: (obj) => debugPrint(obj.toString()),
    ));
    // Note: AuthInterceptor is added in setContext method
  }

  // Method to set context for the interceptor when needed
  void setContext(BuildContext context) {
    // Only add interceptor once
    if (!_isInterceptorAdded) {
      _dio.interceptors.add(AuthInterceptor(context: context));
      _isInterceptorAdded = true;
      debugPrint('ReminderService: Added AuthInterceptor');
    }
  }

  Future<List<ReminderDetailsModel>> getReminders() async {
    debugPrint('🔍 getReminders() called');
    final String url = '$baseUrl$getRemindersByUserApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      debugPrint('❌ Authentication tokens are missing.');
      throw Exception('Authentication tokens are missing.');
    }
    
    debugPrint('📡 Making API call to: $url');
    debugPrint('🔐 JWT Token: ${jwtToken.substring(0, math.min(jwtToken.length, 10))}...');
    debugPrint('🔐 Project Auth Key: ${projectAuthKey.substring(0, math.min(projectAuthKey.length, 10))}...');

    try {
      final response = await _dio.get(url,
        options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json',
          },
        ),
      );
      debugPrint('📊 Response Status Code: ${response.statusCode}');
      debugPrint('📊 Response Data: ${response.data}');
      
      if (response.statusCode == 200 && response.data['status'] == 'success') {
        debugPrint("✅ Reminder API Response: ${response.data}");
        final reminderListResponse = ReminderListResponse.fromJson(response.data);
        debugPrint("✅ Parsed ${reminderListResponse.data.length} reminders");
        return reminderListResponse.data;
      } else {
        debugPrint('❌ Failed to load reminders. Status Code: ${response.statusCode}');
        throw Exception('Failed to load reminders. Server message: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      debugPrint(" Dio Error Response: ${e.response?.data}");
      debugPrint(" Dio Error Message: ${e.message}");
      debugPrint(" Dio Error Type: ${e.type}");
      
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return an empty list instead of throwing an error
        return [];
      }
      
      throw Exception('Network error while fetching reminders: ${e.message}');
    }
  }

  Future<List<ReminderType>> getReminderTypes() async {
    final String url = '$baseUrl$getReminderTypesApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }
    try {
      final response = await _dio.get(url,
        options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json',
          },
        ),
      );
      if (response.statusCode == 200) {
        debugPrint("Reminder Types API Response: ${response.data}");
        final reminderResponse = ReminderTypeResponse.fromJson(response.data);
        debugPrint("Parsed ${reminderResponse.data.length} reminder types: ${reminderResponse.data.map((t) => '${t.code}:${t.name}').toList()}");
        return reminderResponse.data;
      } else {
        throw Exception('Failed to load reminder types. Status Code: ${response.statusCode}');
      }
    } on DioException catch (e) {
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return an empty list instead of throwing an error
        return [];
      }
      
      throw Exception('Network error while fetching reminder types: ${e.message}');
    }
  }

  Future<List<ReminderUser>> searchUsers(String searchKey) async {
    final String url = '$baseUrl$getUsersListApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }
    try {
      final response = await _dio.post(url,
        data: {'key': searchKey},
        options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json',
          },
        ),
      );
      if (response.statusCode == 200) {
        final userListResponse = UserListResponse.fromJson(response.data);
        return userListResponse.data;
      } else {
        throw Exception('Failed to load users. Status Code: ${response.statusCode}');
      }
    } on DioException catch (e) {
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return an empty list instead of throwing an error
        return [];
      }
      
      throw Exception('Network error while searching users: ${e.message}');
    }
  }

  Future<bool> addReminder({
    required String reminderTypeCode,
    required String reminderForCode,
    required String title,
    required String description,
    required DateTime fromDate,
    required DateTime? toDate,
    required DateTime nextReminderDate,
    required TimeOfDay reminderTime,
    required int remindMeOn,
    // Add new parameters
    required bool isSmsNotify,
    required bool isEmailNotify,
    required bool isWebNotify,
  }) async {
    final String url = '$baseUrl$addReminderApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }

    final String formattedFromDate = DateFormat('yyyy-MM-dd').format(fromDate);
    final String formattedToDate = toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : formattedFromDate;
    final String formattedNextReminderDate = DateFormat('yyyy-MM-dd').format(nextReminderDate);
    final String formattedTime = DateFormat('hh:mm a', 'en_US').format(DateTime(2000, 1, 1, reminderTime.hour, reminderTime.minute));

    // Split the comma-separated string into an array
    final List<String> reminderForCodes = reminderForCode.split(',').map((s) => s.trim()).toList();
    
    final Map<String, dynamic> payload = {
      "reminder_type": reminderTypeCode,
      "reminder_for_codes": reminderForCodes,
      "title_name": title,
      "description": description,
      "from_date": formattedFromDate,
      "to_date": formattedToDate,
      "next_reminder_date": formattedNextReminderDate,
      "reminder_time": formattedTime,
      "remind_me_on": remindMeOn,
      // Add new fields to payload
      "is_sms_notify": isSmsNotify,
      "is_email_notify": isEmailNotify,
      "is_web_notify": isWebNotify,
    };

    try {
      final response = await _dio.post(url, data: payload, options: Options(headers: {'JWTAuth': 'Bearer $jwtToken', 'ProjectAuth': 'Bearer $projectAuthKey', 'Content-Type': 'application/json'}));
      if (response.statusCode == 200 && response.data['status'] == 'success') {
        return true;
      } else {
        throw Exception('Failed to add reminder. Server message: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return false instead of throwing an error
        return false;
      }
      
      throw Exception('Network error while adding reminder: ${e.message}');
    }
  }

  Future<bool> editReminder({
    required int id,
    required String reminderTypeCode,
    required String reminderForCode,
    required String title,
    required String description,
    required DateTime fromDate,
    required DateTime? toDate,
    required DateTime nextReminderDate,
    required TimeOfDay reminderTime,
    required int remindMeOn,
    // Add new parameters
    required bool isSmsNotify,
    required bool isEmailNotify,
    required bool isWebNotify,
  }) async {
    final String url = '$baseUrl$editReminderApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }

    final String formattedFromDate = DateFormat('yyyy-MM-dd').format(fromDate);
    final String formattedToDate = toDate != null ? DateFormat('yyyy-MM-dd').format(toDate) : formattedFromDate;
    final String formattedNextReminderDate = DateFormat('yyyy-MM-dd').format(nextReminderDate);
    final String formattedTime = DateFormat('hh:mm a', 'en_US').format(DateTime(2000, 1, 1, reminderTime.hour, reminderTime.minute));

    // Split the comma-separated string into an array
    final List<String> reminderForCodes = reminderForCode.split(',').map((s) => s.trim()).toList();
    
    final Map<String, dynamic> payload = {
      "id": id,
      "reminder_type": reminderTypeCode,
      "reminder_for_type": "USER",
      "reminder_for_codes": reminderForCodes,
      "title_name": title,
      "description": description,
      "from_date": formattedFromDate,
      "to_date": formattedToDate,
      "next_reminder_date": formattedNextReminderDate,
      "reminder_time": formattedTime,
      "remind_me_on": remindMeOn,
      // Add new fields to payload
      "is_sms_notify": isSmsNotify,
      "is_email_notify": isEmailNotify,
      "is_web_notify": isWebNotify,
      "is_deleted": false,
    };

    try {
      final response = await _dio.put(url, data: payload, options: Options(headers: {'JWTAuth': 'Bearer $jwtToken', 'ProjectAuth': 'Bearer $projectAuthKey', 'Content-Type': 'application/json'}));
      if (response.statusCode == 200 && response.data['status'] == 'success') {
        return true;
      } else {
        throw Exception('Failed to edit reminder. Server message: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return false instead of throwing an error
        return false;
      }
      
      throw Exception('Network error while editing reminder: ${e.message}');
    }
  }

  Future<bool> deleteReminder(int id) async {
    final String url = '$baseUrl$deleteReminderApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }

    final Map<String, dynamic> payload = {
      "id": id,
      "is_deleted": true,
    };

    try {
      final response = await _dio.delete(url,
        data: payload,
        options: Options(headers: {
          'JWTAuth': 'Bearer $jwtToken',
          'ProjectAuth': 'Bearer $projectAuthKey',
          'Content-Type': 'application/json',
        }),
      );
      if (response.statusCode == 200 && response.data['status'] == 'success') {
        return true;
      } else {
        throw Exception('Failed to delete reminder. Server message: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      // Handle 401 errors specifically
      if (e.response?.statusCode == 401) {
        // Don't throw an error here as it should be handled by the AuthInterceptor
        debugPrint('401 Unauthorized error - should be handled by AuthInterceptor');
        // Return false instead of throwing an error
        return false;
      }
      
      throw Exception('Network error while deleting reminder: ${e.message}');
    }
  }
}