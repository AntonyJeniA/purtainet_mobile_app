import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';
import 'package:intl/intl.dart'; 
import 'package:universal_html/html.dart' as html_dom;
import 'dart:convert'; // For JSON encoding


class AttendanceService {
  static final AttendanceService _instance = AttendanceService._internal();
  final ApiClient _apiClient = ApiClient();

  factory AttendanceService() => _instance;

  AttendanceService._internal();

  // ============================================================================
  // GET SUPERVISORS (Employees)
  // ============================================================================
  Future<Map<String, dynamic>> getSupervisors() async {
    try {
      debugPrint("========== GET SUPERVISORS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}employee_api/get_employees?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}employee_api/get_employees?format=json',
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content is Map && content['Data'] is Map && content['Data']['list'] is List) {
            final list = List<Map<String, dynamic>>.from(
                content['Data']['list'].map((item) => Map<String, dynamic>.from(item)));
            return {'success': true, 'data': list};
          }
        }
      }
      return {'success': false, 'message': 'Failed to load supervisors', 'data': []};
    } catch (e) {
      debugPrint("❌ Error getting supervisors: $e");
      return {'success': false, 'message': 'Error: $e', 'data': []};
    }
  }

  // ============================================================================
  // GET PROJECTS
  // ============================================================================
  Future<Map<String, dynamic>> getProjects() async {
    try {
      debugPrint("========== GET PROJECTS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}utility_api/get_projects?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}utility_api/get_projects?format=json',
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content is Map && content['Data'] is Map && content['Data']['list'] is List) {
            final list = List<Map<String, dynamic>>.from(
                content['Data']['list'].map((item) => Map<String, dynamic>.from(item)));
            return {'success': true, 'data': list};
          }
        }
      }
      return {'success': false, 'message': 'Failed to load projects', 'data': []};
    } catch (e) {
      debugPrint("❌ Error getting projects: $e");
      return {'success': false, 'message': 'Error: $e', 'data': []};
    }
  }

  // ============================================================================
  // GET WORK TYPES
  // ============================================================================
  Future<Map<String, dynamic>> getWorkTypes() async {
    try {
      debugPrint("========== GET WORK TYPES API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}bd_api/get_K_worktype?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}bd_api/get_K_worktype?format=json',
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content is Map && content['Data'] is Map && content['Data']['list'] is List) {
            final list = List<Map<String, dynamic>>.from(
                content['Data']['list'].map((item) => Map<String, dynamic>.from(item)));
            return {'success': true, 'data': list};
          }
        }
      }
      return {'success': false, 'message': 'Failed to load work types', 'data': []};
    } catch (e) {
      debugPrint("❌ Error getting work types: $e");
      return {'success': false, 'message': 'Error: $e', 'data': []};
    }
  }

  // ============================================================================
  // GET DAILY LOG DEFAULTS
  // ============================================================================
  Future<Map<String, dynamic>> getDailyLogDefaults() async {
    try {
      debugPrint("========== GET DAILY LOG DEFAULTS API CALL ==========");
      debugPrint("🎯 Endpoint: ${baseUrlWeb}dailylogs_api/get_defaults_k_user?format=json");

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}dailylogs_api/get_defaults_k_user?format=json',
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          if (content is Map && content['Data'] is Map) {
            return {
              'success': true,
              'data': Map<String, dynamic>.from(content['Data']),
              'message': content['Message'] ?? 'Defaults loaded successfully'
            };
          }
        }
      }
      return {'success': false, 'message': 'Failed to load defaults', 'data': null};
    } catch (e) {
      debugPrint("❌ Error getting defaults: $e");
      return {'success': false, 'message': 'Error: $e', 'data': null};
    }
  }

  // ============================================================================
  // START DAILY LOG
  // ============================================================================
  Future<Map<String, dynamic>> startDailyLog({
    required String supervisorCode,
    required String projectCode,
    required String workTypeCode,
    required String startLocation,
    required String plannedForWork,
    required String shiftCode,
  }) async {
    try {
      debugPrint("========== START DAILY LOG API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/start_K_daily_log_user?format=json';
      debugPrint("🎯 Endpoint: $url");

      final payload = {
        "supervisor_code": supervisorCode,
        "project_code": projectCode,
        "worktype_code": workTypeCode,
        "att_startloc": startLocation,
        "planned_for_work": plannedForWork,
        "shift_code": shiftCode,
      };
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

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          return {
            'success': true,
            'message': content['Message'] ?? 'Started Successfully'
          };
        }
      }
      return {'success': false, 'message': 'Failed to start work'};
    } catch (e) {
      debugPrint("❌ Error starting daily log: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
  // ============================================================================
  // GET ATTENDANCE CALENDAR
  // ============================================================================
  Future<Map<String, dynamic>> getAttendanceCalendar({
    required String year,
    required String month,
    required String empCode,
  }) async {
    try {
      debugPrint("========== GET ATTENDANCE CALENDAR API CALL ==========");
      final url = '${baseUrlWeb}dailylogs/attendance_calender/$year/$month/$empCode?format=json';
      debugPrint("🎯 Endpoint: $url");

      final response = await _apiClient.dio.get(
        url,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': response.data};
      }
      return {'success': false, 'message': 'Failed to load calendar'};
    } catch (e) {
      debugPrint("❌ Error getting calendar: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET ATTENDANCE DETAILS BY MONTH - Correct endpoint from UAT
  // ============================================================================
  Future<Map<String, dynamic>> getAttendanceDetailsByMonthApi({
    required int month,
    required int year,
    required String empCode,
    int isApproved = 0,
  }) async {
    try {
      debugPrint("========== GET ATTENDANCE DETAILS BY MONTH API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_attendance_details_bymonth?format=json';
      debugPrint("🎯 Endpoint: $url");

      final payload = {
        "month": month,
        "year": year,
        "emp_code": empCode,
        // "is_approved": isApproved, // Removing to fetch ALL records
      };
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: FormData.fromMap(payload), // Changed to FormData
        options: Options(
          // contentType: Headers.jsonContentType, // Remove JSON content type
          headers: {
            // 'Content-Type': 'application/json', // Let Dio set the correct multipart/form-data boundary
            'Accept': 'application/json',
          },
        ),
      );

      debugPrint("📥 Response Status: ${response.statusCode}");
    //   debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content'],
          };
        } else {
          return {
            'success': false,
            'message': data['content']?['Message'] ?? 'Failed to load attendance details',
          };
        }
      }
      return {'success': false, 'message': 'Failed to load attendance details'};
    } catch (e) {
      debugPrint("❌ Error getting attendance details by month: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET ATTENDANCE DETAILS BY MONTH (SCRAPING FALLBACK)
  // ============================================================================
  Future<Map<String, dynamic>> getAttendanceDetailsByMonth({
    required int month,
    required int year,
    required String empCode,
    int isApproved = 0,
  }) async {
     try {
      debugPrint("========== GET ATTENDANCE DETAILS BY MONTH (WEB SCRAPING) ==========");
      final url = '${baseUrlWeb}dailylogs/attendance_calender/$year/$month/$empCode';
      debugPrint("🎯 Endpoint: $url");

      final response = await _apiClient.dio.get(
        url,
        options: Options(
          responseType: ResponseType.plain,
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.9',
          }
        ),
      );

      final String htmlContent = response.data.toString();
      
      // Parse HTML
      final parser = html_dom.DomParser();
      final document = parser.parseFromString(htmlContent, 'text/html');
      
      // Broadened selector: Future days might not have 'pointer' or 'mnsp-bg-hover-light' classes
      // But they likely still have 'mnsp-text-primary' and 'p-2'
      // 1. Selector Strategy: Find all day number elements (p.text-center) and get their parent div.
      // This is more robust than relying on classes of the container which might change for future/past days.
      // Scan all table cells instead of relying on specific classes like p.text-center which might be missing on holidays
      final cells = document.querySelectorAll('td');
      final List<Map<String, dynamic>> extractedLogs = [];

      for (var cell in cells) {
         // Verify it's a day cell by checking if it contains a day number at the start
         final cellText = cell.text?.trim() ?? '';
         if (cellText.isEmpty) continue;

         // Look for 1-2 digits that are not followed by a colon (to avoid matching times like 09:00)
         // And can be anywhere in the text (handling prefixes like "Today 16")
         final dayMatch = RegExp(r'\b(\d{1,2})\b(?!\:)').firstMatch(cellText);
         if (dayMatch == null) continue; // Not a day cell
         
         final dayNumber = int.parse(dayMatch.group(1)!);
         // sanity check: day must be valid
         if (dayNumber < 1 || dayNumber > 31) continue;

          // 2. Extract Status
          // Structure usually: <span class="... badge ...">Present</span>
          // Use a simpler selector to ensure we catch it
          final statusElement = cell.querySelector('span.badge');
          String status = statusElement?.text?.trim() ?? '';
          
          // Debugging
          if (dayNumber == 1) {
             debugPrint("Day 1 Status Element found: ${statusElement != null}, Text: '$status'");
          }
          
          // 3. Extract Log ID
          final editIcon = cell.querySelector('i.fa-pencil');
          String? logId = editIcon?.id;

          // 4. Extract Times
          // "08:47 am - 07:09 pm"
          // Also check title attributes for hidden holiday text
          final titleText = cell.getAttribute('title') ?? cell.querySelector('div')?.getAttribute('title') ?? '';
          final fullText = (cell.text ?? '') + ' ' + titleText; // Combine visible text and title text
          
          final timeMatch = RegExp(r'(\d{2}:\d{2}\s?[ap]m)\s*-\s*(\d{2}:\d{2}\s?[ap]m)', caseSensitive: false).firstMatch(fullText);
          
          String startTime = '';
          String endTime = '';
          if (timeMatch != null) {
            startTime = timeMatch.group(1) ?? '';
            endTime = timeMatch.group(2) ?? '';
          }

          // Fallback 2: Check for specific keywords in full text if status still empty or generic
          final lowerText = fullText.toLowerCase();
          if (lowerText.contains('casual leave')) status = 'On Casual Leave';
          if (lowerText.contains('sick leave')) status = 'On Sick Leave';
          if (lowerText.contains('absent')) status = 'Absent';
          if (lowerText.contains('weekly off')) status = 'Weekly Off';
          if (lowerText.contains('compensatory')) status = 'Compensatory Off (Paid)';
          if (lowerText.contains('holiday')) status = 'Holiday';
          if (lowerText.contains('christmas')) status = 'Christmas';



          // Fallback: If status is empty but we have times, and it's NOT one of the above statuses, assume "Present"
          // We check the specific statuses to avoid overwriting them with "Present" if they happen to have times (unlikely but safe)
          if (status.isEmpty && startTime.isNotEmpty) {
            status = 'Present';
          }
          
          // Force Holiday logic if text contains specific holiday names even if badge is missing
          if (status.isEmpty) {
             if (fullText.toLowerCase().contains('christmas')) status = 'Christmas';
             if (fullText.toLowerCase().contains('diwali')) status = 'Diwali';
             if (fullText.toLowerCase().contains('pongal')) status = 'Pongal';
          }


          // Format Date: "dd-MMM-yyyy" (e.g., "05-Dec-2025")
          final dt = DateTime(year, month, dayNumber);
          final formattedDate = DateFormat('dd-MMM-yyyy').format(dt);

          extractedLogs.add({
            'date': formattedDate,         // For UI matching
            'att_type': status,            // Map Status to att_type
            'status_code': '',             // Not available from scrape
            'start_time': startTime,       // Map to start_time
            'end_time': endTime,           // Map to end_time
            'log_id': logId,
            'is_late': fullText.toLowerCase().contains('late') ? 'true' : 'false', // Simple check for Late badge/text
          });
          



      }

      // Sort
      extractedLogs.sort((a, b) {
           // Parse back to compare
           // This simple sort relies on the order they were found which is usually correct for calendar grids
           return 0; 
      });

      debugPrint("✅ Scraped ${extractedLogs.length} records");

      // Scrape Summary Data
      Map<String, String> summaryData = {};
      try {
        // Try finding the specific summary container by text if class selector fails
        var summaryContainer = document.querySelector('div.card-body.p-2.text-center.text-white');
        
        // Fallback: Look for any element containing specific summary text
        if (summaryContainer == null) {
           final headers = document.querySelectorAll('th, td, div');
           for (var h in headers) {
             if (h.text?.contains('Attendance of Emp Code') == true) {
               summaryContainer = h;
               break;
             }
           }
        }

        if (summaryContainer != null) {
           // Extract paragraphs <p> as lines
           final paragraphs = summaryContainer.querySelectorAll('p');
           
           // Legend text to ignore
           final ignoredTexts = [
             'Extra Hours Worked',
             'Openning/Closing Stock Updated',
             'Half Day Present',
             'Holiday',
             'Approved Log',
             'Unapproved Log'
           ];

           int lineCount = 0;
           bool stopAdding = false;
           
           void addLine(String text) {
              if (stopAdding) return;
              if (text.isEmpty) return;
              
              // Filter out Angular artifacts
              if (text.contains('{{') || text.contains('}}')) return;
              
              // Filter out time ranges misidentified as summary lines (e.g. 08:47 am - 07:09 pm)
              if (RegExp(r'\d{2}:\d{2}\s*[ap]m', caseSensitive: false).hasMatch(text)) return;

              // Clean up: Remove '||' and extra spaces
              text = text.replaceAll('||', '').trim();
              if (text.isEmpty) return;
              
              // Check if strictly ignored
              if (ignoredTexts.contains(text)) return;
              
              // Check if it's just legend keys
              if (!text.contains(':') && !text.contains('-') && text.length < 50) {
                 return;
              }

              summaryData['line_$lineCount'] = text;
              lineCount++;
              
              // Stop constraint requested by user
              if (text.toLowerCase().contains('total on leave without intimation')) {
                stopAdding = true;
              }
           }

           if (paragraphs.isNotEmpty) {
             for (var p in paragraphs) {
                // Get direct text or nested text. innerText handles <br> better often.
                // Replace <br> with newline first to be sure
                String rawhtml = p.innerHtml ?? '';
                String cleanhtml = rawhtml.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
                // Remove tags
                String text = cleanhtml.replaceAll(RegExp(r'<[^>]*>'), '');
                
                // Split by newlines or '||'
                final parts = text.split(RegExp(r'\n|\|\|'));
                
                for (var part in parts) {
                  addLine(part.trim());
                }
             }
           } else {
               // Fallback
               final text = summaryContainer.text?.trim() ?? '';
               final lines = text.split(RegExp(r'\n|\|\|'));
               for (var l in lines) {
                  addLine(l);
               }
           }
        } 
      } catch (e) {
        debugPrint("Error scraping summary: $e");
      }

      // Construct Response Structure expected by MonthlyLogsPage
      // Wrapper: { 'success': true, 'data': { 'list': [...], 'summary': {...} } }
      return {
        'success': extractedLogs.isNotEmpty, 
        'data': {
            'list': extractedLogs,
            'summary': summaryData
        } 
      };

    } catch (e) {
      debugPrint("❌ Error scraping attendance: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET ATTENDANCE BY YEAR CALENDAR - Full calendar with all statuses
  // ============================================================================
  Future<Map<String, dynamic>> getAttendanceByYearCalendar({
    required String empCode,
    required String year,
  }) async {
    try {
      debugPrint("========== GET ATTENDANCE BY YEAR CALENDAR API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/get_attendancebyyear_calander?format=json';
      debugPrint("🎯 Endpoint: $url");

      final payload = {
        "code": empCode,
        "year": year,
      };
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
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {
            'success': true,
            'data': data['content'],
          };
        } else {
          return {
            'success': false,
            'message': data['content']?['Message'] ?? 'Failed to load calendar',
          };
        }
      }
      return {'success': false, 'message': 'Failed to load calendar'};
    } catch (e) {
      debugPrint("❌ Error getting attendance by year calendar: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // END DAILY LOG
  // ============================================================================
  Future<Map<String, dynamic>> endDailyLog({
    required String dCode,
    required String endLocation,
    required String workCompleted,
    required String plannedForWork,
  }) async {
    try {
      debugPrint("========== END DAILY LOG API CALL ==========");
      final url = '${baseUrlWeb}dailylogs_api/end_K_daily_log_user?format=json';
      debugPrint("🎯 Endpoint: $url");

      final payload = {
        "d_code": dCode,
        "att_endloc": endLocation,
        "work_completed": workCompleted,
        "planned_for_work": plannedForWork,
      };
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

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          final content = data['content'];
          return {
            'success': true,
            'message': content['Message'] ?? 'Ended Successfully'
          };
        }
      }
      return {'success': false, 'message': 'Failed to end work'};
    } catch (e) {
      debugPrint("❌ Error ending daily log: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET ATTENDANCE TYPES (Status Codes & Colors)
  // ============================================================================
  Future<Map<String, dynamic>> getAttendanceTypes() async {
    try {
      debugPrint("========== GET ATTENDANCE TYPES API CALL ==========");
      final url = '${baseUrlWeb}salary_api/get_attendance_type?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Content-Type': 'application/json'},
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
           // Structure: content -> Data -> list
           final content = data['content'];
           if (content != null && content['Data'] != null && content['Data']['list'] != null) {
             return {'success': true, 'data': content['Data']['list']};
           }
        }
      }
      return {'success': false, 'data': []};
    } catch (e) {
      debugPrint("❌ Error getting attendance types: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET EMPLOYEE LEAVE DETAILS (Calendar Data)
  // ============================================================================
  Future<Map<String, dynamic>> getEmployeeLeaveDetails({
    required String fromDate, // Format: d-M-yyyy
    required String toDate,   // Format: d-M-yyyy
    required String empCode,
  }) async {
    try {
      debugPrint("========== GET EMPLOYEE LEAVE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}employee_api/get_lists_k_emp_leave_details?format=json';
      
      final payload = {
        "from_date": fromDate, 
        "to_date": toDate,     
        "emp_code": empCode,
      };
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {'Content-Type': 'application/json'},
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map && data['success'] == true) {
          return {'success': true, 'data': data['content']};
        }
      }
      return {'success': false, 'message': 'Failed to load leave details'};
    } catch (e) {
      debugPrint("❌ Error getting leave details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET EMPLOYEE DETAILS (For Leave Form)
  // ============================================================================
  Future<Map<String, dynamic>> getEmployeeDetails(String empCode) async {
    try {
      debugPrint("========== GET EMPLOYEE DETAILS API CALL ==========");
      final url = '${baseUrlWeb}employee_api/get_lists_bycode_K_employee_detail?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {'code': empCode},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {'success': true, 'data': response.data['content']['Data']['list']};
      }
      return {'success': false, 'message': 'Failed to load employee details'};
    } catch (e) {
      debugPrint("❌ Error getting employee details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET JOB DESCRIPTION DETAILS (Designation/Dept)
  // ============================================================================
  Future<Map<String, dynamic>> getJobDescriptions(String empCode) async {
    try {
      debugPrint("========== GET JOB DESCRIPTION API CALL ==========");
      final url = '${baseUrlWeb}employee_api/get_jd_details_byempcode?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {'code': empCode},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {'success': true, 'data': response.data['content']['Data']};
      }
      return {'success': false, 'message': 'Failed to load job details'};
    } catch (e) {
      debugPrint("❌ Error getting job details: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET PROFILE PIC (To get self Code & settings)
  // ============================================================================
  Future<Map<String, dynamic>> getProfileDetails() async {
    try {
      debugPrint("========== GET PROFILE PIC API CALL ==========");
      final url = '${baseUrlWeb}profiles_api/get_profile_pic?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {'success': true, 'data': response.data['content']['Content']};
      }
      return {'success': false, 'message': 'Failed to load profile'};
    } catch (e) {
      debugPrint("❌ Error getting profile: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // GET PROJECT USERS (For Tagging)
  // ============================================================================
  Future<Map<String, dynamic>> getProjectUsers() async {
    try {
      debugPrint("========== GET PROJECT USERS API CALL ==========");
      final url = '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json';
      
      final response = await _apiClient.dio.post(
        url,
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {'success': true, 'data': response.data['content']['ResultData']};
      }
      return {'success': false, 'message': 'Failed to load users'};
    } catch (e) {
      debugPrint("❌ Error getting project users: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ============================================================================
  // CREATE LEAVE FORM
  // ============================================================================
  Future<Map<String, dynamic>> createLeaveForm({
    required String applDate,
    required String empCode,
    required String desgCode,
    required String deptCode,
    required String leaveCodeType,
    required String startDate,
    required String endDate,
    required String leaveForDays,
    required String leaveReason,
    required String officeApproved,
    required String officeReason,
    required String portion,
    required List<Map<String, dynamic>> usersArray,
  }) async {
    try {
      debugPrint("========== CREATE LEAVE FORM API CALL ==========");
      final url = '${baseUrlWeb}salary_api/create_K_leave_form?format=json';
      
      final payload = {
        "appl_date": applDate,
        "emp_code": empCode,
        "desg_code": desgCode,
        "dept_code": deptCode,
        "leave_code_type": leaveCodeType,
        "start_date": startDate,
        "end_date": endDate,
        "leave_for_days": leaveForDays,
        "leave_reason": leaveReason,
        "office_approved": officeApproved,
        "office_reason": officeReason,
        "portion": portion,
        "usersarray": usersArray,
      };
      
      debugPrint("📦 Payload (Map): $payload");
      
      // Convert to JSON string
      final jsonString = jsonEncode(payload);
      debugPrint("📦 Payload (JSON): $jsonString");

      final response = await _apiClient.dio.post(
        url,
        data: jsonString,
        options: Options(
          contentType: 'application/json',
          headers: {'Content-Type': 'application/json'},
        ),
      );
      
      debugPrint("✅ Status: ${response.statusCode}");
      debugPrint("📥 Response: ${response.data}");

      // Check response type and handle accordingly
      if (response.statusCode == 200) {
        // Check if it's a JSON success response
        if (response.data is Map && response.data['success'] == true) {
          return {
            'success': true, 
            'message': response.data['content']?['Message'] ?? 'Leave form created successfully'
          };
        } 
        // Check if it's an HTML error response
        else if (response.data is String) {
          final errorText = response.data.toString();
          if (errorText.contains('Error') || errorText.contains('doesn\'t have a default value')) {
            debugPrint("❌ Backend SQL Error: $errorText");
            return {'success': false, 'message': 'Database error - please check leave days calculation'};
          }
        }
      }
      return {'success': false, 'message': 'Failed to create leave form'};
    } catch (e) {
      debugPrint("❌ Error creating leave form: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
