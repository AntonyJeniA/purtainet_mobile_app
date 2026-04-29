import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/services/attendance_service.dart';

// Theme Constants
// Removed hardcoded kPrimaryColor

class LeaveFormPage extends StatefulWidget {
  const LeaveFormPage({super.key});

  @override
  State<LeaveFormPage> createState() => _LeaveFormPageState();
}

class _LeaveFormPageState extends State<LeaveFormPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;

  // Data from APIs
  Map<String, dynamic>? _profileData;
  Map<String, dynamic>? _employeeData;
  Map<String, dynamic>? _jobData;
  List<dynamic> _attendanceTypes = [];
  List<dynamic> _projectUsers = [];
  List<dynamic> _leaveHistory = [];
  
  
  // Data for Auto-Selection
  String? _selectedLeaveType;
  String? _selectedLeaveFor = 'Full Day'; 
  List<String> _selectedTaggingUsers = []; // Changed to List for multi-select
  final TextEditingController _reasonController = TextEditingController();
  
  
  DateTime? _fromDate;
  DateTime? _toDate;
  String _empCode = '';

  // Text Styles
  TextStyle get _labelStyle =>
      TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary);
  TextStyle get _valueStyle =>
      TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color);

  DateTime _applicationDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    try {
      final service = AttendanceService();

      // 1. Get Profile
      final profileRes = await service.getProfileDetails();
      if (profileRes['success']) {
        _profileData = profileRes['data'];
        _empCode = _profileData?['employee_code'] ?? '';
      }

      if (_empCode.isNotEmpty) {
        // 2. Fetch Dependent Data
        final results = await Future.wait([
          service.getEmployeeDetails(_empCode),
          service.getJobDescriptions(_empCode),
          service.getAttendanceTypes(),
          service.getProjectUsers(),
          service.getEmployeeLeaveDetails(
            fromDate: '01-04-2025', 
            toDate: '31-03-2026', 
            empCode: _empCode
          ), 
        ]);

        if (results[0]['success']) _employeeData = results[0]['data'];
        if (results[1]['success']) _jobData = results[1]['data'];
        
        if (results[2]['success']) {
           var types = (results[2]['data'] ?? []) as List;
           // Sort Types Alphabetically
           types.sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
           _attendanceTypes = types;

           // Smart Default: Select first option if available 
           if (_attendanceTypes.isNotEmpty && _selectedLeaveType == null) {
              _selectedLeaveType = _attendanceTypes.first['code'].toString();
           }
        }

        if (results[3]['success']) {
           var users = (results[3]['data'] ?? []) as List;
           // Sort Users Alphabetically too
           users.sort((a, b) => a['name'].toString().compareTo(b['name'].toString()));
           _projectUsers = users;
        }
        
        if (results[4]['success']) {
             final content = results[4]['data'];
             if (content != null) {
               _leaveHistory = content['list'] ?? [];
             }
        }
      }
    } catch (e) {
      debugPrint("Error loading leave form: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleRefresh() async {
    await _loadInitialData();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    return DateFormat('dd-MM-yyyy').format(date);
  }

  Future<void> _pickApplicationDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _applicationDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
         return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Theme.of(context).colorScheme.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _applicationDate = picked);
    }
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: Theme.of(context).colorScheme.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  Future<void> _handleApply() async {
    // Validate form
    if (_selectedLeaveType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select leave type'), backgroundColor: Colors.red),
      );
      return;
    }
    
    if (_fromDate == null || _toDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select from and to dates'), backgroundColor: Colors.red),
      );
      return;
    }

    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter reason for leave'), backgroundColor: Colors.red),
      );
      return;
    }

    // Show loading with proper context handling
    bool isDialogShowing = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => WillPopScope(
        onWillPop: () async => false,
        child: Center(
          child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );

    try {
      final service = AttendanceService();
      
      // Get designation and department codes - SAFE CONVERSION
      final desgCode = _jobData?['designation_code']?.toString() ?? '';
      final deptCode = _jobData?['department_code']?.toString() ?? '';

      // Format dates
      final applDateStr = DateFormat('dd-MMM-yyyy').format(_applicationDate);
      final startDateStr = DateFormat('dd-MM-yyyy').format(_fromDate!);
      final endDateStr = DateFormat('dd-MM-yyyy').format(_toDate!);

      // Build users array - ENSURE ID IS STRING
      final usersArray = _selectedTaggingUsers.map((uid) {
        final user = _projectUsers.firstWhere(
          (u) => u['uid'].toString() == uid,
          orElse: () => {'uid': uid, 'name': 'Unknown'}
        );
        return {
          'id': uid.toString(), // MUST be string, not int
          'name': user['name'].toString(),
        };
      }).toList();



      // Debug logging
      debugPrint("📋 Leave Form Data:");
      debugPrint("   - Application Date: $applDateStr");
      debugPrint("   - Employee Code: $_empCode");
      debugPrint("   - Designation Code: $desgCode");
      debugPrint("   - Department Code: $deptCode");
      debugPrint("   - Leave Type: $_selectedLeaveType");
      debugPrint("   - Start Date: $startDateStr");
      debugPrint("   - End Date: $endDateStr");
      debugPrint("   - Leave For (Portion): $_selectedLeaveFor");
      debugPrint("   - Reason: ${_reasonController.text.trim()}");
      debugPrint("   - Tagged Users: ${usersArray.length}");

      final result = await service.createLeaveForm(
        applDate: applDateStr,
        empCode: _empCode,
        desgCode: desgCode,
        deptCode: deptCode,
        leaveCodeType: _selectedLeaveType!,
        startDate: startDateStr,
        endDate: endDateStr,
        leaveForDays: '', // Empty - backend will fix database
        leaveReason: _reasonController.text.trim(),
        officeApproved: '',
        officeReason: '',
        portion: '',
        usersArray: usersArray,
      );





      // Close loading dialog safely
      if (isDialogShowing && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        isDialogShowing = false;
      }

      if (result['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Leave form submitted successfully!'), backgroundColor: Colors.green),
          );
        }
        // Refresh data
        await _loadInitialData();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? 'Failed to submit leave form'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      debugPrint("❌ Error in _handleApply: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      // Ensure dialog is always closed
      if (isDialogShowing && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary));
    }

    final empName = _employeeData?['ledger_name'] ?? _profileData?['employee_name'] ?? 'Unknown';
    final designation = _jobData?['designation_name'] ?? '';
    final department = _jobData?['department_name'] ?? '';
    final appDateStr = DateFormat('dd-MMM-yyyy').format(_applicationDate);

    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface, // Light background
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleApply,
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        label: const Text("Apply", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: Theme.of(context).colorScheme.primary,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
          physics: const AlwaysScrollableScrollPhysics(), // Allow refresh even if content fits
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row (Date Clickable)
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () => _pickApplicationDate(context),
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text("Date", style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
                              const SizedBox(width: 4),
                              Icon(Icons.edit_calendar, size: 12, color: Theme.of(context).colorScheme.primary)
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(appDateStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Row 1: Employee Name
                _buildBoxField("Employee Name", empName, icon: Icons.person),
                const SizedBox(height: 16),
                
                
                // Row 2: Leave Type (Searchable)
                _buildSearchableDropdown(
                  "Leave Type", 
                  _attendanceTypes,
                  _selectedLeaveType,
                  (val) => setState(() => _selectedLeaveType = val),
                  valueKey: 'code',
                  labelKey: 'name',
                  icon: Icons.assignment
                ),
                
                const SizedBox(height: 16),

                // Row 3: Department 
                _buildBoxField("Department", department, icon: Icons.apartment),
                const SizedBox(height: 16),
                
                // Row 4: Designation
                _buildBoxField("Designation", designation, icon: Icons.badge),
                
                const SizedBox(height: 24),
                
                // Divider Section for Dates
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text("Date of Leave", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),

                // Row 5: From & To Dates
                Row(
                  children: [
                    Expanded(child: _buildDatePickerBox("From Date", _fromDate, true)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildDatePickerBox("To Date", _toDate, false)),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Row 6: Leave For (Full/Half)
                _buildDropdownField(
                  "Leave For", 
                   [
                     DropdownMenuItem(value: "Full Day", child: Text("Full Day", style: _valueStyle)),
                     DropdownMenuItem(value: "First Half", child: Text("First Half", style: _valueStyle)), // Updated labels
                     DropdownMenuItem(value: "Second Half", child: Text("Second Half", style: _valueStyle)),
                   ],
                  _selectedLeaveFor,
                  (val) => setState(() => _selectedLeaveFor = val),
                  icon: Icons.schedule // Clock icon
                ),

                const SizedBox(height: 16),
                
                // Row 7: Reason
               _buildReasonField(),

                const SizedBox(height: 16),

                // Row 8: Tagging (Multi-select with Search)
                _buildMultiSelectTagging(),

                const SizedBox(height: 80), // Space for Floating Button

                // Result Table
                _buildLeaveHistoryTable(),
                const SizedBox(height: 60), // Space for fab
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: RichText(
        text: TextSpan(
          text: label,
          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.normal), // Uniform Primary Color
          children: const [
             TextSpan(text: ' *', style: TextStyle(color: Colors.red, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  // Common Box Decoration
  BoxDecoration get _boxDecoration => BoxDecoration(
    color: Theme.of(context).colorScheme.primaryContainer,
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: Colors.grey.shade300, width: 1),
    boxShadow: [
       BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 3, offset: const Offset(0, 1))
    ]
  );

  Widget _buildBoxField(String label, String value, {required IconData icon}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        Container(
          height: 48,
          decoration: _boxDecoration,
          child: Row(
            children: [
              _buildPrefixIcon(icon),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Text(value, style: _valueStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
      String label, 
      List<DropdownMenuItem<String>> items, 
      String? value, 
      ValueChanged<String?> onChanged, 
      {IconData? icon, bool hasAddButton = false}
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        Container(
          height: 48,
          decoration: _boxDecoration,
          child: Row(
            children: [
              if (icon != null) _buildPrefixIcon(icon),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: value,
                      isExpanded: true,
                      hint: Text("Select $label", style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                      icon: const Icon(Icons.arrow_drop_down, color: Colors.black54),
                      dropdownColor: Theme.of(context).colorScheme.primaryContainer,
                      style: _valueStyle,
                      items: items,
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
              if (hasAddButton)
                Container(
                   width: 48,
                   height: 47, // slightly less to fit
                   decoration: BoxDecoration(
                     color: Theme.of(context).colorScheme.primary,
                     borderRadius: const BorderRadius.only(
                       topRight: Radius.circular(5),
                       bottomRight: Radius.circular(5),
                     ),
                   ),
                   child: IconButton(
                     icon: const Icon(Icons.add, color: Colors.white, size: 20),
                     onPressed: (){},
                   ),
                )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDatePickerBox(String label, DateTime? date, bool isFrom) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         _buildLabel(label),
         InkWell(
            onTap: () => _selectDate(context, isFrom),
            child: Container(
              height: 48,
              decoration: _boxDecoration,
              child: Row(
                children: [
                  _buildPrefixIcon(Icons.calendar_today_outlined),
                   Expanded(
                     child: Padding(
                       padding: const EdgeInsets.symmetric(horizontal: 10.0),
                       child: Text(
                         date != null ? DateFormat('dd-MM-yyyy').format(date) : (isFrom ? '01-04-2025' : '31-03-2026'),
                         style: _valueStyle,
                       ),
                     ),
                   ),
                ],
              ),
            ),
         ),
      ],
    );
  }

  Widget _buildReasonField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Reason For Leave"),
        Container(
          decoration: _boxDecoration.copyWith(
            color: Theme.of(context).colorScheme.tertiaryContainer, 
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               // Prefix Icon Removed as requested
               Expanded(
                 child: TextFormField(
                  controller: _reasonController,
                  maxLines: 3,
                  style: _valueStyle,
                  decoration: const InputDecoration(
                    hintText: "Enter Reason For Leave",
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                  ),
                 ),
               ),
            ],
          ),
        ),
      ],
    );
  }

  // Helper for Unified Prefix Icon Size & Style
  Widget _buildPrefixIcon(IconData icon, {bool transparent = false}) {
    if (transparent) {
       return Container(
        width: 48,
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.grey, size: 20),
       );
    }
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(5),
          bottomLeft: Radius.circular(5),
        ),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget _buildLeaveHistoryTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: const Color(0xFF5D6D7E), // Steel header
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(
            children: const [
              Expanded(child: Text("Applied Date", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(child: Text("Leave Type", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
              Expanded(child: Text("Status", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))), // Shortened header for mobile
            ],
          ),
        ),
        if (_leaveHistory.isEmpty)
           Container(
             padding: const EdgeInsets.all(20),
             alignment: Alignment.center,
             decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
             child: const Text("No Records Found", style: TextStyle(color: Colors.grey)),
           )
        else
          ..._leaveHistory.map((item) {
             return Container(
               padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
               decoration: BoxDecoration(
                 border: Border(bottom: BorderSide(color: Colors.grey.shade300, width: 1)),
                 color: Colors.white,
               ),
               child: Row(
                  children: [
                    Expanded(child: Text(item['applied_date'] ?? '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                    Expanded(child: Text(item['leave_type_name'] ?? '-', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                    Expanded(child: Text(
                      item['approved'] == '1' ? 'Approved' : 'UnApproved', 
                      textAlign: TextAlign.center, 
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.bold,
                        color: item['approved'] == '1' ? Colors.green : Colors.orange
                      )
                    )),
                  ],
               ),
             );
          }).toList(),
      ],
    );
  }

  // ============================================================================
  // SEARCHABLE DROPDOWN
  // ============================================================================
  Widget _buildSearchableDropdown(
    String label,
    List<dynamic> items,
    String? selectedValue,
    ValueChanged<String?> onChanged,
    {required String valueKey, required String labelKey, IconData? icon}
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        InkWell(
          onTap: () async {
            final result = await showDialog<String>(
              context: context,
              builder: (ctx) => _SearchableDialog(
                title: label,
                items: items,
                valueKey: valueKey,
                labelKey: labelKey,
                currentValue: selectedValue,
              ),
            );
            if (result != null) {
              onChanged(result);
            }
          },
          child: Container(
            height: 48,
            decoration: _boxDecoration,
            child: Row(
              children: [
                if (icon != null) _buildPrefixIcon(icon),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      selectedValue != null
                          ? items.firstWhere(
                              (e) => e[valueKey].toString() == selectedValue,
                              orElse: () => {labelKey: 'Select $label'}
                            )[labelKey]
                          : 'Select $label',
                      style: selectedValue != null ? _valueStyle : TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 12.0),
                  child: Icon(Icons.arrow_drop_down, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================================
  // MULTI-SELECT TAGGING WITH CHIPS
  // ============================================================================
  Widget _buildMultiSelectTagging() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Select Tagging"),
        
        // Selected Chips Display
        if (_selectedTaggingUsers.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedTaggingUsers.map((uid) {
              final user = _projectUsers.firstWhere(
                (u) => u['uid'].toString() == uid,
                orElse: () => {'name': 'Unknown', 'uid': uid}
              );
              return Chip(
                backgroundColor: Theme.of(context).colorScheme.primary,
                deleteIconColor: Colors.white,
                label: Text(
                  user['name'],
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                onDeleted: () {
                  setState(() {
                    _selectedTaggingUsers.remove(uid);
                  });
                },
              );
            }).toList(),
          ),
        
        const SizedBox(height: 8),
        
        // Search & Add Field
        InkWell(
          onTap: () async {
            final result = await showDialog<String>(
              context: context,
              builder: (ctx) => _SearchableDialog(
                title: "Select Tagging",
                items: _projectUsers,
                valueKey: 'uid',
                labelKey: 'name',
                currentValue: null,
                excludeValues: _selectedTaggingUsers,
              ),
            );
            if (result != null && !_selectedTaggingUsers.contains(result)) {
              setState(() {
                _selectedTaggingUsers.add(result);
              });
            }
          },
          child: Container(
            height: 48,
            decoration: _boxDecoration,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'Select Tagging',
                      style: TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                  ),
                ),
                Container(
                  width: 48,
                  height: 47,
                   decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(5),
                      bottomRight: Radius.circular(5),
                    ),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// SEARCHABLE DIALOG
// ============================================================================
class _SearchableDialog extends StatefulWidget {
  final String title;
  final List<dynamic> items;
  final String valueKey;
  final String labelKey;
  final String? currentValue;
  final List<String>? excludeValues;

  const _SearchableDialog({
    required this.title,
    required this.items,
    required this.valueKey,
    required this.labelKey,
    this.currentValue,
    this.excludeValues,
  });

  @override
  State<_SearchableDialog> createState() => _SearchableDialogState();
}

class _SearchableDialogState extends State<_SearchableDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _filteredItems = [];

  @override
  void initState() {
    super.initState();
    _filteredItems = widget.items;
    _searchController.addListener(_filterItems);
  }

  void _filterItems() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredItems = widget.items.where((item) {
        final label = item[widget.labelKey].toString().toLowerCase();
        final value = item[widget.valueKey].toString();
        
        // Exclude already selected items
        if (widget.excludeValues != null && widget.excludeValues!.contains(value)) {
          return false;
        }
        
        return label.contains(query);
      }).toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 500, maxWidth: 400),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            
            // Search Field
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search...',
                filled: true,
                fillColor: Colors.yellow[100],
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(height: 8),
            
            // Suggestions Label
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              color: Theme.of(context).colorScheme.primary,
              child: const Text(
                "Suggestions",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12 ),
              ),
            ),
            
            // Results List
            Flexible(
              child: _filteredItems.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text("No matches found", style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: _filteredItems.length,
                      itemBuilder: (ctx, index) {
                        final item = _filteredItems[index];
                        final value = item[widget.valueKey].toString();
                        final label = item[widget.labelKey].toString();
                        return ListTile(
                          onTap: () => Navigator.of(context).pop(value),
                          title: Text(label,
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color)),
                          tileColor: widget.currentValue == value ? Colors.grey[200] : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
