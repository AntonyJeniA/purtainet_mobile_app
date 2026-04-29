import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:purta_i_net/app/services/attendance_service.dart';

class MonthlyLogsPage extends StatefulWidget {
  const MonthlyLogsPage({super.key});

  @override
  State<MonthlyLogsPage> createState() => _MonthlyLogsPageState();
}

class _MonthlyLogsPageState extends State<MonthlyLogsPage> {
  final AttendanceService _attendanceService = AttendanceService();
  bool _isLoading = true;
  DateTime _currentDate = DateTime.now();
  String? _empCode;
  
  // Data State
  List<Map<String, dynamic>> _attendanceTypes = [];
  Map<String, dynamic>? _leaveDetailsSummary;
  List<Map<String, dynamic>> _dailyLogs = [];
  Map<int, Map<String, String>> _calendarData = {}; // Stores calendar status for each day
  Map<String, String> _summaryData = {};
  bool _isSummaryExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Get Employee Code if not already known
      if (_empCode == null) {
        final defaults = await _attendanceService.getDailyLogDefaults();
        if (defaults['success'] == true && defaults['data'] != null) {
          _empCode = defaults['data']['employee_code'];
        }
      }

      if (_empCode != null) {
        // 2. Load Attendance Types (Only once)
        if (_attendanceTypes.isEmpty) {
          final typesRes = await _attendanceService.getAttendanceTypes();
          if (typesRes['success'] == true) {
            _attendanceTypes = List<Map<String, dynamic>>.from(typesRes['data'] ?? []);
          }
        }

        // 3. Load Monthly Attendance Details - Get detailed attendance information
        final calendarRes = await _attendanceService.getAttendanceDetailsByMonth(
          month: _currentDate.month,
          year: _currentDate.year,
          empCode: _empCode!,
          isApproved: 0,
        );

        if (calendarRes['success'] == true) {
          final data = calendarRes['data'];
          debugPrint("📊 Calendar data received: $data");
          
          if (data is Map) {
             // Handle summary if present
             if (data['summary'] != null) {
               _leaveDetailsSummary = Map<String, dynamic>.from(data['summary']);
               try {
                 _summaryData = Map<String, String>.from(data['summary']);
               } catch (e) {
                  debugPrint("Error parsing summary data: $e");
               }
             }
             
             // Handle list - the main attendance data
             if (data['list'] is List) {
               _dailyLogs = List<Map<String, dynamic>>.from(data['list']);
             } else if (data['Data'] is Map && data['Data']['list'] is List) {
               _dailyLogs = List<Map<String, dynamic>>.from(data['Data']['list']);
             } else if (data['Result'] == false) {
               // No records found
               debugPrint("⚠️ ${data['Message']}");
               _dailyLogs = [];
             }
          } else if (data is List) {
             _dailyLogs = List<Map<String, dynamic>>.from(data);
          }
          
          debugPrint("✅ Loaded ${_dailyLogs.length} daily logs");
        } else {
          debugPrint("⚠️ Calendar API failed: ${calendarRes['message']}");
        }
      }
    } catch (e) {
      debugPrint("Error loading monthly logs: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _changeMonth(int delta) {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + delta, 1);
    });
    _loadData(); // Reload data for the new month
  }

  Color _getStatusColor(String? statusCode) {
    // Default colors based on common status codes (Case insensitive check might be safer)
    if (statusCode == null) return Colors.grey;
    
    // Map of code -> Color (You might need to adjust these based on the exact API codes)
    // Based on user provided list:
    // iKTpa0: Present -> Green
    // Yd3yjk: Absent -> Red
    // EeRjP7: Weekly Off -> Orange/Grey
    // IYk8Ft: Holiday -> Purple
    
    switch (statusCode) {
      case 'iKTpa0': // Present
      case '6n09pd': // Paid Leave (maybe green?)
      case 'YPdz4C': // Present (Loss of Pay)
        return Colors.green;
      case 'Yd3yjk': // Absent
      case 'UX6mEr': // On Leave without Intimation
        return Colors.red;
      case 'EeRjP7': // Weekly Off
        return Colors.orange;
      case 'IYk8Ft': // Holiday
        return Colors.blue;
      case 'A55CgQ': // On Sick Leave
      case 'cPeKqX': // On Casual Leave
      case 'Erzi7B': // On Maternity Leave
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getStatusName(String? statusCode) {
    if (statusCode == null) return '';
    final type = _attendanceTypes.firstWhere(
      (t) => t['code'] == statusCode, 
      orElse: () => {'name': ''}
    );
    return type['name'] ?? '';
  }

  Color? _getStatusColorByName(String? attType) {
    if (attType == null) return null;
    
    switch (attType.toLowerCase()) {
      case 'present':
        return Colors.green;
      case 'absent':
        return Colors.red;
      case 'weekly off':
        return Colors.orange;
      case 'holiday':
        return Colors.blue;
      case 'on sick leave':
      case 'on casual leave':
      case 'on maternity leave':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getDayKey(int day, int month, int year) {
    final date = DateTime(year, month, day);
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayName = dayNames[date.weekday - 1];
    return '$dayName$day';
  }

  String _getShortStatus(String status) {
    switch (status.toLowerCase()) {
      case 'present':
        return 'P';
      case 'absent':
        return 'A';
      case 'weekly off':
        return 'WO';
      case 'holiday':
        return 'H';
      case 'on casual leave':
        return 'CL';
      case 'on sick leave':
        return 'SL';
      case 'compensatory off (paid)':
      case 'compensatory off (payable)':
        return 'CO';
      case 'on leave without intimation':
        return 'LWI';
      case 'on outstation work':
        return 'OW';
      case 'on maternity leave':
        return 'ML';
      case 'present (loss of pay)':
        return 'P(LOP)';
      case 'paid leave':
        return 'PL';
      case 'compensatory off (paid)':
        return 'CO';
      case 'christmas':
        return 'Christmas';
      case 'holiday':
        return 'Holiday';
      default:
        return status.substring(0, status.length > 3 ? 3 : status.length).toUpperCase();
    }
  }

  Color? _getColorFromCode(String? colorCode) {
    if (colorCode == null || colorCode.isEmpty) return null;
    
    // Map color codes from API to Flutter colors
    // You may need to adjust these based on actual API response
    switch (colorCode.toLowerCase()) {
      case 'green':
        return Colors.green;
      case 'red':
        return Colors.red;
      case 'orange':
        return Colors.orange;
      case 'blue':
        return Colors.blue;
      case 'purple':
        return Colors.purple;
      case 'grey':
      case 'gray':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface, 
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 1. Month Navigation Header (Now includes Summary)
                _buildMonthHeader(),
                
                // 2. Summary Card removed (integrated above)

                // 3. Simple Header for Calendar Days
                 Padding(
                   padding: const EdgeInsets.symmetric(horizontal: 8.0),
                   child: Row(
                     children: [
                       'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'
                     ].map((day) => Expanded(
                       child: Container(
                         padding: const EdgeInsets.symmetric(vertical: 8),
                         color: theme.colorScheme.tertiaryContainer,
                         child: Text(
                           day, 
                           textAlign: TextAlign.center,
                           style: TextStyle(
                             fontWeight: FontWeight.bold,
                             color: theme.textTheme.bodyMedium?.color,
                           ),
                         ),
                       ),
                     )).toList(),
                   ),
                 ),

                // 4. Calendar Grid
                Expanded(
                  child: _dailyLogs.isEmpty && _leaveDetailsSummary == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("No logs found specific to this date or Failed to load"),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: _loadData,
                                child: const Text("Retry"),
                              )
                            ],
                          ),
                        )
                      : _buildCalendarGrid(),
                ),
              ],
            ),
    );
  }

  Widget _buildMonthHeader() {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          color: theme.colorScheme.primaryContainer,
          child: Row(
            children: [
              // Left: Next/Prev
              IconButton(
                 icon: Icon(Icons.arrow_back_ios, size: 20, color: theme.colorScheme.primary),
                 onPressed: () => _changeMonth(-1),
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8), // Reduced spacing
              IconButton(
                 icon: Icon(Icons.arrow_forward_ios, size: 20, color: theme.colorScheme.primary),
                 onPressed: () => _changeMonth(1),
                 padding: EdgeInsets.zero,
                 constraints: const BoxConstraints(),
              ),
              
              // Gap
              const SizedBox(width: 24),
              
              // Month Name
              Text(
                DateFormat('MMMM yyyy').format(_currentDate),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              
              const Spacer(),
              
              // Expand Icon
              InkWell(
                onTap: () {
                  setState(() {
                    _isSummaryExpanded = !_isSummaryExpanded;
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.1)),
                    borderRadius: BorderRadius.circular(4),
                    color: _isSummaryExpanded ? theme.colorScheme.primary : Colors.transparent,
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    _isSummaryExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    size: 20,
                    color: _isSummaryExpanded ? Colors.white : theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Expanded Summary Section
        if (_isSummaryExpanded)
          Container(
            width: double.infinity,
            color: theme.colorScheme.primary,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            child: Text(
              _summaryData.values.join(' || '),
              style: const TextStyle(
                color: Colors.white, 
                fontSize: 11, // Reduced font size
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            ),

      ],
    );
  }

  // Old Expandable removed




  Widget _buildCalendarGrid() {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(_currentDate.year, _currentDate.month + 1, 0).day;
    final firstDayWeekday = DateTime(_currentDate.year, _currentDate.month, 1).weekday;
    
    // DateTime.weekday returns 1 for Mon, 7 for Sun.
    // If we start on Sunday (0), we need to adjust.
    // grid: [Sun, Mon, Tue, Wed, Thu, Fri, Sat]
    // 1(Mon) -> index 1. 7(Sun) -> index 0.
    final offset = firstDayWeekday == 7 ? 0 : firstDayWeekday;

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 0.45, // Taller cells to prevent overflow
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      // Total cells = empty headers + days
      itemCount: offset + daysInMonth,
      itemBuilder: (context, index) {
        if (index < offset) return const SizedBox(); // Empty cell
        
        final day = index - offset + 1;
        
        // API returns dates in format: "08-Dec-2025" (dd-MMM-yyyy)
        // We need to match against this format
        final currentDay = DateTime(_currentDate.year, _currentDate.month, day);
        final isSunday = currentDay.weekday == DateTime.sunday;
        final isFutureDate = currentDay.isAfter(DateTime.now());
        
        // Find log for this day by comparing dates
        final log = _dailyLogs.firstWhere(
          (element) {
              final dateStr = element['date']?.toString() ?? '';
              if (dateStr.isEmpty) return false;
              
              try {
                // Try to parse the date from API (e.g., "08-Dec-2025")
                final parts = dateStr.split('-');
                if (parts.length == 3) {
                  final apiDay = int.tryParse(parts[0]);
                  final apiYear = int.tryParse(parts[2]);
                  
                  // Match day and year
                  if (apiDay == day && apiYear == _currentDate.year) {
                    // Also check month name matches
                    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 
                                       'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                    final expectedMonth = monthNames[_currentDate.month - 1];
                    return parts[1] == expectedMonth;
                  }
                }
              } catch (e) {
                debugPrint("Error parsing date: $dateStr");
              }
              
              return false;
          },
          orElse: () => <String, dynamic>{}, // Explicit type to prevent CastError
        );

        // Extract attendance information from the log
        final attType = log['att_type']?.toString(); // "Present", "Absent", "Weekly Off", etc.
        final statusCode = log['status_code']?.toString(); // Fallback to status_code if present
        
        // Determine status and color
        String? displayStatus;
        Color? displayColor;
        
        if (attType != null && attType.isNotEmpty) {
          displayStatus = attType;
          displayColor = _getStatusColorByName(attType) ?? _getStatusColor(statusCode);
        }  
        // Removed manual Sunday check - rely on API/Scraper data only
        
        final inTime = log['start_time']; // API uses 'start_time' not 'in_time'
        final outTime = log['end_time'];
        final isToday = day == DateTime.now().day && _currentDate.month == DateTime.now().month && _currentDate.year == DateTime.now().year;
        final isLate = log['is_late'] == true || log['is_late'] == 'true';
        final isHoliday = displayStatus != null && (
            displayStatus.toLowerCase().contains('christmas') || 
            displayStatus.toLowerCase().contains('holiday') ||
            displayStatus.toLowerCase().contains('festival') ||
            displayStatus.toLowerCase().contains('diwali') ||
            displayStatus.toLowerCase().contains('pongal')
        );
        


        // Green border for Holidays as requested
        final borderColor = isHoliday ? Colors.green : Colors.grey[300]!;
        final borderWidth = isHoliday ? 2.0 : 1.0;

        return Container(
          decoration: BoxDecoration(
            color: isToday ? Colors.red.withValues(alpha: 0.1) : theme.colorScheme.primaryContainer,
            border: Border.all(color: borderColor, width: borderWidth),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column( // Removing SingleChildScrollView to enforce "no scrolling" look
             mainAxisAlignment: MainAxisAlignment.start,
             // mainAxisSize: MainAxisSize.min, // Let it fill
            children: [
                // Date Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  color: isSunday ? Colors.orange.shade50 : (isToday ? Colors.red[50] : Colors.transparent),
                  child: Center(
                    child: Text(
                      "$day",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isToday ? Colors.red : (isSunday ? Colors.orange : theme.textTheme.bodyMedium?.color),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              
              const SizedBox(height: 4),
              
              if (displayStatus != null && displayStatus.isNotEmpty) ...[ 
                // If it's a special holiday like Christmas, show full name in a styled box
                if (isHoliday)
                   Container(
                     margin: const EdgeInsets.symmetric(horizontal: 2),
                     padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                     decoration: BoxDecoration(
                        color: Colors.green, // Solid green background
                        borderRadius: BorderRadius.circular(4),
                     ),
                     child: Text(
                        displayStatus,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                           fontSize: 8, // Smaller to fit
                           color: Colors.white, 
                           fontWeight: FontWeight.bold
                        ),
                        maxLines: 2, // Allow wrapping for names like "Christmas"
                        overflow: TextOverflow.ellipsis,
                     ),
                   )
                else
                Text(
                  _getShortStatus(displayStatus),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14, 
                    color: displayColor, 
                    fontWeight: FontWeight.bold
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
              ],
              
              // Show Late badge if late
              if (isLate)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: const Text(
                    'L',
                    style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              
              // Show In/Out times
              if (inTime != null && inTime.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  inTime,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
              ],
              
              if (outTime != null && outTime.isNotEmpty) ...[
                Text(
                  outTime,
                  style: const TextStyle(fontSize: 8, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
              ],
              
              const SizedBox(height: 4),

              const Spacer(),

              // Report Button
              // Logic: Show IF we have a valid status (Entry exists) AND it is NOT a future date
              // UNLESS it is a Holiday - for holidays we just show the status/border, no report button usually? 
              // User said "future any holiday menas that have like christamans , that still not showing" -> This refers to the CELL value/border not showing?
              // The logic above `if (!isFutureDate ...)` hides the Report button.
              // We need to ensure the CELL itself (border, H text) is still rendered.
              // The Grid Item is rendered regardless of future/past.
              // Check if `isHoliday` logic needs update for future dates.
              
              if (!isFutureDate && displayStatus != null && displayStatus.isNotEmpty && !isHoliday)
              Container(
                 margin: const EdgeInsets.all(2),
                 padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
                 decoration: BoxDecoration(
                   color: Colors.green,
                   borderRadius: BorderRadius.circular(10)
                 ),
                  child: const Text('Report', style: TextStyle(color: Colors.white, fontSize: 8)),
               )
             ],
           ),
        );
      },
    );
  }
}
