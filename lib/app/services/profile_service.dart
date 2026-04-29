import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  final ApiClient _apiClient = ApiClient();

  factory ProfileService() => _instance;

  ProfileService._internal();

  /// Get Profile Picture and Details
  /// Endpoint: profiles_api/get_profile_pic?format=json
  Future<Map<String, dynamic>> getProfilePic() async {
    try {
      debugPrint("========== GET PROFILE PIC API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/get_profile_pic?format=json';
      
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: {}");

      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && (response.data['success'] == true || response.data['Success'] == true)) {
        return {
          'success': true,
          'data': response.data['content'] ?? response.data['Content'],
        };
      }
      
      return {
        'success': false,
        'message': 'Failed to fetch profile',
        'data': null,
      };
    } catch (e) {
      debugPrint("❌ Error getting profile pic: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': null,
      };
    }
  }

  /// Fetch Profile Landing Data
  Future<Map<String, dynamic>> fetchProfileLanding() async {
    try {
      debugPrint("========== FETCH PROFILE LANDING API CALL ==========");
      final url = '${baseUrlWeb}users_api/fetch_profile_landing?format=json';
      
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: {}");

      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content'],
        };
      }
      
      return {
        'success': false,
        'message': 'Failed to fetch profile landing',
        'data': null,
      };
    } catch (e) {
      debugPrint("❌ Error fetching profile landing: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': null,
      };
    }
  }

  /// Get Profile Details
  Future<Map<String, dynamic>> getProfileDetails(String userId) async {
    try {
      debugPrint("========== GET PROFILE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/get_details?format=json';
      
      final payload = {
        'user_id': userId,
      };
      
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content'],
        };
      }
      
      return {
        'success': false,
        'message': 'Failed to fetch profile details',
        'data': null,
      };
    } catch (e) {
      debugPrint("❌ Error getting profile details: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': null,
      };
    }
  }

  /// Update Profile Details
  /// Endpoint: profiles_api/update_profile?format=json
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    try {
      debugPrint("========== UPDATE PROFILE API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/update_profile?format=json';
      
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        return {
          'success': response.data['success'] == true || response.data['Success'] == true,
          'message': response.data['message'] ?? 'Profile updated',
        };
      }
      
      return {
        'success': false,
        'message': 'Failed to update profile',
      };
    } catch (e) {
      debugPrint("❌ Error updating profile: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Upload Profile Picture
  /// Endpoint: profiles_api/upload_pic?format=json
  Future<Map<String, dynamic>> uploadProfilePic(Map<String, dynamic> payload) async {
    try {
      debugPrint("========== UPLOAD PIC API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/upload_pic?format=json';
      
      dynamic data = payload;
      Options options = Options(contentType: Headers.jsonContentType);

      if (payload.containsKey('file_path')) {
         debugPrint("📦 Payload: {file_path: ${payload['file_path']}} (Multipart)");
         String filePath = payload['file_path'];
         String fileName = filePath.split('/').last;
         data = FormData.fromMap({
           'profile_pic': await MultipartFile.fromFile(filePath, filename: fileName),
         });
         options = Options(); // Dio sets multipart/form-data automatically
      } else {
         debugPrint("📍 URL: $url");
         debugPrint("📦 Payload Keys: ${payload.keys}");
      }

      final response = await _apiClient.dio.post(
        url,
        data: data,
        options: options,
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data;
        final content = data['content'] ?? data['Content'];
        
        bool success = data['success'] == true || data['Success'] == true;
        
        // Check for "Fake Success" (HTML error)
        if (success && content is String && content.trim().startsWith('<')) {
           return {
             'success': false,
             'message': 'Upload failed: Server rejected file type.',
           };
        }

        return {
          'success': success,
          'message': data['message'] ?? 'Image uploaded',
        };
      }
      
      return {
        'success': false,
        'message': 'Failed to upload image',
      };
    } catch (e) {
      debugPrint("❌ Error uploading image: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}
