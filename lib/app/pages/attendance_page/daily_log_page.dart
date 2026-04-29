import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:geolocator/geolocator.dart';
import 'package:purta_i_net/app/services/attendance_service.dart';

class DailyLogPage extends StatefulWidget {
  const DailyLogPage({super.key});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  final _formKey = GlobalKey<FormState>();
  final _assignedTaskController = TextEditingController();
  final _myWorkController = TextEditingController();
  final _nextDayPlanController = TextEditingController();

  // Data lists
  List<Map<String, dynamic>> _supervisors = [];
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _workTypes = [];

  // Selected values
  Map<String, dynamic>? _selectedSupervisor;
  Map<String, dynamic>? _selectedProject;
  Map<String, dynamic>? _selectedWorkType;
  String? _shiftCode; // To store shift_code from defaults
  String? _loggedTime; // To store logged_time
  String? _dCode; // To store d_code for ending work

  bool _isLoading = true;
  bool _isWorkStarted = false;
  bool _isWorkEnded = false; // Local state to track if user just ended work

  final AttendanceService _attendanceService = AttendanceService();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _attendanceService.getSupervisors(),
        _attendanceService.getProjects(),
        _attendanceService.getWorkTypes(),
        _attendanceService.getDailyLogDefaults(),
      ]);

      final supervisorsRes = results[0];
      final projectsRes = results[1];
      final workTypesRes = results[2];
      final defaultsRes = results[3];

      if (mounted) {
        setState(() {
          _supervisors = List<Map<String, dynamic>>.from(supervisorsRes['data'] ?? []);
          
          // Projects response has a nested 'list' key
          final projectsData = projectsRes['data'];
          if (projectsData is Map && projectsData.containsKey('list')) {
             _projects = List<Map<String, dynamic>>.from(projectsData['list'] ?? []);
          } else if (projectsData is List) {
             _projects = List<Map<String, dynamic>>.from(projectsData);
          } else {
             _projects = [];
          }

          _workTypes = List<Map<String, dynamic>>.from(workTypesRes['data'] ?? []);
          
          // Sort lists alphabetically
          _supervisors.sort((a, b) => (a['ledger_name'] ?? '').toString().toLowerCase().compareTo((b['ledger_name'] ?? '').toString().toLowerCase()));
          
          // Sort projects: Keep "***** Not Available *****" at the top, others alphabetical
          _projects.sort((a, b) {
            final nameA = (a['name'] ?? '').toString();
            final nameB = (b['name'] ?? '').toString();
            if (nameA.contains("Not Available")) return -1;
            if (nameB.contains("Not Available")) return 1;
            return nameA.toLowerCase().compareTo(nameB.toLowerCase());
          });

          _workTypes.sort((a, b) => (a['shortnature_work'] ?? '').toString().toLowerCase().compareTo((b['shortnature_work'] ?? '').toString().toLowerCase()));
          
          // Apply defaults if available
          if (defaultsRes['success'] == true && defaultsRes['data'] != null) {
            final defaults = defaultsRes['data'] as Map<String, dynamic>;
            debugPrint("✅ Defaults received: $defaults");
            
            // Check if work is already started
            _isWorkStarted = defaults['started'] == true;
            _shiftCode = defaults['shift_code']?.toString(); // Capture shift_code
            _loggedTime = defaults['logged_time']?.toString(); // Capture logged_time
            _dCode = defaults['d_code']?.toString(); // Capture d_code

            // Detect if work was already completed today:
            // If logged_time exists but started is false, it means work was started and then ended.
            if (!_isWorkStarted && _loggedTime != null && _loggedTime!.isNotEmpty) {
              _isWorkEnded = true;
            }

            // Supervisor
            final supervisorCode = defaults['supervisor_code']?.toString();
            if (supervisorCode != null) {
              try {
                _selectedSupervisor = _supervisors.firstWhere(
                  (s) => s['code']?.toString() == supervisorCode,
                );
                debugPrint("✅ Default Supervisor set: ${_selectedSupervisor?['ledger_name']}");
              } catch (_) {
                debugPrint("⚠️ Default supervisor code '$supervisorCode' not found in list");
              }
            }

            // Project
            final projectCode = defaults['project_code']?.toString();
            if (projectCode != null) {
              try {
                _selectedProject = _projects.firstWhere(
                  (p) => p['code']?.toString() == projectCode,
                );
                debugPrint("✅ Default Project set: ${_selectedProject?['name']}");
              } catch (_) {
                debugPrint("⚠️ Default project code '$projectCode' not found in list");
              }
            }

            // Work Type
            final workTypeCode = defaults['worktype_code']?.toString();
            if (workTypeCode != null) {
              try {
                _selectedWorkType = _workTypes.firstWhere(
                  (w) => w['code']?.toString() == workTypeCode,
                );
                debugPrint("✅ Default WorkType set: ${_selectedWorkType?['shortnature_work']}");
              } catch (_) {
                debugPrint("⚠️ Default worktype code '$workTypeCode' not found in list");
              }
            }

            // Assigned Task
            final plannedWork = defaults['planned_for_work'];
            if (plannedWork != null && plannedWork.toString().isNotEmpty) {
              _assignedTaskController.text = plannedWork.toString();
              debugPrint("✅ Assigned Task set: $plannedWork");
            } else {
              debugPrint("⚠️ Assigned Task (planned_for_work) is empty or null");
            }
          } else {
             debugPrint("⚠️ No defaults data found or success is false");
          }

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("❌ Error loading attendance data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _assignedTaskController.dispose();
    _myWorkController.dispose();
    _nextDayPlanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Use a primary purple color
    final primaryColor = theme.colorScheme.primary; 
    
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      color: theme.colorScheme.surface,
      child: _buildForm(theme, primaryColor),
    );
  }

  Widget _buildForm(ThemeData theme, Color primaryColor) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    // Visibility logic: Show My Work/Next Day Plan only if work started AND not ended
    final bool showWorkFields = _isWorkStarted && !_isWorkEnded;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Warning or Logged Time
            Center(
              child: _isWorkEnded 
                  ? Column(
                      children: [
                        Text(
                          'Work already logged for today',
                          style: TextStyle(
                            fontSize: isMobile ? 18 : 22,
                            color: Colors.green[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_loggedTime != null)
                          Text(
                            'Started at $_loggedTime',
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 16,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                      ],
                    )
                  : _isWorkStarted && _loggedTime != null
                        ? Text(
                          'Logged $_loggedTime',
                          style: TextStyle(
                            fontSize: isMobile ? 16 : 18,
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : Text(
                          'Before starting Please enable the location',
                          style: TextStyle(
                            fontSize: isMobile ? 12 : 14,
                            color: Colors.red[700],
                            fontStyle: FontStyle.italic,
                          ),
                          textAlign: TextAlign.center,
                        ),
            ),
            SizedBox(height: isMobile ? 20 : 32),

            // Supervisor Field
            _buildCustomDropdown(
              label: 'Supervisor',
              options: _supervisors,
              displayStringForOption: (option) => option['ledger_name'] ?? '',
              selectedOption: _selectedSupervisor,
              onSelected: (option) => setState(() => _selectedSupervisor = option),
              hint: 'Search Supervisor',
              theme: theme,
              isMobile: isMobile,
              isRequired: true,
              primaryColor: primaryColor,
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Project Field
            _buildCustomDropdown(
              label: 'Project',
              options: _projects,
              displayStringForOption: (option) => option['name'] ?? '',
              selectedOption: _selectedProject,
              onSelected: (option) => setState(() => _selectedProject = option),
              hint: 'Search Project',
              theme: theme,
              isMobile: isMobile,
              isRequired: true,
              primaryColor: primaryColor,
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Worktype Field
            _buildCustomDropdown(
              label: 'Worktype',
              options: _workTypes,
              displayStringForOption: (option) => option['shortnature_work'] ?? '',
              selectedOption: _selectedWorkType,
              onSelected: (option) => setState(() => _selectedWorkType = option),
              hint: 'Search Worktype',
              theme: theme,
              isMobile: isMobile,
              isRequired: true,
              primaryColor: primaryColor,
            ),
            SizedBox(height: isMobile ? 16 : 20),

            // Assigned Task Field (Always visible)
            _buildTextAreaField(
              label: 'Assigned Task',
              controller: _assignedTaskController,
              theme: theme,
              isRequired: true,
              isMobile: isMobile,
              readOnly: true, 
              hint: 'Assigned Task',
              primaryColor: primaryColor,
            ),
            SizedBox(height: isMobile ? 16 : 20),

             // My Work Field (Conditional)
            if (showWorkFields) ...[
              _buildTextAreaField(
                label: 'My Work',
                controller: _myWorkController,
                theme: theme,
                isRequired: true,
                isMobile: isMobile,
                hint: 'Enter My Work',
                primaryColor: primaryColor,
              ),
              SizedBox(height: isMobile ? 16 : 20),

               // Next Day Plan Field (Conditional)
              _buildTextAreaField(
                label: 'Next Day Plan',
                controller: _nextDayPlanController,
                theme: theme,
                isRequired: true,
                isMobile: isMobile,
                hint: 'Enter Next Day Plan',
                primaryColor: primaryColor,
              ),
              SizedBox(height: isMobile ? 24 : 32),
            ],

            // Buttons
            if (!_isWorkEnded) // Hide buttons if work is ended
              isMobile
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            onPressed: _isWorkStarted ? _handleEndWork : _handleStartWork,
                            icon: Icon(
                              _isWorkStarted ? Icons.stop_rounded : Icons.play_arrow_rounded,
                            ),
                            color: Colors.white,
                            iconSize: 32,
                            padding: const EdgeInsets.all(16),
                            tooltip: _isWorkStarted ? 'End Work' : 'Start Work',
                          ),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(left: 150),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (!_isWorkStarted)
                            OutlinedButton(
                              onPressed: _handleStartWork,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: theme.colorScheme.surface,
                                foregroundColor: primaryColor,
                                side: BorderSide(color: primaryColor),
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              child: const Text(
                                'Start Work',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                              ),
                            ),
                          if (_isWorkStarted)
                            OutlinedButton(
                              onPressed: _handleEndWork,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: theme.colorScheme.surface,
                                foregroundColor: primaryColor,
                                side: BorderSide(color: primaryColor),
                                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              child: const Text(
                                'End Work',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                              ),
                            ),
                        ],
                      ),
                    ),
            if (_isWorkEnded)
              Center(
                child: Text(
                  "Work Ended",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleStartWork() async {
    if (_formKey.currentState!.validate()) {
      // Validate selections
      if (_selectedSupervisor == null || _selectedProject == null || _selectedWorkType == null) {
        ToastHelper.showError(context, 'Please select all required fields');
        return;
      }

      if (_shiftCode == null) {
         ToastHelper.showError(context, 'Shift Code not found. Please reload.');
        return;
      }

      // Confirmation Dialog
      final bool confirm = await _showConfirmationDialog(
        title: 'Start Work',
        content: 'Are you sure you want to start work?',
      );
      if (!confirm) return;

      // Get Location
      Position? position;
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled.')),
          );
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied')),
            );
            return;
          }
        }
        
        if (permission == LocationPermission.deniedForever) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are permanently denied, we cannot request permissions.')),
          );
          return;
        }

        // Show loading indicator for location
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fetching location...'), duration: Duration(seconds: 1)),
        );

        position = await Geolocator.getCurrentPosition();
      } catch (e) {
        debugPrint("Error getting location: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting location: $e')),
        );
        return;
      }

      // Call API
      setState(() => _isLoading = true);
      final result = await _attendanceService.startDailyLog(
        supervisorCode: _selectedSupervisor!['code'].toString(),
        projectCode: _selectedProject!['code'].toString(),
        workTypeCode: _selectedWorkType!['code'].toString(),
        startLocation: "${position.latitude},${position.longitude}",
        plannedForWork: _assignedTaskController.text,
        shiftCode: _shiftCode!,
      );
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        setState(() {
          _isWorkStarted = true;
          // Set current time as logged time for immediate feedback
          final now = DateTime.now();
          // Simple formatting to match "08:46 am"
          final hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
          final minute = now.minute.toString().padLeft(2, '0');
          final period = now.hour >= 12 ? 'pm' : 'am';
          _loggedTime = "${hour.toString().padLeft(2, '0')}:$minute $period";
        });
        ToastHelper.showSuccess(context, result['message'] ?? 'Work started successfully');
      } else {
        ToastHelper.showError(context, result['message'] ?? 'Failed to start work');
      }
    }
  }

  Future<void> _handleEndWork() async {
    if (_formKey.currentState!.validate()) {
      if (_dCode == null) {
         ToastHelper.showError(context, 'Daily Log Code (d_code) not found. Please reload.');
        return;
      }

      // Confirmation Dialog
      final bool confirm = await _showConfirmationDialog(
        title: 'End Work',
        content: 'Are you sure you want to end work?',
      );
      if (!confirm) return;

      // Get Location
      Position? position;
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled.')),
          );
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permissions are denied')),
            );
            return;
          }
        }
        
        if (permission == LocationPermission.deniedForever) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are permanently denied, we cannot request permissions.')),
          );
          return;
        }

        // Show loading indicator for location
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fetching location...'), duration: Duration(seconds: 1)),
        );

        position = await Geolocator.getCurrentPosition();
      } catch (e) {
        debugPrint("Error getting location: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error getting location: $e')),
        );
        return;
      }

      // Call API
      setState(() => _isLoading = true);
      final result = await _attendanceService.endDailyLog(
        dCode: _dCode!,
        endLocation: "${position.latitude},${position.longitude}",
        workCompleted: _myWorkController.text,
        plannedForWork: _nextDayPlanController.text, // Assuming Next Day Plan maps to planned_for_work in end payload
      );
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        setState(() {
          _isWorkStarted = false;
          _isWorkEnded = true;
        });

        ToastHelper.showSuccess(context, result['message'] ?? 'Work ended successfully');
      } else {
        ToastHelper.showError(context, result['message'] ?? 'Failed to end work');
      }
    }
  }

  Widget _buildCustomDropdown({
    required String label,
    required List<Map<String, dynamic>> options,
    required String Function(Map<String, dynamic>) displayStringForOption,
    required Map<String, dynamic>? selectedOption,
    required Function(Map<String, dynamic>) onSelected,
    required String hint,
    required ThemeData theme,
    required bool isMobile,
    required Color primaryColor,
    bool isRequired = false,
  }) {
    final fieldBgColor = theme.colorScheme.primaryContainer;
    
    Widget dropdownWidget = GestureDetector(
      onTap: () {
        _showSearchableDropdown(
          context: context,
          options: options,
          displayStringForOption: displayStringForOption,
          onSelected: onSelected,
          title: 'Suggestions',
          primaryColor: primaryColor,
        );
      },
      child: Row(
        children: [
          // Info Icon
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
          // Text Field Area
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: fieldBgColor,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outline),
                  bottom: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                selectedOption != null 
                  ? displayStringForOption(selectedOption!) 
                  : hint,
                style: TextStyle(
                  color: selectedOption != null ? theme.textTheme.bodyMedium?.color : theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          // Arrow Icon
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(4),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 24),
          ),
        ],
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              text: label,
              style: TextStyle(
                color: theme.textTheme.bodyMedium?.color,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              children: [
                if (isRequired)
                  const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          dropdownWidget,
        ],
      );
    }

    // Desktop
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: RichText(
              text: TextSpan(
                text: label,
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  if (isRequired)
                    const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: dropdownWidget),
      ],
    );
  }

  void _showSearchableDropdown({
    required BuildContext context,
    required List<Map<String, dynamic>> options,
    required String Function(Map<String, dynamic>) displayStringForOption,
    required Function(Map<String, dynamic>) onSelected,
    required String title,
    required Color primaryColor,
  }) {
    showDialog(
      context: context,
      builder: (context) => _SearchableDropdownDialog(
        options: options,
        displayStringForOption: displayStringForOption,
        onSelected: onSelected,
        title: title,
        primaryColor: primaryColor,
      ),
    );
  }

  Widget _buildTextAreaField({
    required String label,
    required TextEditingController controller,
    required ThemeData theme,
    required bool isMobile,
    required Color primaryColor,
    bool isRequired = false,
    bool readOnly = false,
    String? hint,
  }) {
    final fieldBgColor = theme.colorScheme.primaryContainer;

    Widget fieldWidget = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Info Icon
        Container(
          height: 120,
          width: 48,
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Padding(
            padding: EdgeInsets.only(top: 14.0),
            child: Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
        ),
        // Text Field
        Expanded(
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: fieldBgColor,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(4),
                bottomRight: Radius.circular(4),
              ),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: TextFormField(
              controller: controller,
              maxLines: 5,
              readOnly: readOnly,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.all(12),
              ),
              validator: (value) {
                if (isRequired && !readOnly && (value == null || value.isEmpty)) {
                  return 'Required';
                }
                return null;
              },
            ),
          ),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              text: label,
              style: TextStyle(
                color: theme.textTheme.bodyMedium?.color,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              children: [
                if (isRequired)
                  const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          fieldWidget,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: RichText(
              text: TextSpan(
                text: label,
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  if (isRequired)
                    const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: fieldWidget),
      ],
    );
  }
  Future<bool> _showConfirmationDialog({
    required String title,
    required String content,
  }) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Confirm',
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ) ?? false;
  }
}

