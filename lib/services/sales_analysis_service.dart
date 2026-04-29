import 'package:purta_i_net/auth_service.dart';
import 'package:purta_i_net/app/core/app_config/app_config.dart';
import 'package:purta_i_net/services/api_client.dart'; // Import ApiClient
import 'package:dio/dio.dart'; // Import Dio
import 'package:flutter/material.dart';
import 'package:purta_i_net/tokenstorage.dart';

class SalesAnalysisService {
  final String _viewSettingsUrl = '${AppConfig.baseUrl}/profiles_api/get_view_settings?format=json';
  final String _listUrl = '${AppConfig.baseUrl}/bd_api/get_lists_K_sales_summary?format=json';
  final String _saveSettingsUrl = '${AppConfig.baseUrl}/profiles_api/save_view_settings?format=json';
  final NewAuthService _authService = NewAuthService();
  final ApiClient _apiClient = ApiClient(); // Use shared ApiClient

  Future<String> _getPKey() async {
    try {
      final cookies = await _apiClient.getCookies(Uri.parse(AppConfig.baseUrl));
      for (final cookie in cookies) {
        if (cookie.name == 'pkey') {
          // Decode if necessary (e.g. %3D%3D -> ==)
          String val = cookie.value;
          if (val.contains('%')) {
             try {
               val = Uri.decodeComponent(val);
             } catch (_) {}
          }
          return val;
        }
      }
    } catch (e) {
      debugPrint("Error fetching pkey cookie: $e");
    }
    // Fallback to authKey if pkey not found (though prone to failure for profile APIs)
    return await TokenStorage().getAuthKey() ?? '';
  }

  Future<Map<String, dynamic>> getViewSettings() async {
    try {
      // Use helper to get standard auth headers
      final Map<String, String> headers = await _authService.getAuthHeaders();
      final userId = await TokenStorage().getUserId() ?? '';
      
      // Use pkey for QgSDBZ as required by profile API
      final pKey = await _getPKey();

       final payload = {
        "user_id": userId,
        "QgSDBZ": pKey,
        "view_code": "M4ETBu"
      };

      debugPrint("========== GET VIEW SETTINGS API CALL ==========");
      debugPrint("📍 URL: $_viewSettingsUrl");
      debugPrint("📤 Headers: $headers");
      debugPrint("📦 Payload: $payload");

      // Use ApiClient (Dio) instead of http
      final response = await _apiClient.dio.post(
        _viewSettingsUrl,
        data: payload, // Dio handles JSON encoding automatically with proper contentType
        options: Options(
          headers: headers,
          contentType: Headers.jsonContentType,
          followRedirects: false, // Don't follow 302s
          validateStatus: (status) => status! < 500, // Accept all status codes < 500 for manual handling
        ),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        if (response.data is Map<String, dynamic>) {
            return response.data;
        } else {
             // Handle case where data might be string (not expected for 200 OK JSON api)
             return {'success': false, 'message': 'Invalid response format'}; 
        }
      } else if (response.statusCode == 302) {
         throw Exception('Session expired (Redirect 302). Please re-login.');
      } else {
        throw Exception('Failed to load view settings: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("❌ Get View Settings Error: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getSalesList({
    required int startingRecord,
    required int noOfRecords,
    required String column,
    List<dynamic>? status,
    String? key,
  }) async {
    try {
      final Map<String, String> headers = await _authService.getAuthHeaders();
      
      final payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "statue": status ?? [],
        "key": key ?? "",
        "column": column
      };

      debugPrint("========== GET SALES LIST API CALL ==========");
      debugPrint("📍 URL: $_listUrl");
      debugPrint("📤 Headers: $headers");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        _listUrl,
        data: payload,
        options: Options(
          headers: headers,
          contentType: Headers.jsonContentType,
          followRedirects: false,
          validateStatus: (status) => status! < 500,
        ),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      // Avoid printing huge lists in full, maybe summarize
      debugPrint("📥 Response Data (Summary): ${response.statusCode == 200 ? 'Success' : response.data}");

      if (response.statusCode == 200) {
         if (response.data is Map<String, dynamic>) {
            return response.data;
        } else {
             return {'success': false, 'message': 'Invalid response format'}; 
        }
      } else if (response.statusCode == 302) {
         throw Exception('Session expired (Redirect 302). Please re-login.');
      } else {
         throw Exception('Failed to load list: ${response.statusCode}');
      }

    } catch (e) {
        debugPrint("❌ Get Sales List Error: $e");
        return {'success': false, 'message': e.toString()};
    }
  }

   Future<Map<String, dynamic>> saveViewSettings({
    required Map<String, dynamic> viewData,
  }) async {
     try {
      final Map<String, String> headers = await _authService.getAuthHeaders();
      final userId = await TokenStorage().getUserId() ?? '';
      
      // Use pkey for QgSDBZ
      final pKey = await _getPKey();

      final payload = {
        "user_id": userId,
        "QgSDBZ": pKey,
        "view_data": viewData
      };

      debugPrint("========== SAVE VIEW SETTINGS API CALL ==========");
      debugPrint("📍 URL: $_saveSettingsUrl");
      debugPrint("📤 Headers: $headers");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        _saveSettingsUrl,
        data: payload,
        options: Options(
          headers: headers,
          contentType: Headers.jsonContentType,
          followRedirects: false,
          validateStatus: (status) => status! < 500,
        ),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        if (response.data is Map<String, dynamic>) {
            return response.data;
        } else {
             return {'success': false, 'message': 'Invalid response format'}; 
        }
      } else if (response.statusCode == 302) {
         throw Exception('Session expired (Redirect 302). Please re-login.');
      } else {
        throw Exception('Failed to save settings: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint("❌ Save View Settings Error: $e");
      return {'success': false, 'message': e.toString()};
    }
  }
}
