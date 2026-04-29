import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:purta_i_net/constant.dart';

class BdRequirementsService {
  static final BdRequirementsService _instance = BdRequirementsService._internal();
  final ApiClient _apiClient = ApiClient();

  factory BdRequirementsService() => _instance;

  BdRequirementsService._internal();

  /// Fetch BD Requirements List
  Future<Map<String, dynamic>> getBdLists({
    int startingRecord = 0,
    int noOfRecords = 25,
    String key = "",
    String column = "",
  }) async {
    try {
      debugPrint("========== GET BD REQUIREMENTS LIST API CALL ==========");
      final url = '${baseUrlWeb}requirements_api/get_bd_lists?format=json';
      
      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "key": key,
        "column": column,
      };

      debugPrint("📤 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("📥 Status Code: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
           return Map<String, dynamic>.from(data);
        } else {
           debugPrint("❌ API returned success=false");
           return {'success': false, 'message': data['content']?['Message'] ?? 'Failed to load data'};
        }
      } else {
        return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};
      }
    } catch (e) {
      debugPrint("❌ Error fetching BD lists: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Search Global Addresses for Billing/Delivery
  /// Search Global Addresses for Billing/Delivery
  Future<Map<String, dynamic>> searchAddress(String query) async {
    try {
      debugPrint("========== SEARCH ADDRESS API CALL ==========");
      final url = '${baseUrlWeb}k_ledgers_api/get_glob_address_search?format=json';
      
      final Map<String, dynamic> payload = {
        "key": query,
      };

      debugPrint("📤 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'] as Map?;
          final resultData = content?['ResultData'];
          final message = content?['Message'] ?? '';
          
          List<Map<String, dynamic>> list = [];
          if (resultData is List) {
             list = List<Map<String, dynamic>>.from(resultData);
          }
           return {'list': list, 'message': message};
        }
      }
      return {'list': [], 'message': 'No data found'};
    } catch (e) {
      debugPrint("❌ Error searching address: $e");
      return {'list': [], 'message': 'Error: $e'};
    }
  }

  /// Create New BD Requirement
  Future<Map<String, dynamic>> createRequirement(Map<String, dynamic> payload) async {
    try {
      debugPrint("========== CREATE REQUIREMENT API CALL ==========");
      final url = '${baseUrlWeb}requirements_api/create?format=json';
      
      debugPrint("📤 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("📥 Status Code: ${response.statusCode}");
      
      if (response.statusCode == 200) {
          final data = response.data;
          // API Response: { success: true, content: { Result: false, Message: "...", ... } }
          // We return full body or content
          return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};

    } catch (e) {
      debugPrint("❌ Error creating requirement: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Update BD Requirement
  Future<Map<String, dynamic>> updateRequirement(dynamic payload) async {
    try {
      debugPrint("========== UPDATE REQUIREMENT API CALL ==========");
      final url = '${baseUrlWeb}requirements_api/update_req?format=json';
      
      // FormData doesn't print well directly, so we check type
      if (payload is Map) {
         debugPrint("📤 Payload: $payload");
      } else {
         debugPrint("📤 Payload: FormData");
      }

      Options options;
      if (payload is FormData) {
        // Let Dio handle Content-Type for Multipart
        options = Options(); 
      } else {
        options = Options(contentType: Headers.jsonContentType);
      }

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: options,
      );

      debugPrint("📥 Status Code: ${response.statusCode}");
      
      if (response.statusCode == 200) {
          final data = response.data;
          return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};

    } catch (e) {
      debugPrint("❌ Error updating requirement: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Versions for Design Upload
  Future<Map<String, dynamic>> getVersions() async {
    try {
      final url = '${baseUrlWeb}planning_api/get_versions?format=json';
      final response = await _apiClient.dio.post(url, data: {});
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
           return Map<String, dynamic>.from(data);
        } else if (data is String) {
           try {
             return Map<String, dynamic>.from(jsonDecode(data));
           } catch (e) {
             debugPrint("JSON Decode Error: $e");
             // Return raw string as message
             return {'success': false, 'message': data};
           }
        }
        return {'success': false, 'message': 'Invalid Response Format'};
      }
      return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};
    } catch (e) {
      debugPrint("❌ Error getting versions: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Upload Requirement Design (UI Update)
  Future<Map<String, dynamic>> uploadRequirementDesign(dynamic payload) async {
    try {
      final url = '${baseUrlWeb}requirements_api/update_req_ui?format=json';
      
      Options options;
      if (payload is FormData) {
        options = Options();
      } else {
        options = Options(contentType: Headers.jsonContentType);
      }

      final response = await _apiClient.dio.post(url, data: payload, options: options);
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
           return Map<String, dynamic>.from(data);
        } else if (data is String) {
           try {
             return Map<String, dynamic>.from(jsonDecode(data));
           } catch (e) {
             debugPrint("JSON Decode Error: $e");
             // Return raw string as message (e.g. SQL Error HTML)
             return {'success': false, 'message': data};
           }
        }
        return {'success': false, 'message': 'Invalid Response Format'};
      }
      return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};
    } catch (e) {
      debugPrint("❌ Error uploading design: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Requirement Designs
  Future<Map<String, dynamic>> getRequirementDesigns(String reqId) async {
    try {
      final url = '${baseUrlWeb}requirements_api/get_designs?format=json';
      final response = await _apiClient.dio.post(url, data: {"req_id": reqId});
      
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
           return Map<String, dynamic>.from(data);
        } else if (data is String) {
           try {
             return Map<String, dynamic>.from(jsonDecode(data));
           } catch (e) {
             return {'success': false, 'message': data};
           }
        }
        return {'success': false, 'message': 'Invalid Response Format'};
      }
      return {'success': false, 'message': 'HTTP Error ${response.statusCode}'};
    } catch (e) {
      debugPrint("❌ Error getting designs: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Project Users (for intimation)
  Future<List<Map<String, dynamic>>> getProjectUsers() async {
     try {
       final url = '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json';
       final response = await _apiClient.dio.post(url, data: {});
       
       if (response.statusCode == 200) {
          final data = response.data;
          if (data['success'] == true && data['content'] is Map) {
             final content = data['content'];
             if (content['Result'] == true && content['ResultData'] is List) {
                return List<Map<String, dynamic>>.from(content['ResultData']);
             }
          }
       }
     } catch (e) {
       debugPrint("Users Fetch Error: $e");
     }
     return [];
  }
  Future<List<Map<String, dynamic>>> getJobDescriptions() async {
    try {
      final url = '${baseUrlWeb}Job_description_api/get_job_descriptions?format=json';
      final response = await _apiClient.dio.post(url, data: {});
      
      if (response.statusCode == 200) {
         final data = response.data;
         if (data['success'] == true && data['content'] is Map) {
             final content = data['content'];
             if (content['ResultData'] is List) {
                 return List<Map<String, dynamic>>.from(content['ResultData']);
             }
         }
      }
    } catch (e) {
      debugPrint("Job Desc Error: $e");
    }
    return [];
  }

  Future<Map<String, dynamic>> addRequirementToProject(Map<String, dynamic> payload) async {
    try {
      debugPrint("========== ADD PROJECT REQUIREMENT API CALL ==========");
      final url = '${baseUrlWeb}requirements_api/add_req?format=json';
      
      debugPrint("📤 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

       if (response.statusCode == 200) {
          var data = response.data;
          if (data is String) {
             try {
               data = jsonDecode(data);
             } catch (e) {
               debugPrint("JSON Decode Error: $e");
               // If raw string (e.g. SQL error), return it as failure message
               return {'success': false, 'message': data.toString()};
             }
          }
          
          if (data is Map) {
             return Map<String, dynamic>.from(data);
          }
      }
      return {'success': false, 'message': 'Invalid Data Format (HTTP ${response.statusCode})'};
    } catch (e) {
      debugPrint("❌ Error adding req: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
