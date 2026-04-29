import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';
import 'package:intl/intl.dart';

class DailyLogsService {
  static final DailyLogsService _instance = DailyLogsService._internal();
  final ApiClient _apiClient = ApiClient();

  factory DailyLogsService() => _instance;

  DailyLogsService._internal();

  /// Fetch Daily Logs with filters
  Future<Map<String, dynamic>> getDailyLogs({
    int startingRecord = 0,
    int noOfRecords = 25,
    DateTime? date,
    String type = "0", // Default as per payload
    List<Map<String, dynamic>>? search,
    bool showMyLogs = true,
    String? filterByType, // 'Vehicle', 'Travel', 'Attendance'
    String? isApproved, // 'yes', 'no', 'both'
    String? isDeleted,  // 'yes', 'no', 'all'
  }) async {
    try {
      debugPrint("========== GET DAILY LOGS LIST API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_list_daily_log?format=json';
      debugPrint("🎯 Endpoint: $url");

      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "date": DateFormat('yyyy-MM-dd').format(date ?? DateTime.now()),
        "type": type,
      };
      
      if (search != null && search.isNotEmpty) {
        payload['search'] = search;
      }
      
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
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
      // debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content'],
          };
        } else if (data is Map && data['success'] == false) {
          // Handle structured error response
          final messageData = data['message'];
          String errorMsg = 'Failed to load daily logs';
          if (messageData is Map && messageData['Message'] != null) {
            errorMsg = messageData['Message'];
          }
          return {
            'success': false,
            'message': errorMsg
          };
        }
      }
      return {
        'success': false, 
        'message': response.statusCode == 404 
            ? 'Endpoint not found (404)' 
            : 'Failed to load daily logs (${response.statusCode})'
      };
    } catch (e) {
      debugPrint("❌ Error getting daily logs: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Delete a daily log
  Future<Map<String, dynamic>> deleteDailyLog(String code) async {
    try {
      debugPrint("========== DELETE DAILY LOG API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/delete_K_daily_log?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {'code': code},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'message': data['content']?['Message'] ?? 'Log deleted successfully'
          };
        }
      }
      return {'success': false, 'message': 'Failed to delete log'};
    } catch (e) {
      debugPrint("❌ Error deleting log: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Create a new daily log
  Future<Map<String, dynamic>> createDailyLog({
    required String supervisorCode,
    required List<Map<String, dynamic>> employees,
    required String startDateTime,
    required String endDateTime,
    required String attendanceTypeCode,
    required String attPayable,
    required String payOvertime,
    required String attStartLoc,
    required String attEndLoc,
    required String approved,
    required String invertable,
    required String projectCode,
    required String worktypeCode,
    required String shiftCode,
  }) async {
    try {
      debugPrint("========== CREATE DAILY LOG API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/add_daily_log?format=json';
      
      final Map<String, dynamic> payload = {
        "supervisor_code": supervisorCode,
        "employees": employees,
        "start_date_time": startDateTime,
        "end_date_time": endDateTime,
        "attendance_type_code": attendanceTypeCode,
        "att_payable": attPayable,
        "pay_overtime": payOvertime,
        "att_startloc": attStartLoc,
        "att_endloc": attEndLoc,
        "approved": approved,
        "inveritable": invertable,
        "project_code": projectCode,
        "worktype_code": worktypeCode,
        "shift_code": shiftCode,
      };

      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("📥 Response Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'message': content['Message'] ?? 'Created Successfully'
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to create daily log'};
    } catch (e) {
      debugPrint("❌ Error creating daily log: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Shift Details
  Future<Map<String, dynamic>> getShiftDetails() async {
    try {
      debugPrint("========== GET SHIFT DETAILS API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_shift_details?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']?['list'] ?? []
          };
        }
      }
      return {'success': false, 'message': 'Failed to load shift details'};
    } catch (e) {
      debugPrint("❌ Error getting shift details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Work Types
  Future<Map<String, dynamic>> getWorkTypes() async {
    try {
      debugPrint("========== GET WORK TYPES API CALL ==========");
      final url = '${baseUrlWeb}bd_api/get_K_worktype?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']?['list'] ?? []
          };
        }
      }
      return {'success': false, 'message': 'Failed to load work types'};
    } catch (e) {
      debugPrint("❌ Error getting work types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Projects
  Future<Map<String, dynamic>> getProjects() async {
    try {
      debugPrint("========== GET PROJECTS API CALL ==========");
      final url = '${baseUrlWeb}utility_api/get_projects?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']?['list'] ?? []
          };
        }
      }
      return {'success': false, 'message': 'Failed to load projects'};
    } catch (e) {
      debugPrint("❌ Error getting projects: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Employees
  Future<Map<String, dynamic>> getEmployees() async {
    try {
      debugPrint("========== GET EMPLOYEES API CALL ==========");
      final url = '${baseUrlWeb}employee_api/get_employees?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']?['list'] ?? []
          };
        }
      }
      return {'success': false, 'message': 'Failed to load employees'};
    } catch (e) {
      debugPrint("❌ Error getting employees: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Attendance Types
  Future<Map<String, dynamic>> getAttendanceTypes() async {
    try {
      debugPrint("========== GET ATTENDANCE TYPES API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_attendance_type?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']?['list'] ?? []
          };
        }
      }
      return {'success': false, 'message': 'Failed to load attendance types'};
    } catch (e) {
      debugPrint("❌ Error getting attendance types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Daily Log by Code
  Future<Map<String, dynamic>> getDailyLogByCode(String code) async {
    try {
      debugPrint("========== GET DAILY LOG BY CODE API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/getlistbycode_daily_log?format=json';
      debugPrint("🎯 Fetching log with code: $code");
      
      final response = await _apiClient.dio.post(
        url,
        data: {'code': code},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content']?['Data']
          };
        }
      }
      return {'success': false, 'message': 'Failed to load daily log details'};
    } catch (e) {
      debugPrint("❌ Error getting daily log by code: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Daily Log Additional Details
  Future<Map<String, dynamic>> getDailyLogAdditional({
    required String code,
    int startingRecord = 0,
    int noOfRecords = 20,
    String key = "",
  }) async {
    try {
      debugPrint("========== GET DAILY LOG ADDITIONAL API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_listbydcode_daily_log_additional?format=json';
      
      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "code": code,
        "key": key
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
           final content = data['content'];
           if (content != null) {
             return {
               'success': true,
               'data': content['Data'] ?? [],
               'res_count': content['res_count']
             };
           }
        }
      }
      return {'success': false, 'message': 'Failed to load additional details'};
    } catch (e) {
      debugPrint("❌ Error getting additional logs: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Search Ledger/Contractor Address
  Future<Map<String, dynamic>> getGlobalAddressSearch(String query) async {
    try {
      debugPrint("========== GET GLOB ADDRESS SEARCH API CALL ==========");
      final url = '${baseUrlWeb}k_ledgers_api/get_glob_address_search?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {'key': query},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
           return {
             'success': true,
             'data': data['content']?['ResultData'] ?? []
           };
        }
      }
      return {'success': false, 'message': 'Failed to search contractors'};
    } catch (e) {
      debugPrint("❌ Error searching contractors: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
  /// Get Planning and Workdone list
  Future<Map<String, dynamic>> getPlanningWorkdone({
    required String code,
    int startingRecord = 0,
    int noOfRecords = 25,
  }) async {
    try {
      debugPrint("========== GET PLANNING WORKDONE API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_list_planning_workdone?format=json';
      
      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "code": code,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count']
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load Planning and Workdone list'};
    } catch (e) {
      debugPrint("❌ Error getting planning workdone: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Planning and Workdone Details (By Code)
  Future<Map<String, dynamic>> getPlanningWorkdoneDetails(String code) async {
    try {
      debugPrint("========== GET PLANNING WORKDONE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_lists_bycode_K_planning_workdone?format=json';
      
      final Map<String, dynamic> payload = {
        "code": code,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? {},
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load Planning and Workdone details'};
    } catch (e) {
      debugPrint("❌ Error getting planning workdone details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Products List
  Future<Map<String, dynamic>> getProducts() async {
    try {
      debugPrint("========== GET PRODUCTS LIST API CALL ==========");
      final url = '${baseUrlWeb}document_managements_api/get_k_products_name?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load products'};
    } catch (e) {
      debugPrint("❌ Error getting products: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Unit Names
  Future<Map<String, dynamic>> getUnits() async {
    try {
      debugPrint("========== GET UNITS LIST API CALL ==========");
      final url = '${baseUrlWeb}bd_api/get_unit_names?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load units'};
    } catch (e) {
      debugPrint("❌ Error getting units: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Stock Updates List
  Future<Map<String, dynamic>> getStockUpdates({
    required String code,
    int startingRecord = 0,
    int noOfRecords = 25,
  }) async {
    try {
      debugPrint("========== GET STOCK UPDATES API CALL ==========");
      final url = '${baseUrlWeb}accounts_api/get_lists_Stockupdates_site?format=json';
      
      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "code": code,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count']
            };
          } else {
            return {
              'success': false, 
              'message': content?['Message'] ?? 'Unable to get lists'
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load stock updates'};
    } catch (e) {
      debugPrint("❌ Error getting stock updates: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Save Stock Update
  Future<Map<String, dynamic>> saveStockUpdate({
    required String dailyLogCode,
    required String productCode,
    required String unitTypeCode,
    required String openQty,
    required String closeQty,
  }) async {
    try {
      debugPrint("========== SAVE STOCK UPDATE API CALL ==========");
      final url = '${baseUrlWeb}accounts_api/create_Stockupdates_site?format=json';
      
      final Map<String, dynamic> payload = {
        "daily_log_code": dailyLogCode,
        "product_code": productCode,
        "unit_type_code": unitTypeCode,
        "open_qty": openQty,
        "close_qty": closeQty,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'message': content['Message'] ?? 'Stock updated successfully',
            };
          } else {
            return {
              'success': false,
              'message': content?['Message'] ?? 'Failed to save stock update',
            };
          }
        }
        if (data is String) {
          return {'success': false, 'message': data};
        }
      }
      return {'success': false, 'message': 'Failed to save stock update'};
    } catch (e) {
      debugPrint("❌ Error saving stock update: $e");
      if (e is DioException && e.response?.data is String) {
        return {'success': false, 'message': e.response?.data};
      }
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Map Locations (Start/End)
  Future<Map<String, dynamic>> getMapLocations(String logCode) async {
    try {
      debugPrint("========== GET MAP LOCATIONS API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_map_locations?format=json';

      final Map<String, dynamic> payload = {"code": logCode};

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data'],
              'message': content['Message'] ?? 'Locations fetched successfully',
            };
          }
        }
        if (data is String) return {'success': false, 'message': data};
      }
      return {'success': false, 'message': 'Failed to fetch map locations'};
    } catch (e) {
      debugPrint("❌ Error fetching map locations: $e");
      if (e is DioException && e.response?.data is String) {
        return {'success': false, 'message': e.response?.data};
      }
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Vehicle Types with Filters
  Future<Map<String, dynamic>> getVehicleTypesFiltered({
    String isDeleted = "0",
    int startingRecord = 0,
    int noOfRecords = 25,
    String keyword = "",
    String column = "code",
  }) async {
    try {
      debugPrint("========== GET VEHICLE TYPES FILTERED API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_list_vehicle_types?format=json';

      final Map<String, dynamic> payload = {
        "fromdate": "",
        "todate": "",
        "is_deleted": isDeleted,
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "search": [
          {"incolumn": column, "keyword": keyword, "matchingtype": "", "moreless": ""}
        ]
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count'] ?? content['rec_count']
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load vehicle types'};
    } catch (e) {
      debugPrint("❌ Error getting vehicle types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Specific Vehicle Type Details
  Future<Map<String, dynamic>> getVehicleTypeDetails(String code) async {
    try {
      debugPrint("========== GET VEHICLE TYPE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_lists_bycode_K_vehicle_type?format=json';

      final Map<String, dynamic> payload = {"code": code};

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? {},
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load vehicle details'};
    } catch (e) {
      debugPrint("❌ Error getting vehicle details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Vehicle Types for Travel (Legacy/Simple)
  Future<Map<String, dynamic>> getVehicleTypes() async {
    try {
      debugPrint("========== GET VEHICLE TYPES API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_list_vehicle_types?format=json';

      final Map<String, dynamic> payload = {
        "fromdate": "",
        "todate": "",
        "is_deleted": "0",
        "starting_record": 0,
        "no_of_records": 100,
        "search": [
          {"incolumn": "", "keyword": "", "matchingtype": "", "moreless": ""}
        ]
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load vehicle types'};
    } catch (e) {
      debugPrint("❌ Error getting vehicle types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Travel List for a Daily Log
  Future<Map<String, dynamic>> getTravelLists({
    required String code,
    int startingRecord = 0,
    int noOfRecords = 25,
  }) async {
    try {
      debugPrint("========== GET TRAVEL LISTS API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_lists_bydcode_K_travel?format=json';

      final Map<String, dynamic> payload = {
        "code": code,
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count']
            };
          } else {
            return {
              'success': false,
              'message': content?['Message'] ?? 'Unable to get lists'
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load travel details'};
    } catch (e) {
      debugPrint("❌ Error getting travel lists: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Save Travel Update
  Future<Map<String, dynamic>> saveTravel({
    required String dailyLogCode,
    required String vehicleTypeCode,
    required String purpose,
    required String claimedDistance,
    required String approvedDistance,
  }) async {
    try {
      debugPrint("========== SAVE TRAVEL API CALL ==========");
      final url = '${baseUrlWeb}salary_api/create_K_travel?format=json';

      final Map<String, dynamic> payload = {
        "daily_log_code": dailyLogCode,
        "vehicle_type_code": vehicleTypeCode,
        "purpose": purpose,
        "claimed_distance": claimedDistance,
        "approved_distance": approvedDistance,
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'message': content['Message'] ?? 'Travel details saved successfully',
            };
          } else {
            return {
              'success': false,
              'message': content?['Message'] ?? 'Failed to save travel details',
            };
          }
        }
        if (data is String) {
          return {'success': false, 'message': data};
        }
      }
      return {'success': false, 'message': 'Failed to save travel details'};
    } catch (e) {
      debugPrint("❌ Error saving travel: $e");
      if (e is DioException && e.response?.data is String) {
        return {'success': false, 'message': e.response?.data};
      }
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Travel Rates with Filters
  Future<Map<String, dynamic>> getTravelRates({
    String fromDate = "",
    String toDate = "",
    String isDeleted = "0",
    int startingRecord = 0,
    int noOfRecords = 25,
    String keyword = "",
    String column = "code",
  }) async {
    try {
      debugPrint("========== GET TRAVEL RATES API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_list_travelling_rate?format=json';

      final Map<String, dynamic> payload = {
        "fromdate": fromDate,
        "todate": toDate,
        "is_deleted": isDeleted,
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "search": [
          {"incolumn": column, "keyword": keyword, "matchingtype": "", "moreless": ""}
        ]
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count'] ?? content['rec_count']
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load travel rates'};
    } catch (e) {
      debugPrint("❌ Error getting travel rates: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Vehicles List (Simple version for dropdowns)
  Future<Map<String, dynamic>> getVehiclesList() async {
    try {
      debugPrint("========== GET VEHICLES LIST API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_vehicles?format=json';

      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load vehicles list'};
    } catch (e) {
      debugPrint("❌ Error getting vehicles list: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Specific Travel Rate Details
  Future<Map<String, dynamic>> getTravelRateDetails(String code) async {
    try {
      debugPrint("========== GET TRAVEL RATE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_lists_bycode_K_travelling_rate?format=json';

      final Map<String, dynamic> payload = {"code": code};

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? {},
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load travel rate details'};
    } catch (e) {
      debugPrint("❌ Error getting travel rate details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Attendance Types List (Paginated)
  Future<Map<String, dynamic>> getAttendanceTypesList({
    String isDeleted = "0",
    int startingRecord = 0,
    int noOfRecords = 25,
    String keyword = "",
    String column = "code",
  }) async {
    try {
      debugPrint("========== GET ATTENDANCE TYPES API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_list_attendance_type?format=json';

      final Map<String, dynamic> payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "key": keyword,
        "column": column,
        "is_deleted": isDeleted
      };

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? [],
              'count': content['Count']?.toString() ?? "0",
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load attendance types'};
    } catch (e) {
      debugPrint("❌ Error getting attendance types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get Specific Attendance Type Details
  Future<Map<String, dynamic>> getAttendanceTypeDetails(String code) async {
    try {
      debugPrint("========== GET ATTENDANCE TYPE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_lists_bycode_K_attendence_type?format=json';

      final Map<String, dynamic> payload = {"code": code};

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content != null && content['Result'] == true) {
            return {
              'success': true,
              'data': content['Data']?['list'] ?? {},
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load attendance type details'};
    } catch (e) {
      debugPrint("❌ Error getting attendance type details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}


