import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class DiaryService {
  static final DiaryService _instance = DiaryService._internal();
  final ApiClient _apiClient = ApiClient();

  factory DiaryService() => _instance;

  DiaryService._internal();

  /// Get View Settings for Diary
  /// Endpoint: profiles_api/get_view_settings?format=json
  Future<Map<String, dynamic>> getViewSettings({
    required String userId,
    String viewCode = "wqBuJQ",
    String qgsdbz = "kBUXd60QHWU0lJkL2FmDQg==",
  }) async {
    try {
      debugPrint("========== GET DIARY VIEW SETTINGS API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/get_view_settings?format=json';
      
      final payload = {
        "user_id": userId,
        "QgSDBZ": qgsdbz,
        "view_code": viewCode,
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
        'message': response.data['message'] ?? 'Failed to fetch view settings',
      };
    } catch (e) {
      debugPrint("❌ Error getting view settings: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Get Diary Details
  /// Endpoint: dairy_api/get_other_details?format=json
  Future<Map<String, dynamic>> getDiaryDetails({
    required String fromDate,
    required String toDate,
    int startingRecord = 0,
    int noOfRecords = 25,
    String isDeleted = "no",
    List<Map<String, dynamic>>? search,
  }) async {
    try {
      debugPrint("========== GET DIARY DETAILS API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/get_other_details?format=json';
      
      final payload = {
        "fromdate": fromDate,
        "todate": toDate,
        "is_deleted": isDeleted,
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "search": search ?? [{"incolumn": "subject", "keyword": "", "matchingtype": "", "moreless": ""}],
      };

      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      // debugPrint("📥 Response Data: ${response.data}"); // Might be large

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content'],
        };
      }
      
      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to fetch diary details',
      };
    } catch (e) {
      debugPrint("❌ Error getting diary details: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Save View Settings (List/Grid Toggle)
  /// Endpoint: profiles_api/save_view_settings?format=json
  Future<Map<String, dynamic>> saveViewSettings({
    required String userId,
    required Map<String, dynamic> viewData,
    String qgsdbz = "kBUXd60QHWU0lJkL2FmDQg==",
  }) async {
    try {
      debugPrint("========== SAVE DIARY VIEW SETTINGS API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/save_view_settings?format=json';
      
      final payload = {
        "user_id": userId,
        "QgSDBZ": qgsdbz,
        "view_data": viewData,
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
          'message': response.data['content']?['Message'] ?? 'Saved status updated',
        };
      }
      
      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to save view settings',
      };
    } catch (e) {
      debugPrint("❌ Error saving view settings: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Get Diary Content by Code
  /// Endpoint: dairy_api/get_diary_desc_bycode?format=json
  Future<Map<String, dynamic>> getDiaryContentByCode({
    required String code,
  }) async {
    try {
      debugPrint("========== GET DIARY CONTENT BY CODE API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/get_diary_desc_bycode?format=json';
      
      final payload = {
        "code": code,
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
        'message': 'Failed to fetch diary content',
        'data': null,
      };
    } catch (e) {
      debugPrint("❌ Error fetching diary content: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': null,
      };
    }
  }

  /// Edit Diary Details
  /// Endpoint: dairy_api/edit_other_details?format=json
  Future<Map<String, dynamic>> editDiaryDetails({
    required String code,
    required String subject,
    required List<String> description,
  }) async {
    try {
      debugPrint("========== EDIT DIARY DETAILS API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/edit_other_details?format=json';
      
      final payload = {
        "code": code,
        "subject": subject,
        "description": description.map((e) => {"name": e}).toList(),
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
          'message': response.data['content']?['Message'] ?? 'Updated Successfully',
        };
      }
      
      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to update diary',
      };
    } catch (e) {
      debugPrint("❌ Error updating diary: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Delete Diary Description
  /// Endpoint: dairy_api/delete_des_details?format=json
  Future<Map<String, dynamic>> deleteDiaryDescription({
    required String id,
  }) async {
    try {
      debugPrint("========== DELETE DIARY DESCRIPTION API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/delete_des_details?format=json';

      final payload = {
        "id": id,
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
          'message': response.data['content']?['Message'] ?? 'Deleted Successful',
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to delete description',
      };
    } catch (e) {
      debugPrint("❌ Error deleting description: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Add New Diary Entry
  /// Endpoint: dairy_api/add_other_details?format=json
  Future<Map<String, dynamic>> addDiaryEntry({
    required String subject,
    required List<String> description,
  }) async {
    try {
      debugPrint("========== ADD NEW DIARY ENTRY API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/add_other_details?format=json';

      final payload = {
        "subject": subject,
        "description": description.map((e) => {"name": e}).toList(),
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
          'message': response.data['content']?['Message'] ?? 'Dairy Created Successfully',
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to create diary',
      };
    } catch (e) {
      debugPrint("❌ Error adding diary entry: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Delete Diary Entry (Remove)
  /// Endpoint: dairy_api/delete_other_details?format=json
  Future<Map<String, dynamic>> deleteDiaryEntry({
    required String code,
  }) async {
    try {
      debugPrint("========== DELETE DIARY ENTRY API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/delete_other_details?format=json';

      final payload = {
        "code": code,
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
          'message': response.data['content']?['Message'] ?? 'Deleted Successful',
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to delete diary entry',
      };
    } catch (e) {
      debugPrint("❌ Error deleting diary entry: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Get Shared Users for a Diary Entry
  /// Endpoint: dairy_api/get_shared_other?format=json
  Future<Map<String, dynamic>> getSharedUsers({
    required String code,
  }) async {
    try {
      debugPrint("========== GET SHARED USERS API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/get_shared_other?format=json';

      final payload = {
        "code": code,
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
        final data = response.data['content']?['Data'];
        List<dynamic> shareList = [];
        
        if (data is Map && data['share_list'] is List) {
          shareList = data['share_list'];
        } else if (data is List) {
          shareList = data;
        }

        return {
          'success': true,
          'data': shareList,
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'No shared users found',
        'data': [],
      };
    } catch (e) {
      debugPrint("❌ Error getting shared users: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }

  /// Get All Project Users
  /// Endpoint: user_reports_api/get_current_project_userslist?format=json
  Future<Map<String, dynamic>> getProjectUsers() async {
    try {
      debugPrint("========== GET PROJECT USERS API CALL ==========");
      final url = '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json';

      debugPrint("📍 URL: $url");

      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      // debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content']?['ResultData'] ?? [],
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to load users',
        'data': [],
      };
    } catch (e) {
      debugPrint("❌ Error getting project users: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'data': [],
      };
    }
  }

  /// Share Diary Entry with Users
  /// Endpoint: dairy_api/share_other?format=json
  Future<Map<String, dynamic>> shareDiaryEntry({
    required String code,
    required List<Map<String, dynamic>> users,
  }) async {
    try {
      debugPrint("========== SHARE DIARY ENTRY API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/share_other?format=json';

      final payload = {
        "code": code,
        "users": users,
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
          'message': response.data['content']?['Message'] ?? 'Shared successfully',
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to share details',
      };
    } catch (e) {
      debugPrint("❌ Error sharing diary: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  /// Remove Shared Access for a User
  /// Endpoint: dairy_api/remove_shared_other?format=json
  Future<Map<String, dynamic>> removeSharedAccess({
    required String shareCode,
  }) async {
    try {
      debugPrint("========== REMOVE SHARED ACCESS API CALL ==========");
      final url = '${baseUrlWeb}dairy_api/remove_shared_other?format=json';

      final payload = {
        "code": shareCode,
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
          'message': response.data['content']?['Message'] ?? 'Share Removed..!!!',
        };
      }

      return {
        'success': false,
        'message': response.data?['content']?['Message'] ?? 'Failed to remove share',
      };
    } catch (e) {
      debugPrint("❌ Error removing shared access: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }
}
