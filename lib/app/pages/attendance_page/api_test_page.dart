import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/attendance_service.dart';
import 'package:purta_i_net/services/api_client.dart';
import 'package:purta_i_net/constant.dart';
import 'package:dio/dio.dart';

import 'package:universal_html/html.dart' as html_dom;

/// API Test Page - For debugging the monthly logs API
class ApiTestPage extends StatefulWidget {
  const ApiTestPage({super.key});

  @override
  State<ApiTestPage> createState() => _ApiTestPageState();
}

class _ApiTestPageState extends State<ApiTestPage> {
  final AttendanceService _attendanceService = AttendanceService();
  final ApiClient _apiClient = ApiClient();
  
  String _empCode = 'kAIJTD'; // Default employee code
  String _fromDate = '2025-12-01';
  String _toDate = '2025-12-31';
  String _dateFormat = 'yyyy-MM-dd'; // Options: yyyy-MM-dd, d-M-yyyy, dd-MM-yyyy
  String _paramFormat = 'fromdate'; // Options: fromdate, from_date, fdate
  bool _useStringPagination = true;
  
  String _response = '';
  bool _isLoading = false;

  Future<void> _testAPI() async {
    setState(() {
      _isLoading = true;
      _response = 'Testing...';
    });

    try {
      // Format dates based on selection
      String formattedFromDate = _fromDate;
      String formattedToDate = _toDate;
      
      if (_dateFormat == 'd-M-yyyy') {
        final from = DateTime.parse(_fromDate);
        final to = DateTime.parse(_toDate);
        formattedFromDate = '${from.day}-${from.month}-${from.year}';
        formattedToDate = '${to.day}-${to.month}-${to.year}';
      } else if (_dateFormat == 'dd-MM-yyyy') {
        final from = DateTime.parse(_fromDate);
        final to = DateTime.parse(_toDate);
        formattedFromDate = '${from.day.toString().padLeft(2, '0')}-${from.month.toString().padLeft(2, '0')}-${from.year}';
        formattedToDate = '${to.day.toString().padLeft(2, '0')}-${to.month.toString().padLeft(2, '0')}-${to.year}';
      }

      // Build payload based on selections
      final payload = <String, dynamic>{
        _paramFormat: formattedFromDate,
        _paramFormat == 'fromdate' ? 'todate' : (_paramFormat == 'from_date' ? 'to_date' : 'tdate'): formattedToDate,
        'emp_code': _empCode,
      };

      if (_useStringPagination) {
        payload['starting_record'] = '0';
        payload['no_of_records'] = '100';
      } else {
        payload['starting_record'] = 0;
        payload['no_of_records'] = 100;
      }

      debugPrint('🧪 Testing with payload: $payload');

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}employee_api/get_lists_k_emp_leave_details?format=json',
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      setState(() {
        _response = '''
✅ SUCCESS!
Status Code: ${response.statusCode}

Payload Sent:
${_formatJson(payload)}

Response:
${_formatJson(response.data)}
''';
      });
    } catch (e) {
      setState(() {
        _response = '''
❌ ERROR!
$e
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testAttendanceDetailsAPI() async {
    setState(() {
      _isLoading = true;
      _response = 'Testing get_attendance_details_bymonth...';
    });

    try {
      final date = DateTime.parse(_fromDate);
      final month = date.month;
      final year = date.year;

      final payload = {
        "month": month,
        "year": year,
        "emp_code": _empCode,
      };

      debugPrint('🧪 Testing with payload: $payload');

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}dailylogs_api/get_attendance_details_bymonth?format=json',
        data: FormData.fromMap(payload),
        options: Options(
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      setState(() {
        _response = '''
✅ SUCCESS (AttendanceDetails)!
Status Code: ${response.statusCode}

Payload Sent:
${_formatJson(payload)}

Response:
${_formatJson(response.data)}
''';
      });
    } catch (e) {
      String errorDetails = e.toString();
      if (e is DioException) {
         errorDetails += '\nResponse: ${e.response?.data}';
      }
      setState(() {
        _response = '''
❌ ERROR (AttendanceDetails)!
$errorDetails
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testSegmentURL() async {
    setState(() {
      _isLoading = true;
      _response = 'Testing Segment Based URLs...';
    });

    try {
      final date = DateTime.parse(_fromDate);
      final month = date.month;
      final year = date.year;

      // Try Pattern A: /month/year/emp_code
      final urlA = '${baseUrlWeb}dailylogs_api/get_attendance_details_bymonth/$month/$year/$_empCode?format=json';
      
      // Try Pattern B: /year/month/emp_code (Standard CI pattern)
      final urlB = '${baseUrlWeb}dailylogs_api/get_attendance_details_bymonth/$year/$month/$_empCode?format=json';

      debugPrint('🧪 Testing Segment URL A: $urlA');
      
      var response = await _apiClient.dio.get(urlA);
      
      if (response.statusCode == 200 && response.data.toString().contains('Invalid Inputs')) {
         debugPrint('🧪 URL A failed. Testing Segment URL B: $urlB');
         response = await _apiClient.dio.get(urlB);
      }

      setState(() {
        _response = '''
✅ SUCCESS (Segment URL)!
Final Status Code: ${response.statusCode}

Last URL Tested: ${response.realUri}

Response:
${_formatJson(response.data)}
''';
      });
    } catch (e) {
       String errorDetails = e.toString();
      if (e is DioException) {
         errorDetails += '\nResponse: ${e.response?.data}';
      }
      setState(() {
        _response = '''
❌ ERROR (Segment URL)!
$errorDetails
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testCalendarJSONView() async {
     setState(() {
      _isLoading = true;
      _response = 'Testing Web View with ?format=json...';
    });

    try {
       final date = DateTime.parse(_fromDate);
       final year = date.year;
       final month = date.month;

       // Attempting to hit the VIEW url but asking for JSON
       // dailylogs/attendance_calender/2025/12/kAIJTD?format=json
       final url = '${baseUrlWeb}dailylogs/attendance_calender/$year/$month/$_empCode?format=json';
       
       debugPrint('🧪 Testing GET JSON View: $url');

       final response = await _apiClient.dio.get(
         url,
         options: Options(
           responseType: ResponseType.json, // Expecting JSON
           headers: {
             'Accept': 'application/json',
           }
         ),
       );

       setState(() {
        _response = '''
✅ SUCCESS (JSON View)!
Status Code: ${response.statusCode}
URL: $url

Response Data:
${_formatJson(response.data)}
''';
      });

    } catch (e) {
       setState(() {
        _response = '''
❌ ERROR (JSON View)!
$e
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _testDetailsWithCodeParam() async {
    setState(() {
      _isLoading = true;
      _response = 'Testing details with param "code" instead of "emp_code"...';
    });

    try {
      final date = DateTime.parse(_fromDate);
      final month = date.month;
      final year = date.year;

      final payload = {
        "month": month,
        "year": year,
        "code": _empCode, // Changed from emp_code
      };

      debugPrint('🧪 Testing "code" param payload: $payload');

      final response = await _apiClient.dio.post(
        '${baseUrlWeb}dailylogs_api/get_attendance_details_bymonth?format=json',
        data: FormData.fromMap(payload),
        options: Options(
          headers: {
            'Accept': 'application/json',
          },
        ),
      );

      setState(() {
        _response = '''
✅ SUCCESS (Code Param)!
Status Code: ${response.statusCode}

Payload Sent:
${_formatJson(payload)}

Response:
${_formatJson(response.data)}
''';
      });
    } catch (e) {
      String errorDetails = e.toString();
      if (e is DioException) {
         errorDetails += '\nResponse: ${e.response?.data}';
      }
      setState(() {
        _response = '''
❌ ERROR (Code Param)!
$errorDetails
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }


  Future<void> _testWebGet() async {
    setState(() {
      _isLoading = true;
      _response = 'Testing Web GET & Scraping Data...';
    });

    try {
      final date = DateTime.parse(_fromDate);
      final year = date.year;
      final month = date.month;

      // URL found to return the rendered HTML
      final url = '${baseUrlWeb}dailylogs/attendance_calender/$year/$month/$_empCode';

      debugPrint('🧪 Testing GET (Scraping): $url');

      final response = await _apiClient.dio.get(
        url,
        options: Options(
          responseType: ResponseType.plain,
          headers: {
             // Mimic a browser to ensure we get the full HTML
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.9',
          }
        ),
      );

      final String htmlContent = response.data.toString();
      
      // PARSING LOGIC
      final parser = html_dom.DomParser();
      final document = parser.parseFromString(htmlContent, 'text/html');
      
      // Find all day cells. 
      // Based on HTML snippet: div class="mnsp-text-primary mnsp-bg-hover-light pointer p-2"
      final dayCells = document.querySelectorAll('div.mnsp-text-primary.mnsp-bg-hover-light.pointer.p-2');

      final List<Map<String, dynamic>> extractedLogs = [];

      for (var cell in dayCells) {
        try {
          // 1. Extract Day Number
          // Structure: <p class="mb-0 text-center"> 1 <span...>
          final dayText = cell.querySelector('p.text-center')?.text ?? '';
          // Regex to find the number at the start of the string
          final dayMatch = RegExp(r'^\s*(\d+)').firstMatch(dayText.trim());
          final dayNumber = dayMatch != null ? int.parse(dayMatch.group(1)!) : null;

          if (dayNumber == null) continue;

          // 2. Extract Status
          // Structure: <span class="mb-0 pull-right badge" ...>Present</span>
          final statusElement = cell.querySelector('.badge.pull-right');
          String status = statusElement?.text?.trim() ?? '';
          
          // 3. Extract Log ID (for editing) or Date ID (for adding)
          // Edit: <i ng-click="editDaillog($event)" id="wDLjZ9" ...>
          // Add: <i ng-click="addDailylog($event)" id="kAIJTD_2025-12-14..." ...>
          final editIcon = cell.querySelector('i.fa-pencil');
          final addIcon = cell.querySelector('i.fa-plus');
          
          String? logId = editIcon?.id;
          String? addId = addIcon?.id;

          // 4. Extract Times
          // Structure: <i class="fa fa-clock-o"></i> 08:47 am </span> - <span><span ...>07:09 pm</span>
          // This is a bit unstructured, usually in a <p> tag.
          // We can grab all text from the cell and regex for times.
          final fullText = cell.text ?? '';
          final timeMatch = RegExp(r'(\d{2}:\d{2}\s?[ap]m)\s*-\s*(\d{2}:\d{2}\s?[ap]m)', caseSensitive: false).firstMatch(fullText);
          
          String? startTime;
          String? endTime;
          if (timeMatch != null) {
            startTime = timeMatch.group(1);
            endTime = timeMatch.group(2);
          }

          extractedLogs.add({
            'day': dayNumber,
            'status': status,
            'logId': logId,
            'addId': addId,
            'startTime': startTime,
            'endTime': endTime,
            'isPresent': status.toLowerCase().contains('present'),
          });

        } catch (e) {
          debugPrint("Error parsing cell: $e");
        }
      }

      // Sort by day
      extractedLogs.sort((a, b) => (a['day'] as int).compareTo(b['day'] as int));

      setState(() {
        _response = '''
✅ SCRAPE SUCCESS!
Found ${extractedLogs.length} day entries.

Sample Data (First 5):
${extractedLogs.take(5).map((e) => e.toString()).join('\n')}

Sample Data (Last 5):
${extractedLogs.skip(extractedLogs.length - 5).map((e) => e.toString()).join('\n')}
''';
      });

    } catch (e) {
      setState(() {
        _response = '''
❌ ERROR (Scraping)!
$e
''';
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _formatJson(dynamic data) {
    try {
      return data.toString().replaceAll(', ', ',\n  ');
    } catch (e) {
      return data.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Test - Monthly Logs'),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Employee Code:', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: TextEditingController(text: _empCode),
              onChanged: (v) => _empCode = v,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            
            const Text('From Date (yyyy-MM-dd):', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: TextEditingController(text: _fromDate),
              onChanged: (v) => _fromDate = v,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            
            const Text('To Date (yyyy-MM-dd):', style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: TextEditingController(text: _toDate),
              onChanged: (v) => _toDate = v,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            
            const Text('Date Format:', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _dateFormat,
              isExpanded: true,
              items: ['yyyy-MM-dd', 'd-M-yyyy', 'dd-MM-yyyy']
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (v) => setState(() => _dateFormat = v!),
            ),
            const SizedBox(height: 16),
            
            const Text('Parameter Format:', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _paramFormat,
              isExpanded: true,
              items: ['fromdate', 'from_date', 'fdate']
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (v) => setState(() => _paramFormat = v!),
            ),
            const SizedBox(height: 16),
            
            SwitchListTile(
              title: const Text('Use String Pagination'),
              subtitle: const Text('"0" vs 0'),
              value: _useStringPagination,
              onChanged: (v) => setState(() => _useStringPagination = v),
            ),
            const SizedBox(height: 24),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testAPI,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Leave Details API', style: TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testAttendanceDetailsAPI,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple.shade700,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Attendance Details (Month/Year)', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testSegmentURL,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Segment URL (/month/year...)', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testCalendarJSONView,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Calendar View (?format=json)', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testDetailsWithCodeParam,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Details (Param "code")', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _testWebGet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Test Scraping & Parsing', style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 24),
            
            const Divider(),
            const Text('Response:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                _response.isEmpty ? 'No response yet. Click "Test API" to start.' : _response,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