class _SearchableDropdownDialog extends StatefulWidget {
  final List<Map<String, dynamic>> options;
  final String Function(Map<String, dynamic>) displayStringForOption;
  final Function(Map<String, dynamic>) onSelected;
  final String title;
  final Color primaryColor;

  const _SearchableDropdownDialog({
    required this.options,
    required this.displayStringForOption,
    required this.onSelected,
    required this.title,
    required this.primaryColor,
  });

  @override
  State<_SearchableDropdownDialog> createState() => _SearchableDropdownDialogState();
}

class _SearchableDropdownDialogState extends State<_SearchableDropdownDialog> {
  late List<Map<String, dynamic>> _filteredOptions;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredOptions = widget.options;
  }

  void _filterOptions(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredOptions = widget.options;
      } else {
        _filteredOptions = widget.options.where((option) {
          return widget.displayStringForOption(option)
              .toLowerCase()
              .contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(12),
            color: widget.primaryColor, // Use primary color
            width: double.infinity,
            child: Text(
              widget.title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          // Search Box
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              onChanged: _filterOptions,
              decoration: const InputDecoration(
                hintText: 'Search',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                isDense: true,
              ),
            ),
          ),
          // List
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _filteredOptions.length,
                itemBuilder: (context, index) {
                  final option = _filteredOptions[index];
                  return ListTile(
                    title: Text(widget.displayStringForOption(option)),
                    onTap: () {
                      widget.onSelected(option);
                      Navigator.of(context).pop();
                    },
                    dense: true,
                    hoverColor: widget.primaryColor.withOpacity(0.1),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
