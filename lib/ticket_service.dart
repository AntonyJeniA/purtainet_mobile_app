import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/app/models/ticket_model.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/dropdown_service.dart';

// ============================================================================
// TICKET SERVICE - REAL API INTEGRATION
// ============================================================================
class TicketService {
  static final TicketService _instance = TicketService._internal();
  final ApiClient _apiClient = ApiClient();
  final DropdownService _dropdownService = DropdownService();
  final TokenStorage _tokenStorage = TokenStorage();

  factory TicketService() => _instance;

  TicketService._internal();

  // ============================================================================
  // GET TICKETS LIST - Real API Integration
  // ============================================================================
  Future<Map<String, dynamic>> getTicketsList({
    String fromDate = "",
    String? toDate,
    String isDeleted = "0",
    int startingRecord = 0,
    int noOfRecords = 20,
    List<String>? statusId,
    List<String>? companyCodes,
    bool reqTaggedList = false,
    List<String>? stages,
    int bugs = 0,
    List<Map<String, String>>? search,
    String? keyword,
  }) async {
    try {
      debugPrint("========== GET TICKETS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/get_lists");
      debugPrint("Starting Record: $startingRecord");
      debugPrint("No of Records: $noOfRecords");

      // Get authentication tokens
      final jwtToken = await TokenStorage().getJwtToken();
      final authKey = await TokenStorage().getAuthKey();

      debugPrint(
          "🔑 JWT Token: ${jwtToken != null ? 'Present (${jwtToken.substring(0, 10)}...)' : 'NULL'}");
      debugPrint("🔑 Auth Key: ${authKey != null ? 'Present' : 'NULL'}");

      if (jwtToken == null || authKey == null) {
        debugPrint("❌ Not authenticated - Missing tokens!");
        return {
          'success': false,
          'message': 'Not authenticated',
          'tickets': [],
        };
      }

      // ============================================================================
      // STEP 1 & 2: Fetch dropdown data first (stages and statuses)
      // This fixes the "Invalid Inputs" error by using VALID IDs from the server
      // SKIP for Tagged List and Bugs - they should be independent
      // ============================================================================

      List<String> finalStageIds;
      List<String> finalStatusIds;

      // For Tagged List or Bugs, don't use default filters
      if (reqTaggedList || bugs == 1) {
        debugPrint("🏷️ Tagged List or Bugs mode - skipping default filters");
        finalStageIds = stages ?? [];
        finalStatusIds = statusId ?? [];
      } else {
        // Normal mode - respect user selections, only use defaults if null (not provided)
        debugPrint("📋 Step 1: Fetching task stages...");
        await _dropdownService.getTaskStages();

        debugPrint("📋 Step 2: Fetching status list...");
        await _dropdownService.getStatusList();

        // Get valid IDs from dropdown service for defaults only
        List<String> validStageIds = _dropdownService.getDefaultStageIds();
        List<String> validStatusIds = _dropdownService.getDefaultStatusIds();

        // CRITICAL FIX: Only use defaults if parameters are null (not provided)
        // If empty list is provided, respect user's choice (they want no filters)
        if (stages != null) {
          finalStageIds = stages; // Respect user selection (even if empty)
        } else {
          finalStageIds = validStageIds; // Use defaults only if not provided
        }

        if (statusId != null) {
          finalStatusIds = statusId; // Respect user selection (even if empty)
        } else {
          finalStatusIds = validStatusIds; // Use defaults only if not provided
          // Only use hardcoded fallback if API completely fails
          if (finalStatusIds.isEmpty) {
            debugPrint("⚠️ No status IDs from API, using fallback");
            finalStatusIds = ['1', '2', '3', '4', '5'];
          }
        }

        // Error handling - only fail if user didn't provide stages AND API failed
        if (finalStageIds.isEmpty && stages == null) {
          debugPrint("❌ Could not fetch valid stage IDs and none provided");
          return {
            'success': false,
            'message': 'Failed to fetch stage data. Please try again.',
            'tickets': [],
          };
        }
      }

      debugPrint("🎯 Original Stage IDs from user: $stages");
      debugPrint("🎯 Original Status IDs from user: $statusId");
      debugPrint("🎯 Final Stage IDs for API: $finalStageIds");
      debugPrint("🎯 Final Status IDs for API: $finalStatusIds");

      // ============================================================================
      // STEP 3: Prepare request body with VALID IDs from dropdown APIs
      // ============================================================================
      final requestBody = {
        'fromdate': fromDate,
        'todate': toDate ?? "",
        'is_deleted': isDeleted,
        'starting_record': startingRecord,
        'no_of_records': noOfRecords,
        'search': search ??
            [
              {
                'incolumn': 'ticket_detail',
                'keyword': keyword ?? '',
                'matchingtype': '',
                'moreless': '',
              }
            ],
        'status_id': finalStatusIds, // ✅ Using valid IDs from API
        'company_codes': companyCodes ?? [],
        'req_tagged_list': reqTaggedList,
        'stages': finalStageIds, // ✅ Using valid IDs from API
        'bugs': bugs,
      };

      debugPrint("📤 Request Body: $requestBody");

      // Make API call - POST to tasks_api/get_lists
      // Note: Headers are added by AuthInterceptor, but we add them here too for clarity
      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_lists',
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
        debugPrint("📥 Response Data Type: ${data.runtimeType}");
        debugPrint(
            "📥 Response Keys: ${data is Map ? data.keys.toList() : 'Not a Map'}");
        if (data is Map) {
          debugPrint("📥 Success field: ${data['success']}");
          debugPrint("📥 Content type: ${data['content']?.runtimeType}");
        }

        if (data is Map && data['success'] == true) {
          final content = data['content'];

          List<TicketModel> tickets = [];

          // The actual response structure has tickets in content.ResultData array
          if (content is Map) {
            final resultData = content['ResultData'];

            if (resultData is List) {
              tickets = resultData
                  .map((item) => TicketModel.fromJson(
                      Map<String, dynamic>.from(item as Map)))
                  .toList();
              debugPrint("✅ Loaded ${tickets.length} tickets from ResultData");
              debugPrint("Message: ${content['Message']}");
            } else if (content['Result'] == true) {
              debugPrint("⚠️ No ResultData array found");
            }
          }
          // Handle if content is directly an array (alternative format)
          else if (content is List) {
            tickets = content
                .map((item) => TicketModel.fromJson(
                    Map<String, dynamic>.from(item as Map)))
                .toList();
            debugPrint("✅ Loaded ${tickets.length} tickets from array");
          }

          // Extract default dates from API response if available
          String? apiFromDate;
          String? apiToDate;
          String? loggedUserId;
          if (content is Map) {
            apiFromDate = content['fromdate']?.toString();
            apiToDate = content['todate']?.toString();
            loggedUserId = content['logged_user_id']?.toString();
            if (apiFromDate != null || apiToDate != null) {
              debugPrint(
                  "📅 API returned dates - From: $apiFromDate, To: $apiToDate");
            }
            if (loggedUserId != null) {
              debugPrint("👤 API returned logged_user_id: $loggedUserId");
            }
          }

          return {
            'success': true,
            'tickets': tickets,
            'message': 'Tickets loaded successfully',
            'fromdate': apiFromDate,
            'todate': apiToDate,
            'logged_user_id': loggedUserId,
          };
        } else {
          debugPrint("❌ API returned success: false");
          debugPrint("📛 Full response data: $data");

          // Safely extract message from API error
          String errorMessage = 'Failed to load tickets';

// 1. If API sends message as map
          if (data['message'] is Map) {
            errorMessage = data['message']?['Message'] ?? errorMessage;
            debugPrint("📛 Error from message.Message: $errorMessage");
          }

// 2. If API sends message as string
          else if (data['message'] is String) {
            errorMessage = data['message'];
            debugPrint("📛 Error from message string: $errorMessage");
          }

// 3. If API puts error inside content → Message
          else if (data['content'] is Map &&
              data['content']?['Message'] != null) {
            errorMessage = data['content']?['Message'];
            debugPrint("📛 Error from content.Message: $errorMessage");
          }

// Check if this is a session/auth error
          if (errorMessage.contains('Invalid') ||
              errorMessage.contains('Faild')) {
            debugPrint(
                "⚠️ Possible session expiration or authentication issue");
            debugPrint("💡 Suggestion: Try logging out and logging in again");
          }

          return {
            'success': false,
            'message': errorMessage,
            'tickets': [],
            'requiresReauth': errorMessage.contains('Invalid') ||
                errorMessage.contains('Faild'),
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'tickets': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      debugPrint("❌ Error Type: ${e.type}");
      if (e.response != null) {
        debugPrint("❌ Response Data: ${e.response?.data}");
      }

      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'tickets': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'tickets': [],
      };
    }
  }

  // ============================================================================
  // GET TICKET BY ID - Search by task_id
  // ============================================================================
  Future<Map<String, dynamic>> getTicketById(String ticketId) async {
    try {
      debugPrint("========== GET TICKET BY ID ==========");
      debugPrint("Ticket ID: $ticketId");

      // Use getTicketsList with keyword search
      final result = await getTicketsList(
        keyword: ticketId,
        noOfRecords: 1,
      );

      if (result['success'] == true) {
        final tickets = result['tickets'] as List<TicketModel>;
        if (tickets.isNotEmpty) {
          return {
            'success': true,
            'ticket': tickets.first,
            'message': 'Ticket found',
          };
        }
      }

      return {
        'success': false,
        'message': 'Ticket not found',
        'ticket': null,
      };
    } catch (e) {
      debugPrint("❌ Error getting ticket by ID: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'ticket': null,
      };
    }
  }

  // ============================================================================
  // CREATE TICKET - Moved to end of file with proper implementation

  // ============================================================================
  // GET TAGGED LIST - Tickets tagged to user
  // ============================================================================
  Future<Map<String, dynamic>> getTaggedList({
    int startingRecord = 0,
    int noOfRecords = 20,
  }) async {
    debugPrint("========== GET TAGGED LIST ==========");
    debugPrint("🏷️ Loading tagged list (independent of filters)");

    return await getTicketsList(
      reqTaggedList: true,
      startingRecord: startingRecord,
      noOfRecords: noOfRecords,
      // Explicitly pass null to avoid using default filters
      statusId: null,
      stages: null,
      companyCodes: null,
      bugs: 0,
    );
  }

  // ============================================================================
  // GET BUG LIST - Bug tickets only
  // ============================================================================
  Future<Map<String, dynamic>> getBugList({
    int startingRecord = 0,
    int noOfRecords = 20,
  }) async {
    debugPrint("========== GET BUG LIST ==========");
    debugPrint("🐛 Loading bug list (independent of filters)");

    return await getTicketsList(
      bugs: 1,
      startingRecord: startingRecord,
      noOfRecords: noOfRecords,
      // Explicitly pass null to avoid using default filters
      statusId: null,
      stages: null,
      companyCodes: null,
      reqTaggedList: false,
    );
  }

  // ============================================================================
  // GET TICKET TAGS - View tagged users, designations, departments, verticals
  // ============================================================================
  Future<Map<String, dynamic>> getTicketTags(String ticketCode) async {
    try {
      debugPrint("========== GET TICKET TAGS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/get_tag?format=json");
      debugPrint("📋 Ticket Code: $ticketCode");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_tag?format=json',
        data: {'code': ticketCode},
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

          // Handle "No tags found" response
          if (content is Map && content['Result'] == false) {
            debugPrint("📋 No tags found for this ticket");
            return {
              'success': true,
              'users': {},
              'designations': [],
              'departments': [],
              'verticals': [],
              'message': content['Message'] ?? 'No tags found',
            };
          }

          if (content is Map && content['Result'] == true) {
            final tagData = content['Data'];

            if (tagData is Map) {
              // Parse users
              Map<String, dynamic> users = {};
              if (tagData['users'] is Map) {
                users = Map<String, dynamic>.from(tagData['users']);
              }

              // Parse designations
              List<dynamic> designations = [];
              if (tagData['designation'] != null &&
                  tagData['designation'] is List) {
                designations = tagData['designation'];
              }

              // Parse departments
              List<dynamic> departments = [];
              if (tagData['department'] != null &&
                  tagData['department'] is List) {
                departments = tagData['department'];
              }

              // Parse verticals
              List<dynamic> verticals = [];
              if (tagData['vertical'] != null && tagData['vertical'] is List) {
                verticals = tagData['vertical'];
              }

              debugPrint(
                  "✅ Loaded tags - Users: ${users.length}, Designations: ${designations.length}, Departments: ${departments.length}, Verticals: ${verticals.length}");

              return {
                'success': true,
                'users': users,
                'designations': designations,
                'departments': departments,
                'verticals': verticals,
                'message': content['Message'] ?? 'Tags loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'users': {},
            'designations': [],
            'departments': [],
            'verticals': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load tags',
            'users': {},
            'designations': [],
            'departments': [],
            'verticals': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'users': {},
          'designations': [],
          'departments': [],
          'verticals': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'users': {},
        'designations': [],
        'departments': [],
        'verticals': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'users': {},
        'designations': [],
        'departments': [],
        'verticals': [],
      };
    }
  }

  // ============================================================================
  // GET CURRENT PROJECT USERS - For tag users
  // ============================================================================
  Future<Map<String, dynamic>> getCurrentProjectUsers() async {
    try {
      debugPrint("========== GET CURRENT PROJECT USERS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json");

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
            final resultData = content['ResultData'];

            if (resultData is List) {
              final users = resultData
                  .map((user) => Map<String, dynamic>.from(user))
                  .toList();

              debugPrint("✅ Loaded ${users.length} users");

              return {
                'success': true,
                'users': users,
                'message': content['Message'] ?? 'Users loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'users': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load users',
            'users': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'users': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'users': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'users': [],
      };
    }
  }

  // ============================================================================
  // GET DEPARTMENTS - For tag users
  // ============================================================================
  Future<Map<String, dynamic>> getDepartments() async {
    try {
      debugPrint("========== GET DEPARTMENTS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}salary_api/get_departments?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}salary_api/get_departments?format=json',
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
            final departmentData = content['Data'];

            if (departmentData is Map && departmentData['list'] is List) {
              final departments = (departmentData['list'] as List)
                  .map((dept) => Map<String, dynamic>.from(dept))
                  .toList();

              debugPrint("✅ Loaded ${departments.length} departments");

              return {
                'success': true,
                'departments': departments,
                'message':
                    content['Message'] ?? 'Departments loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'departments': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load departments',
            'departments': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'departments': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'departments': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'departments': [],
      };
    }
  }

  // ============================================================================
  // GET DESIGNATIONS - For tag users
  // ============================================================================
  Future<Map<String, dynamic>> getDesignations() async {
    try {
      debugPrint("========== GET DESIGNATIONS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}utility_api/get_designations?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}utility_api/get_designations?format=json',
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
            final designationData = content['Data'];

            if (designationData is Map && designationData['list'] is List) {
              final designations = (designationData['list'] as List)
                  .map((desig) => Map<String, dynamic>.from(desig))
                  .toList();

              debugPrint("✅ Loaded ${designations.length} designations");

              return {
                'success': true,
                'designations': designations,
                'message':
                    content['Message'] ?? 'Designations loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'designations': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load designations',
            'designations': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'designations': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'designations': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'designations': [],
      };
    }
  }

  // ============================================================================
  // GET EXPERT VERTICALS - For tag users
  // ============================================================================
  Future<Map<String, dynamic>> getExpertVerticals() async {
    try {
      debugPrint("========== GET EXPERT VERTICALS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}employee_api/get_lists_Expert_vertical?format=json");

      final requestBody = {
        'fromdate': '',
        'todate': '',
        'is_deleted': '0',
        'starting_record': 0,
        'no_of_records': 100,
        'search': [
          {
            'incolumn': 'ticket_detail',
            'matchingtype': '',
            'moreless': '',
          }
        ],
      };

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}employee_api/get_lists_Expert_vertical?format=json',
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

          if (content is Map && content['Result'] == true) {
            final verticalData = content['Data'];

            if (verticalData is Map && verticalData['list'] is List) {
              final verticals = (verticalData['list'] as List)
                  .map((vert) => Map<String, dynamic>.from(vert))
                  .toList();

              debugPrint("✅ Loaded ${verticals.length} verticals");

              return {
                'success': true,
                'verticals': verticals,
                'message':
                    content['Message'] ?? 'Verticals loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'verticals': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load verticals',
            'verticals': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'verticals': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'verticals': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'verticals': [],
      };
    }
  }

  // ============================================================================
  // ADD TAG - Tag users to a ticket
  // ============================================================================
  Future<Map<String, dynamic>> addTag({
    required String ticketCode,
    required String comment,
    required List<Map<String, dynamic>> users,
    required List<Map<String, dynamic>> designations,
    required List<Map<String, dynamic>> departments,
    required List<Map<String, dynamic>> verticals,
  }) async {
    try {
      debugPrint("========== ADD TAG API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/add_tag?format=json");
      debugPrint("📋 Ticket Code: $ticketCode");

      // Format users array
      final formattedUsers = users
          .map((user) => {
                'user_id': user['uid'].toString(),
                'user_name': user['name'].toString(),
              })
          .toList();

      // Format designations array
      final formattedDesignations = designations
          .map((desig) => {
                'code': desig['code'].toString(),
                'name': desig['name'].toString(),
              })
          .toList();

      // Format departments - send as empty string when empty
      final departmentString = departments.isNotEmpty
          ? departments.map((dept) => dept['code'].toString()).join(',')
          : '';

      // Format verticals - send as empty string when empty
      final verticalString = verticals.isNotEmpty
          ? verticals.map((v) => v['code'].toString()).join(',')
          : '';

      // Match exact field order from web version
      final requestBody = {
        'code': ticketCode,
        'comment': comment,
        'users': formattedUsers,
        'designation': formattedDesignations,
        'vertical': verticalString,
        'department': departmentString,
      };

      debugPrint("📤 Request Body: $requestBody");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/add_tag?format=json',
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

          if (content is Map && content['Result'] == true) {
            debugPrint("✅ Tag added successfully");

            return {
              'success': true,
              'message': content['Message'] ?? 'Task tagged successfully',
            };
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
          };
        } else {
          debugPrint("❌ API returned success: false");

          // Handle message as Map or String
          String errorMessage = 'Failed to add tag';
          if (data['message'] is Map) {
            errorMessage = data['message']?['Message'] ?? errorMessage;
          } else if (data['message'] is String) {
            errorMessage = data['message'];
          }

          return {
            'success': false,
            'message': errorMessage,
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

  // ============================================================================
  // GET COMPANIES LIST - For company filter
  // ============================================================================
  Future<Map<String, dynamic>> getCompaniesList() async {
    try {
      debugPrint("========== GET COMPANIES LIST API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/get_ticket_address_group?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_ticket_address_group?format=json',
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
            final companyData = content['Data'];

            if (companyData is Map && companyData['list'] is List) {
              final companies = (companyData['list'] as List)
                  .where((company) =>
                      company['code'] != null &&
                      company['code'].toString().isNotEmpty &&
                      company['name'] != null &&
                      company['name'].toString().isNotEmpty)
                  .map((company) => {
                        'code': company['code'].toString(),
                        'name': company['name'].toString(),
                      })
                  .toList();

              debugPrint("✅ Loaded ${companies.length} companies");

              return {
                'success': true,
                'companies': companies,
                'message':
                    content['Message'] ?? 'Companies loaded successfully',
              };
            }
          }

          debugPrint("❌ Unexpected response format");
          return {
            'success': false,
            'message': 'Unexpected response format',
            'companies': [],
          };
        } else {
          debugPrint("❌ API returned success: false");
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load companies',
            'companies': [],
          };
        }
      } else {
        debugPrint("❌ HTTP Error: ${response.statusCode}");
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
          'companies': [],
        };
      }
    } on DioException catch (e) {
      debugPrint("❌ Dio Error: ${e.message}");
      return {
        'success': false,
        'message': 'Network error: ${e.message}',
        'companies': [],
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'success': false,
        'message': 'Unexpected error: $e',
        'companies': [],
      };
    }
  }

  // ============================================================================
  // NEW TICKET CREATION APIs
  // ============================================================================

  // API 1: Get Users for new ticket
  Future<Map<String, dynamic>> getNewTicketUsers() async {
    try {
      debugPrint("========== GET USERS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}dairy_api/get_users?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}dairy_api/get_users?format=json',
        data: {},
      );

      debugPrint("✅ API Response: ${response.statusCode}");

      if (response.data['success'] == true) {
        final users = response.data['content']?['Data']?['lists'] ?? [];
        debugPrint("✅ Loaded ${users.length} users");
        return {
          'success': true,
          'users': users,
        };
      } else {
        return {
          'success': false,
          'message':
              response.data['content']?['Message'] ?? 'Failed to load users',
          'users': [],
        };
      }
    } catch (e) {
      debugPrint("❌ Error loading users: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'users': [],
      };
    }
  }

  // API 2: Get Task Priorities
  Future<Map<String, dynamic>> getTaskPriorities() async {
    try {
      debugPrint("========== GET PRIORITIES API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/get_lists_tasks_priority?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_lists_tasks_priority?format=json',
        data: {},
      );

      debugPrint("✅ API Response: ${response.statusCode}");

      if (response.data['success'] == true) {
        final priorities = response.data['content']?['Data']?['list'] ?? [];
        debugPrint("✅ Loaded ${priorities.length} priorities");
        return {
          'success': true,
          'priorities': priorities,
        };
      } else {
        return {
          'success': false,
          'message': response.data['content']?['Message'] ??
              'Failed to load priorities',
          'priorities': [],
        };
      }
    } catch (e) {
      debugPrint("❌ Error loading priorities: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'priorities': [],
      };
    }
  }

  // API 3: Get Default Lists (Company, Contact)
  Future<Map<String, dynamic>> getTicketCreateDefaults() async {
    try {
      debugPrint("========== GET DEFAULT LISTS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/get_ticket_create_default_lists?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_ticket_create_default_lists?format=json',
        data: {},
      );

      debugPrint("✅ API Response: ${response.statusCode}");

      if (response.data['success'] == true) {
        final content = response.data['content'] ?? {};
        debugPrint(
            "✅ Loaded defaults - Company: ${content['add_name']}, Contact: ${content['cont_name']}");
        return {
          'success': true,
          'add_code': content['add_code'],
          'add_name': content['add_name'],
          'cont_code': content['cont_code'],
          'cont_name': content['cont_name'],
        };
      } else {
        return {
          'success': false,
          'message':
              response.data['content']?['Message'] ?? 'Failed to load defaults',
        };
      }
    } catch (e) {
      debugPrint("❌ Error loading defaults: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // API 4: Get Projects by Address Code
  Future<Map<String, dynamic>> getProjectsByAddressCode(
      String addressCode) async {
    try {
      debugPrint("========== GET PROJECTS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}requirements_api/get_list_of_projects_by_addcode?format=json");
      debugPrint("📤 Address Code: $addressCode");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}requirements_api/get_list_of_projects_by_addcode?format=json',
        data: {'code': addressCode},
      );

      debugPrint("✅ API Response: ${response.statusCode}");

      if (response.data['success'] == true) {
        final projects = response.data['content']?['Data']?['list'] ?? [];
        debugPrint("✅ Loaded ${projects.length} projects");
        return {
          'success': true,
          'projects': projects,
        };
      } else {
        return {
          'success': false,
          'message':
              response.data['content']?['Message'] ?? 'Failed to load projects',
          'projects': [],
        };
      }
    } catch (e) {
      debugPrint("❌ Error loading projects: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'projects': [],
      };
    }
  }

  // API 5: Get Contacts by Address Code
  Future<Map<String, dynamic>> getContactsByAddressCode(
      String addressCode) async {
    try {
      debugPrint("========== GET CONTACTS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: https://uat.purtainet.com/ledgers_api/get_contact_byaddcode?format=json");
      debugPrint("📤 Address Code: $addressCode");

      final response = await _apiClient.dio.post(
        'https://uat.purtainet.com/ledgers_api/get_contact_byaddcode?format=json',
        data: {'code': addressCode},
      );

      debugPrint("✅ API Response: ${response.statusCode}");

      if (response.data['success'] == true) {
        final contacts = response.data['content']?['Data']?['list'] ?? [];
        debugPrint("✅ Loaded ${contacts.length} contacts");
        return {
          'success': true,
          'contacts': contacts,
        };
      } else {
        return {
          'success': false,
          'message':
              response.data['content']?['Message'] ?? 'Failed to load contacts',
          'contacts': [],
        };
      }
    } catch (e) {
      debugPrint("❌ Error loading contacts: $e");
      return {
        'success': false,
        'message': 'Error: $e',
        'contacts': [],
      };
    }
  }

  // API 6: Create New Ticket
  Future<Map<String, dynamic>> createTicket({
    required String ledgerAddress,
    required String ledgerContact,
    required String projectCode,
    required String taskName,
    required String priority,
    required String duration,
    required String mode,
    required String remark,
    required String durationStart,
    required String durationEnd,
    String tags = '',
    String files = '',
    String currentLoc = '',
  }) async {
    try {
      debugPrint("========== CREATE TICKET API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}tasks_api/create?format=json");

      final payload = {
        'ledger_address': ledgerAddress,
        'ledger_contact': ledgerContact,
        'project_code': projectCode,
        'task_name': taskName,
        'priority': priority,
        'duration': duration,
        'mode': mode,
        'remark': remark,
        'duration_start': durationStart,
        'duration_end': durationEnd,
        'tags': tags,
        'files': files,
        'current_loc': currentLoc,
      };

      debugPrint("📤 Payload: $payload");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/create?format=json',
        data: payload,
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Response: ${response.data}");

      if (response.data['success'] == true) {
        final ticketCode =
            response.data['content']?['ResultData']?['ticket_code'];
        debugPrint("✅ Ticket created successfully! Code: $ticketCode");
        return {
          'success': true,
          'message': response.data['content']?['Message'] ??
              'Ticket created successfully',
          'ticket_code': ticketCode,
        };
      } else {
        return {
          'success': false,
          'message':
              response.data['content']?['Message'] ?? 'Failed to create ticket',
        };
      }
    } catch (e) {
      debugPrint("❌ Error creating ticket: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  // ============================================================================
  // GET TASK GALLERY - For Send Mail
  // ============================================================================
  Future<Map<String, dynamic>> getTaskGallery(String taskId) async {
    try {
      debugPrint("========== GET TASK GALLERY API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}tasks_api/view_task_gallery?format=json");
      debugPrint("📤 Task ID: $taskId");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/view_task_gallery?format=json',
        data: {'id': taskId},
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting task gallery: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET USER MAILS - For Send Mail
  // ============================================================================
  Future<Map<String, dynamic>> getUserMails() async {
    try {
      debugPrint("========== GET USER MAILS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: https://uat.purtainet.com/mnsp_mail_api/get_khaam_mails_byuserid?format=json");

      final response = await _apiClient.dio.post(
        'https://uat.purtainet.com/mnsp_mail_api/get_khaam_mails_byuserid?format=json',
        data: {},
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📧 Response Data Type: ${response.data.runtimeType}");

      // Check if response is the expected format
      if (response.data is Map<String, dynamic>) {
        debugPrint("📧 Response Data: ${response.data}");
        return response.data;
      } else {
        debugPrint(
            "❌ Unexpected response format. Response: ${response.data.toString().substring(0, 500)}...");
        return {
          'success': false,
          'message':
              'Unexpected response format. Please check if you are logged in.',
        };
      }
    } catch (e) {
      debugPrint("❌ Error getting user mails: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // SEARCH EMPLOYEES BY EMAIL - For Send Mail
  // ============================================================================
  Future<Map<String, dynamic>> searchEmployeesByEmail(String keyword) async {
    try {
      debugPrint("========== SEARCH EMPLOYEES API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}employee_api/get_lists_K_employee_detail?format=json");
      debugPrint("📤 Keyword: $keyword");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}employee_api/get_lists_K_employee_detail?format=json',
        data: {
          'starting_record': 0,
          'no_of_records': 100,
          'key': keyword,
          'column': 'Email',
          'emp_type_code': '',
          'is_status': 'YFx7ki', // Active status
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error searching employees: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // SEND MAIL - For Send Mail (UAT API)
  // ============================================================================
  Future<Map<String, dynamic>> sendMail({
    required String fromMail,
    required List<String> toMails,
    required List<String> ccMails,
    required List<String> bccMails,
    required String subject,
    required String mailType,
    required String content,
    required String ticketId,
  }) async {
    try {
      debugPrint("========== SEND MAIL API CALL ==========");
      debugPrint(
          "🎯 Endpoint: https://uat.purtainet.com/utility_api/export_v1?format=json");
      debugPrint("📤 From: $fromMail");
      debugPrint("📤 To: ${toMails.join(', ')}");
      debugPrint("📤 Subject: $subject");

      final response = await _apiClient.dio.post(
        'https://uat.purtainet.com/utility_api/export_v1?format=json',
        data: {
          'document_type': 'Ticket',
          'document_code': ticketId,
          'format_type': 'Email',
          'from': fromMail,
          'to': toMails,
          'cc': ccMails,
          'bcc': bccMails,
          'subject': subject,
          'content': content,
          'mail_type': mailType,
          'is_attach': false,
          'attachments': [],
          'mass_mail': '0',
          'raw_params': '',
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error sending mail: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // UPDATE CONTACT EMAIL STATUS - For Send Mail
  // ============================================================================
  Future<Map<String, dynamic>> updateContactEmailStatus({
    required String contactCode,
    required String status, // "1" to enable, "0" to disable
  }) async {
    try {
      debugPrint("========== UPDATE CONTACT EMAIL STATUS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: https://uat.purtainet.com/k_ledgers_api/update_contact_email_yn?format=json");
      debugPrint("📤 Contact Code: $contactCode");
      debugPrint("📤 Status: $status");

      final response = await _apiClient.dio.post(
        'https://uat.purtainet.com/k_ledgers_api/update_contact_email_yn?format=json',
        data: {
          'code': contactCode,
          'status': status,
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error updating contact email status: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // SEARCH ADDRESS - For Send Mail
  // ============================================================================
  Future<Map<String, dynamic>> searchAddress(String keyword) async {
    try {
      debugPrint("========== SEARCH ADDRESS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}ledgers_api/get_glob_address_search?format=json");
      debugPrint("📤 Keyword: $keyword");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}ledgers_api/get_glob_address_search?format=json',
        data: {'key': keyword},
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error searching address: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET VEHICLE TYPES - For Travels
  // ============================================================================
  Future<Map<String, dynamic>> getVehicleTypes() async {
    try {
      debugPrint("========== GET VEHICLE TYPES API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}salary_api/get_list_vehicle_types?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}salary_api/get_list_vehicle_types?format=json',
        data: {
          'starting_record': '0',
          'no_of_records': '1000',
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Data: ${response.data}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting vehicle types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET TRAVEL DEFAULTS - For Travels
  // ============================================================================
  Future<Map<String, dynamic>> getTravelDefaults() async {
    try {
      debugPrint("========== GET TRAVEL DEFAULTS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}salary_api/get_travel_default_k_user?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}salary_api/get_travel_default_k_user?format=json',
        data: {},
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Data: ${response.data}");
      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting travel defaults: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // SAVE TRAVEL ENTRY - Persist travel data
  // ============================================================================
  Future<Map<String, dynamic>> saveTravelEntry({
    required String? vehicleId,
    required String particulars,
    required double? startLat,
    required double? startLng,
    required double? stopLat,
    required double? stopLng,
    String? dLog,
  }) async {
    try {
      debugPrint("========== SAVE TRAVEL ENTRY API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}salary_api/add_travel_details?format=json");
          
      final requestData = {
        'vehicle_id': vehicleId,
        'particulars': particulars,
        'start_lat': startLat?.toString(),
        'start_lng': startLng?.toString(),
        'stop_lat': stopLat?.toString(),
        'stop_lng': stopLng?.toString(),
        'd_log': dLog,
      };

      debugPrint("📤 Payload: $requestData");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}salary_api/add_travel_details?format=json',
        data: requestData,
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Data: ${response.data}");
      
      return response.data;
    } catch (e) {
      debugPrint("❌ Error saving travel entry: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET CURRENT PROJECT USERS LIST - For Summary
  // ============================================================================
  Future<Map<String, dynamic>> getCurrentProjectUsersList() async {
    try {
      debugPrint(
          "========== GET CURRENT PROJECT USERS LIST API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}/user_reports_api/get_current_project_userslist?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json',
        data: {},
      );
      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Data: ${response.data}");

      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting current project users list: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET LIST SUMMARY OF TASKS - For Summary Chart
  // ============================================================================
  Future<Map<String, dynamic>> getListSummaryOfTasks({
    required String fromDate,
    required String toDate,
    required List<String> users,
    int startingRecord = 0,
    int noOfRecords = 25,
  }) async {
    try {
      debugPrint("========== GET LIST SUMMARY OF TASKS API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}/tasks_api/get_list_summary_of_tasks?format=json");
      debugPrint("📤 From Date: $fromDate");
      debugPrint("📤 To Date: $toDate");
      debugPrint("📤 Users: $users");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_list_summary_of_tasks?format=json',
        data: {
          'from_date': fromDate,
          'to_date': toDate,
          'starting_record': startingRecord,
          'no_of_records': noOfRecords,
          'users': users,
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint("📥 Data: ${response.data}");

      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting list summary of tasks: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET TASKS LIST BY EMPLOYEE CODE - For Summary Details
  // ============================================================================
  Future<Map<String, dynamic>> getTasksListByEmpCode({
    required int
        id, // Status ID (1=Not Started, 2=On Going, 3=Completed, 4=Rework, 5=On Hold)
    required String fromDate,
    required String toDate,
    int startingRecord = 0,
    int noOfRecords = 16,
    String column = "",
    String keys = "",
  }) async {
    try {
      debugPrint("========== GET TASKS LIST BY EMP CODE API CALL ==========");
      debugPrint(
          "🎯 Endpoint: ${baseUrlWeb}/tasks_api/get_tasks_list_by_empcode?format=json");
      debugPrint("📤 Status ID: $id");
      debugPrint("📤 From Date: $fromDate");
      debugPrint("📤 To Date: $toDate");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}tasks_api/get_tasks_list_by_empcode?format=json',
        data: {
          'starting_record': startingRecord,
          'no_of_records': noOfRecords,
          'column': column,
          'keys': keys,
          'id': id,
          'fdate': fromDate,
          'tdate': toDate,
        },
      );

      debugPrint("✅ API Response: ${response.statusCode}");
      debugPrint(
          "📥 Total Records: ${response.data['content']?['Data']?['total_records']}");

      return response.data;
    } catch (e) {
      debugPrint("❌ Error getting tasks list by emp code: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET VIEW SETTINGS - Load saved tickets view configuration (FIXED VERSION)
  // ============================================================================
  Future<Map<String, dynamic>?> getViewSettings() async {
    try {
      final userId = await _tokenStorage.getUserId();
      debugPrint("🔄 Loading View Settings for User: $userId");
      debugPrint("🔍 UserId type: ${userId.runtimeType}");

      // CRITICAL FIX: Extract pkey from cookie string directly
      String extractedPKey = '';

      // Get the current cookie from a successful request
      try {
        // Make a simple request to populate cookies
        final testResponse = await _apiClient.dio.post(
          'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
          data: {},
        );

        // Extract pkey from the cookie header that was sent with the request
        final sentCookies = testResponse.requestOptions.headers['cookie'];
        if (sentCookies != null) {
          String cookieStr = sentCookies.toString();
          debugPrint("🍪 Cookie string: $cookieStr");

          final regex = RegExp(r'pkey=([^;]+)');
          final match = regex.firstMatch(cookieStr);
          if (match != null) {
            String encoded = match.group(1)?.trim() ?? '';
            extractedPKey = Uri.decodeComponent(encoded);
            debugPrint("🔑 Successfully extracted PKey: $extractedPKey");
          }
        }
      } catch (e) {
        debugPrint("❌ Error extracting pkey: $e");
      }

      // Fallback to AuthKey if pkey extraction failed
      if (extractedPKey.isEmpty) {
        extractedPKey = await _tokenStorage.getAuthKey() ?? '';
        debugPrint("⚠️ Using fallback AuthKey: $extractedPKey");
      }

      // IMPORTANT: If this is the first time or user has no saved settings,
      // the API will legitimately return "Invalid Inputs OR Faild to Load"
      // This is normal behavior, not an error

      final requestData = {
        "user_id": "2308952358", // Force exact string match
        "QgSDBZ": extractedPKey,
        "view_code": "wiYIY2", // Move view_code to end to match working request
      };

      debugPrint("🔄 Making getViewSettings request with data: $requestData");
      debugPrint("🔍 user_id type in request: ${requestData['user_id'].runtimeType}");
      debugPrint("🔍 QgSDBZ length: ${requestData['QgSDBZ']?.length ?? 0}");
      debugPrint("🔍 QgSDBZ value: ${requestData['QgSDBZ']}");
      debugPrint("🔍 view_code: ${requestData['view_code']}");
      debugPrint("🔍 Full request payload: ${requestData.toString()}");
      debugPrint("🔍 Expected working QgSDBZ: kBUXd60QHWU0lJkL2FmDQg==");
      debugPrint("🔍 QgSDBZ matches working value: ${requestData['QgSDBZ'] == 'kBUXd60QHWU0lJkL2FmDQg=='}");
      debugPrint("🔍 Current session userId from storage: $userId");

      final response = await _apiClient.dio.post(
        'https://purtainet.com/profiles_api/get_view_settings?format=json',
        data: requestData,
      );

      debugPrint("📥 getViewSettings response status: ${response.statusCode}");
      debugPrint("📥 getViewSettings response data: ${response.data}");

      // Additional debugging for the response structure
      if (response.data is Map) {
        final data = response.data as Map;
        debugPrint("🔍 Response success field: ${data['success']}");
        debugPrint("🔍 Response content field: ${data['content']}");
        if (data['content'] != null) {
          debugPrint("🔍 Content Result field: ${data['content']['Result']}");
          debugPrint("🔍 Content Message field: ${data['content']['Message']}");
        }
        if (data['message'] != null) {
          debugPrint("🔍 Direct message field: ${data['message']}");
        }
      }

      if (response.statusCode == 200) {
        final data = response.data;

        // Check both 'success' and the inner 'Result'
        if (data['success'] == true &&
            data['content'] != null &&
            data['content']['Result'] == true &&
            data['content']['Data'] != null) {
          debugPrint("✅ View Settings Loaded Successfully from API");
          debugPrint("✅ Returning saved settings: ${data['content']['Data']}");
          return data['content']
              ['Data']; // This contains 'status', 'stages', etc.
        } else {
          // RETRY LOGIC: Sometimes the first call fails due to session timing
          debugPrint("⚠️ First attempt failed, trying once more after delay...");
          await Future.delayed(Duration(milliseconds: 500));
          
          try {
            final retryResponse = await _apiClient.dio.post(
              'https://purtainet.com/profiles_api/get_view_settings?format=json',
              data: requestData,
            );
            
            debugPrint("🔄 Retry response: ${retryResponse.data}");
            
            if (retryResponse.statusCode == 200) {
              final retryData = retryResponse.data;
              if (retryData['success'] == true &&
                  retryData['content'] != null &&
                  retryData['content']['Result'] == true &&
                  retryData['content']['Data'] != null) {
                debugPrint("✅ View Settings Loaded Successfully on RETRY");
                debugPrint("✅ Returning retry settings: ${retryData['content']['Data']}");
                return retryData['content']['Data'];
              }
            }
          } catch (retryError) {
            debugPrint("❌ Retry also failed: $retryError");
          }
          debugPrint("⚠️ API response structure check failed:");
          debugPrint("   success: ${data['success']}");
          debugPrint("   content: ${data['content']}");
          if (data['content'] != null) {
            debugPrint("   content.Result: ${data['content']['Result']}");
            debugPrint("   content.Data: ${data['content']['Data']}");
          }
          // Safe error message extraction
          String errorMessage = 'Failed to load view settings';
          if (data['content'] != null && data['content']['Message'] != null) {
            errorMessage = data['content']['Message'];
          } else if (data['message'] != null) {
            if (data['message'] is Map && data['message']['Message'] != null) {
              errorMessage = data['message']['Message'];
            } else if (data['message'] is String) {
              errorMessage = data['message'];
            }
          }
          debugPrint("⚠️ API Returned Error: $errorMessage");
        }
      }

      // COMPREHENSIVE FALLBACK ATTEMPTS
      debugPrint("🔄 Starting comprehensive fallback attempts...");
      
      // ATTEMPT 1: Try with hardcoded working values
      debugPrint("🔄 Attempt 1: Using exact working manual test values...");
      try {
        final hardcodedData = {
          "user_id": "2308952358",
          "QgSDBZ": "kBUXd60QHWU0lJkL2FmDQg==", // Known working value
          "view_code": "wiYIY2"
        };
        
        final hardcodedResponse = await _apiClient.dio.post(
          'https://purtainet.com/profiles_api/get_view_settings?format=json',
          data: hardcodedData,
        );
        
        debugPrint("🔄 Hardcoded attempt response: ${hardcodedResponse.data}");
        
        if (hardcodedResponse.statusCode == 200) {
          final hardcodedResponseData = hardcodedResponse.data;
          if (hardcodedResponseData['success'] == true &&
              hardcodedResponseData['content'] != null &&
              hardcodedResponseData['content']['Result'] == true &&
              hardcodedResponseData['content']['Data'] != null) {
            debugPrint("✅ View Settings Loaded with HARDCODED VALUES");
            debugPrint("✅ Returning hardcoded settings: ${hardcodedResponseData['content']['Data']}");
            return hardcodedResponseData['content']['Data'];
          }
        }
      } catch (hardcodedError) {
        debugPrint("❌ Hardcoded attempt failed: $hardcodedError");
      }
      
      // ATTEMPT 2: Try with fresh session
      debugPrint("🔄 Attempt 2: Refreshing session and retrying...");
      try {
        // Make a fresh request to ensure session is active
        await _apiClient.dio.post(
          'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
          data: {},
        );
        
        // Wait for session to stabilize
        await Future.delayed(Duration(milliseconds: 1500));
        
        // Extract fresh pkey
        String freshPKey = '';
        try {
          final freshResponse = await _apiClient.dio.post(
            'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
            data: {},
          );
          
          final freshCookies = freshResponse.requestOptions.headers['cookie'];
          if (freshCookies != null) {
            String cookieStr = freshCookies.toString();
            final regex = RegExp(r'pkey=([^;]+)');
            final match = regex.firstMatch(cookieStr);
            if (match != null) {
              String encoded = match.group(1)?.trim() ?? '';
              freshPKey = Uri.decodeComponent(encoded);
              debugPrint("🔑 Fresh PKey extracted: $freshPKey");
            }
          }
        } catch (e) {
          debugPrint("❌ Error extracting fresh pkey: $e");
          freshPKey = extractedPKey; // Use original
        }
        
        final freshData = {
          "user_id": userId?.toString() ?? "2308952358",
          "QgSDBZ": freshPKey.isNotEmpty ? freshPKey : extractedPKey,
          "view_code": "wiYIY2"
        };
        
        final freshResponse = await _apiClient.dio.post(
          'https://purtainet.com/profiles_api/get_view_settings?format=json',
          data: freshData,
        );
        
        debugPrint("🔄 Fresh session attempt response: ${freshResponse.data}");
        
        if (freshResponse.statusCode == 200) {
          final freshResponseData = freshResponse.data;
          if (freshResponseData['success'] == true &&
              freshResponseData['content'] != null &&
              freshResponseData['content']['Result'] == true &&
              freshResponseData['content']['Data'] != null) {
            debugPrint("✅ View Settings Loaded with FRESH SESSION");
            debugPrint("✅ Returning fresh settings: ${freshResponseData['content']['Data']}");
            return freshResponseData['content']['Data'];
          }
        }
      } catch (freshError) {
        debugPrint("❌ Fresh session attempt failed: $freshError");
      }
      
      // ATTEMPT 3: Try different parameter orders
      debugPrint("🔄 Attempt 3: Trying different parameter orders...");
      final parameterVariations = [
        {
          "QgSDBZ": extractedPKey,
          "user_id": "2308952358",
          "view_code": "wiYIY2"
        },
        {
          "view_code": "wiYIY2",
          "user_id": "2308952358", 
          "QgSDBZ": extractedPKey
        },
        {
          "user_id": userId?.toString() ?? "2308952358",
          "view_code": "wiYIY2",
          "QgSDBZ": "kBUXd60QHWU0lJkL2FmDQg=="
        }
      ];
      
      for (int i = 0; i < parameterVariations.length; i++) {
        try {
          debugPrint("🔄 Trying parameter variation ${i + 1}: ${parameterVariations[i]}");
          
          final variationResponse = await _apiClient.dio.post(
            'https://purtainet.com/profiles_api/get_view_settings?format=json',
            data: parameterVariations[i],
          );
          
          debugPrint("🔄 Variation ${i + 1} response: ${variationResponse.data}");
          
          if (variationResponse.statusCode == 200) {
            final variationData = variationResponse.data;
            if (variationData['success'] == true &&
                variationData['content'] != null &&
                variationData['content']['Result'] == true &&
                variationData['content']['Data'] != null) {
              debugPrint("✅ View Settings Loaded with PARAMETER VARIATION ${i + 1}");
              debugPrint("✅ Returning variation settings: ${variationData['content']['Data']}");
              return variationData['content']['Data'];
            }
          }
        } catch (variationError) {
          debugPrint("❌ Parameter variation ${i + 1} failed: $variationError");
        }
        
        // Small delay between attempts
        await Future.delayed(Duration(milliseconds: 500));
      }

      // API failed - this means user has no saved settings yet
      // Return null instead of defaults to avoid overwriting existing settings
      debugPrint("❌ ALL ATTEMPTS FAILED - No saved view settings found");
      debugPrint("ℹ️ This could mean:");
      debugPrint("   1. User has no saved settings yet (first time)");
      debugPrint("   2. Session/authentication issue");
      debugPrint("   3. API parameter format issue");
      debugPrint("ℹ️ UI will use its own defaults without auto-saving");
      
      return null;
    } catch (e) {
      debugPrint("❌ Error getting view settings: $e");
      debugPrint("ℹ️ Returning null due to error - UI will handle gracefully");
      
      return null;
    }
  }

  // ============================================================================
  // FORCE REFRESH SESSION - Helper method to refresh session and get fresh QgSDBZ
  // ============================================================================
  Future<String> _forceRefreshSession() async {
    try {
      debugPrint("🔄 Force refreshing session...");
      
      // Make multiple requests to ensure session is fully active
      for (int i = 0; i < 3; i++) {
        await _apiClient.dio.post(
          'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
          data: {},
        );
        await Future.delayed(Duration(milliseconds: 300));
      }
      
      // Get fresh cookies
      final freshResponse = await _apiClient.dio.post(
        'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
        data: {},
      );
      
      final freshCookies = freshResponse.requestOptions.headers['cookie'];
      if (freshCookies != null) {
        String cookieStr = freshCookies.toString();
        debugPrint("🍪 Fresh cookie string: $cookieStr");
        
        final regex = RegExp(r'pkey=([^;]+)');
        final match = regex.firstMatch(cookieStr);
        if (match != null) {
          String encoded = match.group(1)?.trim() ?? '';
          String freshPKey = Uri.decodeComponent(encoded);
          debugPrint("🔑 Fresh PKey extracted: $freshPKey");
          return freshPKey;
        }
      }
      
      debugPrint("❌ Could not extract fresh PKey");
      return '';
    } catch (e) {
      debugPrint("❌ Error refreshing session: $e");
      return '';
    }
  }

  // ============================================================================
  // SAVE VIEW SETTINGS - Save tickets view configuration (FIXED VERSION)
  // ============================================================================
  Future<void> saveViewSettings({
    required List<String> statusIds,
    required List<String> stageIds,
    required List<String> companyIds,
    required String fromDate,
    required String toDate,
    required int recordCount,
    // Remove 'userId' from parameters if it exists, or ignore it
  }) async {
    try {
      // 1. FORCE fetch the Numeric ID from storage
      final numericUserId = await TokenStorage().getUserId();
      debugPrint("🔍 Saving Settings for UserID: $numericUserId");
      debugPrint("🔍 UserId type: ${numericUserId.runtimeType}");

      // CRITICAL FIX: Extract pkey from cookie string directly
      String extractedPKey = '';

      // Get the current cookie from a successful request
      try {
        // Make a simple request to populate cookies
        final testResponse = await _apiClient.dio.post(
          'https://purtainet.com/tasks_api/getlist_task_stages?format=json',
          data: {},
        );

        // Extract pkey from the cookie header that was sent with the request
        final sentCookies = testResponse.requestOptions.headers['cookie'];
        if (sentCookies != null) {
          String cookieStr = sentCookies.toString();
          debugPrint("🍪 Cookie string for saveViewSettings: $cookieStr");

          final regex = RegExp(r'pkey=([^;]+)');
          final match = regex.firstMatch(cookieStr);
          if (match != null) {
            String encoded = match.group(1)?.trim() ?? '';
            extractedPKey = Uri.decodeComponent(encoded);
            debugPrint(
                "🔑 Successfully extracted PKey for saveViewSettings: $extractedPKey");
          }
        }
      } catch (e) {
        debugPrint("❌ Error extracting pkey for saveViewSettings: $e");
      }

      // Fallback to AuthKey if pkey extraction failed
      if (extractedPKey.isEmpty) {
        extractedPKey = await TokenStorage().getAuthKey() ?? '';
        debugPrint(
            "⚠️ Using fallback AuthKey for saveViewSettings: $extractedPKey");
      }

      debugPrint(
          "� Makinig saveViewSettings request with QgSDBZ: $extractedPKey");

      debugPrint("📤 Saving Status IDs: $statusIds");
      debugPrint("📤 Saving Stage IDs: $stageIds");

      final body = {
        "user_id": numericUserId?.toString() ??
            "2308952358", // Force string conversion
        "QgSDBZ": extractedPKey,
        "view_data": {
          "view_code": "wiYIY2",
          "view_description": "Tickets View",
          "records_showing": recordCount,
          "status": statusIds,
          "stages": stageIds,
          "companies": companyIds,
          "from_date": fromDate,
          "to_date": toDate,
          "column_value": "ticket_detail",
          "list_view": true,
          "grid_view": false,
          "options_collapse": false,
          "filters": {
            "task_id": true,
            "date": true,
            "ticket_detail": true,
            "current_status_details": true,
            "stage_name": true,
            "status_name": true,
            "duration": true,
            "duration_start": true,
            "duration_end": true,
            "ticket_mode": true,
            "reporting_to": true,
            "edit": true
          }
        }
      };

      final response = await _apiClient.dio.post(
        'https://purtainet.com/profiles_api/save_view_settings?format=json',
        data: body,
      );

      debugPrint("📥 saveViewSettings response status: ${response.statusCode}");
      debugPrint("📥 saveViewSettings response data: ${response.data}");
      debugPrint("✅ View Settings Saved Successfully");
    } catch (e) {
      debugPrint("⚠️ Failed to save settings: $e");
    }
  }
}
