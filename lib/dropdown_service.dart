import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

// ============================================================================
// DROPDOWN SERVICE - Fetch Stages, Statuses, etc.
// ============================================================================
class DropdownService {
  static final DropdownService _instance = DropdownService._internal();
  final ApiClient _apiClient = ApiClient();

  factory DropdownService() => _instance;

  DropdownService._internal();

  // Cache for dropdown data
  List<Map<String, dynamic>>? _cachedStages;
  List<Map<String, dynamic>>? _cachedStatuses;

  // ============================================================================
  // GET TASK STAGES - Fetch valid stage IDs
  // ============================================================================
  Future<Map<String, dynamic>> getTaskStages(
      {bool forceRefresh = false}) async {
    try {
      // Return cached data if available and not forcing refresh
      if (_cachedStages != null && !forceRefresh) {
        debugPrint(
            "✅ Returning cached stages (${_cachedStages!.length} items)");
        return {
          'success': true,
          'stages': _cachedStages,
        };
      }

      debugPrint("========== GET TASK STAGES API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/getlist_task_stages?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/getlist_task_stages?format=json',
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

          // The actual structure is: content.Data.list (not content.lists)
          if (content is Map && content['Data'] is Map) {
            final dataMap = content['Data'];
            if (dataMap['list'] is List) {
              _cachedStages = List<Map<String, dynamic>>.from(dataMap['list']
                  .map((item) => Map<String, dynamic>.from(item)));

              debugPrint("✅ Loaded ${_cachedStages!.length} stages");

              // Print stage IDs for debugging
              final stageIds = _cachedStages!
                  .map((s) => "${s['stage_id']} (${s['stage_name']})")
                  .join(", ");
              debugPrint("📋 Available Stage IDs: $stageIds");

              return {
                'success': true,
                'stages': _cachedStages,
              };
            }
          }
        }

        debugPrint("❌ Unexpected response format");
        debugPrint("📛 Full response: $data");
        return {
          'success': false,
          'message': 'Unexpected response format',
          'stages': [],
        };
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'stages': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'stages': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'stages': [],
      };
    }
  }

  // ============================================================================
  // GET STATUS LIST - Fetch valid status IDs
  // ============================================================================
  Future<Map<String, dynamic>> getStatusList(
      {bool forceRefresh = false}) async {
    try {
      // Return cached data if available and not forcing refresh
      if (_cachedStatuses != null && !forceRefresh) {
        debugPrint(
            "✅ Returning cached statuses (${_cachedStatuses!.length} items)");
        return {
          'success': true,
          'statuses': _cachedStatuses,
        };
      }

      debugPrint("========== GET STATUS LIST API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}status_api/get_lists?format=json");

      // Status API requires these parameters (from web version)
      final requestBody = {
        'starting_record': 0,
        'no_of_records': 10,
        'fdate': '',
        'tdate': '',
      };

      debugPrint("📤 Request Body: $requestBody");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}status_api/get_lists?format=json',
        data: requestBody,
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

          // Status API structure: content.status (array)
          if (content is Map && content['status'] is List) {
            _cachedStatuses = List<Map<String, dynamic>>.from(content['status']
                .map((item) => Map<String, dynamic>.from(item)));

            debugPrint("✅ Loaded ${_cachedStatuses!.length} statuses");

            // Print status IDs for debugging
            final statusIds = _cachedStatuses!
                .map((s) => "${s['id']} (${s['name']})")
                .join(", ");
            debugPrint("📋 Available Status IDs: $statusIds");

            return {
              'success': true,
              'statuses': _cachedStatuses,
            };
          }
        }

        debugPrint("❌ Unexpected response format");
        debugPrint("📛 Full response: $data");
        return {
          'success': false,
          'message': 'Unexpected response format',
          'statuses': [],
        };
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'statuses': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'statuses': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'statuses': [],
      };
    }
  }

  // ============================================================================
  // GET DEFAULT STAGE IDS - Helper to get stage IDs as strings
  // ============================================================================
  List<String> getDefaultStageIds() {
    if (_cachedStages == null || _cachedStages!.isEmpty) {
      return []; // Return empty, will fetch from API
    }

    // Return all stage IDs as strings
    return _cachedStages!.map((stage) => stage['stage_id'].toString()).toList();
  }

  // ============================================================================
  // GET DEFAULT STATUS IDS - Helper to get status IDs as strings
  // ============================================================================
  List<String> getDefaultStatusIds() {
    if (_cachedStatuses == null || _cachedStatuses!.isEmpty) {
      // FALLBACK: Return common status IDs if API fails
      // These are the typical status IDs used in the system
      debugPrint("⚠️ Using fallback status IDs (API failed)");
      return ["1", "2", "3", "4", "5"]; // Common status IDs
    }

    // Return all status IDs as strings
    return _cachedStatuses!.map((status) => status['id'].toString()).toList();
  }

  // ============================================================================
  // GET DEFAULT DATE RANGE - Fetch default from/to dates from API
  // ============================================================================
  Future<Map<String, dynamic>> getDefaultDateRange() async {
    try {
      debugPrint("========== GET DEFAULT DATE RANGE ==========");
      debugPrint("🎯 Calling tasks API without dates to get defaults");

      // Make a minimal API call to get default date range
      // The API should return fromdate and todate in the response
      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_lists',
        data: {
          'fromdate': '',
          'todate': '',
          'is_deleted': '0',
          'starting_record': 0,
          'no_of_records': 1, // Just get 1 record to check dates
          'search': [
            {
              'incolumn': 'ticket_detail',
              'keyword': '',
              'matchingtype': '',
              'moreless': '',
            }
          ],
          'status_id': [],
          'company_codes': [],
          'req_tagged_list': false,
          'stages': [],
          'bugs': 0,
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

        debugPrint("📥 Full Response Data: $data");

        if (data is Map && data['success'] == true) {
          final content = data['content'];

          debugPrint("📥 Content Data: $content");
          debugPrint("📥 Content Type: ${content.runtimeType}");

          // Extract dates from response
          String? fromDate;
          String? toDate;

          if (content is Map) {
            // Check multiple possible locations for dates
            fromDate = content['fromdate']?.toString() ??
                content['from_date']?.toString() ??
                content['fdate']?.toString();
            toDate = content['todate']?.toString() ??
                content['to_date']?.toString() ??
                content['tdate']?.toString();

            debugPrint("📅 Extracted fromdate: $fromDate");
            debugPrint("📅 Extracted todate: $toDate");

            if (fromDate != null &&
                toDate != null &&
                fromDate.isNotEmpty &&
                toDate.isNotEmpty) {
              debugPrint("✅ Got default dates from API:");
              debugPrint("   From: $fromDate");
              debugPrint("   To: $toDate");

              return {
                'success': true,
                'fromdate': fromDate,
                'todate': toDate,
              };
            } else {
              debugPrint("⚠️ Dates are null or empty in API response");
              debugPrint(
                  "   Available keys in content: ${content.keys.toList()}");
            }
          }

          debugPrint("⚠️ API response doesn't contain date range");
          return {
            'success': false,
            'message': 'No date range in response',
          };
        }
      }

      debugPrint("❌ Failed to get default date range");
      return {
        'success': false,
        'message': 'Failed to fetch default dates',
      };
    } catch (e) {
      debugPrint("❌ Error getting default date range: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // ============================================================================
  // CLEAR CACHE - Force refresh on next call
  // ============================================================================
  void clearCache() {
    _cachedStages = null;
    _cachedStatuses = null;
    debugPrint("🗑️ Dropdown cache cleared");
  }
}
