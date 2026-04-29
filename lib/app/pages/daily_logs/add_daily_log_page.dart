import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/add_daily_log_provider.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';

class AddDailyLogPage extends StatefulWidget {
  const AddDailyLogPage({Key? key}) : super(key: key);

  @override
  State<AddDailyLogPage> createState() => _AddDailyLogPageState();
}

class _AddDailyLogPageState extends State<AddDailyLogPage> {
  final Color _fieldGrey = const Color(0xFFEEEEEE);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AddDailyLogProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'New Daily Log',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                
                // 3-Dot Menu with Feedback
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  tooltip: 'Options',
                  onSelected: (value) {
                    if (value == 'feedback') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FeedbackPage(),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'feedback',
                      child: Row(
                        children: [
                          Icon(Icons.feedback_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Feedback'),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Close Button
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),

          // BODY
          Expanded(
            child: Consumer<AddDailyLogProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (provider.errorMessage.isNotEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(provider.errorMessage),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => provider.initialize(),
                          child: const Text('Retry'),
                        )
                      ],
                    ),
                  );
                }

                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormSection(provider),
                      const SizedBox(height: 80), // Space for FABs
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Consumer<AddDailyLogProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading || provider.errorMessage.isNotEmpty) {
            return const SizedBox.shrink();
          }
          
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Reset FAB
              FloatingActionButton(
                heroTag: "reset_log",
                onPressed: () {
                  provider.reset();
                  ToastHelper.showSuccess(context, 'Form reset');
                },
                backgroundColor: Colors.grey.shade600,
                child: const Icon(Icons.refresh, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 12),
              // Save FAB
              FloatingActionButton(
                heroTag: "save_log",
                onPressed: () async {
                  final result = await provider.save();
                  if (mounted) {
                    if (result['success']) {
                      ToastHelper.showSuccess(context, result['message']);
                      Navigator.pop(context, true); // Return true to indicate success
                    } else {
                      ToastHelper.showError(context, result['message']);
                    }
                  }
                },
                backgroundColor: theme.primaryColor,
                child: const Icon(Icons.save, color: Colors.white, size: 28),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFormSection(AddDailyLogProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Supervisor
        _buildLabel('Select Supervisor *'),
        _buildDropdownField(
          value: provider.supervisorCode != null
              ? _getEmployeeName(provider.employees, provider.supervisorCode!)
              : 'Select Supervisor',
          items: provider.employees,
          itemLabelKey: 'ledger_name',
          onSelected: (item) => provider.setSupervisor(item['code']),
          title: 'Select Supervisor',
        ),
        
        // Employee (Multiple Selection)
        _buildLabel('Select Employees *'),
        _buildMultiSelectField(
          value: provider.employeeCodes.isEmpty
              ? 'Select Employees'
              : '${provider.employeeCodes.length} employee(s) selected',
          items: provider.employees,
          selectedCodes: provider.employeeCodes,
          itemLabelKey: 'ledger_name',
          onChanged: (codes) => provider.setEmployees(codes),
        ),

        // Starting Date
        _buildLabel('Starting Date *'),
        _buildDateField(
          provider.startDate ?? DateTime.now(),
          onTap: () => _selectDate(context, true, provider),
        ),

        // Ending Date
        _buildLabel('Ending Date *'),
        _buildDateField(
          provider.endDate ?? DateTime.now(),
          onTap: () => _selectDate(context, false, provider),
        ),

        // Attendance Type
        _buildLabel('Select Attendance Type *'),
        _buildDropdownField(
          value: provider.attendanceTypeCode != null
              ? _getAttendanceTypeName(provider.attendanceTypes, provider.attendanceTypeCode!)
              : 'Select Attendance Type',
          items: provider.attendanceTypes,
          itemLabelKey: 'name',
          onSelected: (item) => provider.setAttendanceType(item['code']),
          title: 'Select Attendance Type',
        ),

        // Radio Buttons
        const SizedBox(height: 8),
        Row(
          children: [
            _buildRadioOption('Full day', provider.attendancePortion == 'Full day', () {
              provider.setAttendancePortion('Full day');
            }),
            const SizedBox(width: 16),
            _buildRadioOption('First half', provider.attendancePortion == 'First half', () {
              provider.setAttendancePortion('First half');
            }),
            const SizedBox(width: 16),
            _buildRadioOption('Second half', provider.attendancePortion == 'Second half', () {
              provider.setAttendancePortion('Second half');
            }),
          ],
        ),
        const SizedBox(height: 16),

        // Project
        _buildLabel('Select Project *'),
        _buildDropdownField(
          value: provider.projectCode != null
              ? _getProjectName(provider.projects, provider.projectCode!)
              : 'Select Project',
          items: provider.projects,
          itemLabelKey: 'name',
          onSelected: (item) => provider.setProject(item['code']),
          title: 'Select Project',
        ),

        // Worktype
        _buildLabel('Select Worktype *'),
        _buildDropdownField(
          value: provider.worktypeCode != null
              ? _getWorktypeName(provider.workTypes, provider.worktypeCode!)
              : 'Select Worktype',
          items: provider.workTypes,
          itemLabelKey: 'shortnature_work',
          onSelected: (item) => provider.setWorktype(item['code']),
          title: 'Select Worktype',
        ),

        // Invertible
        _buildLabel('Enter Invertible'),
        _buildTextField(
          value: provider.invertable ?? '',
          onChanged: (val) => provider.setInvertable(val),
        ),

        // Shift
        _buildLabel('Select shift *'),
        _buildDropdownField(
          value: provider.shiftCode != null
              ? _getShiftName(provider.shifts, provider.shiftCode!)
              : 'Select shift',
          items: provider.shifts,
          itemLabelKey: 'shift_name',
          onSelected: (item) => provider.setShift(item['code']),
          isShift: true,
          title: 'Select shift',
        ),

        const SizedBox(height: 16),
        // Checkboxes
        _buildCheckboxRow('Check for Pay OT', provider.payOT, (val) {
          provider.setPayOT(val ?? false);
        }),
        _buildCheckboxRow('Check to approve', provider.approve, (val) {
          provider.setApprove(val ?? false);
        }),
      ],
    );
  }


  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 8.0),
      child: RichText(
        text: TextSpan(
          text: text.replaceAll('*', ''),
          style: const TextStyle(color: Colors.black54, fontSize: 13),
          children: [
            if (text.contains('*'))
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String value,
    required List<dynamic> items,
    required String itemLabelKey,
    required Function(Map<String, dynamic>) onSelected,
    required String title,
    bool isShift = false,
  }) {
    return GestureDetector(
      onTap: () {
        _showSelectionDialog(items, itemLabelKey, onSelected, title);
      },
      child: Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            // Left Icon Box
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
            ),
            // Center Text Area
            Expanded(
              child: Container(
                color: _fieldGrey,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  value,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // Right Icon Box
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiSelectField({
    required String value,
    required List<dynamic> items,
    required List<String> selectedCodes,
    required String itemLabelKey,
    required Function(List<String>) onChanged,
  }) {
    return GestureDetector(
      onTap: () {
        _showMultiSelectDialog(items, selectedCodes, itemLabelKey, onChanged, 'Select Employees');
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        margin: const EdgeInsets.only(bottom: 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Icon Box
              Container(
                width: 40,
                color: Theme.of(context).primaryColor,
                alignment: Alignment.center,
                child: const Icon(Icons.group, color: Colors.white, size: 20),
              ),
              // Center Text/Chip Area
              Expanded(
                child: Container(
                  color: _fieldGrey,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: selectedCodes.isEmpty
                      ? Text(
                          value,
                          style: const TextStyle(fontSize: 14, color: Colors.black87),
                          overflow: TextOverflow.ellipsis,
                        )
                      : Wrap(
                          spacing: 6.0,
                          runSpacing: 4.0,
                          children: selectedCodes.map((code) {
                            final item = items.firstWhere(
                              (element) => element['code'].toString() == code.toString(),
                              orElse: () => {itemLabelKey: code},
                            );
                            final label = item[itemLabelKey] ?? code;
                            return Chip(
                              label: Text(
                                label, 
                                style: const TextStyle(fontSize: 12),
                              ),
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.all(0),
                              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                              deleteIcon: const Icon(Icons.close, size: 14, color: Colors.grey),
                              onDeleted: () {
                                final newCodes = List<String>.from(selectedCodes);
                                newCodes.remove(code);
                                onChanged(newCodes);
                              },
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: Colors.grey.shade300),
                              ),
                            );
                          }).toList(),
                        ),
                ),
              ),
              // Right Icon Box
              Container(
                width: 40,
                color: Theme.of(context).primaryColor,
                alignment: Alignment.center,
                child: const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateField(DateTime date, {required VoidCallback onTap}) {
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(date);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.calendar_today, color: Colors.white, size: 18),
            ),
            Expanded(
              child: Container(
                color: _fieldGrey,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  formattedDate,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
              ),
            ),
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.access_time, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String value,
    required Function(String) onChanged,
  }) {
    final controller = TextEditingController(text: value);
    controller.selection = TextSelection.fromPosition(
      TextPosition(offset: controller.text.length),
    );
    
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 40,
            color: Theme.of(context).primaryColor,
            alignment: Alignment.center,
            child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
          Expanded(
            child: Container(
              color: _fieldGrey,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              child: TextField(
                onChanged: onChanged,
                controller: controller,
                style: const TextStyle(fontSize: 14, color: Colors.black87),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  hintText: 'Select invertable',
                  hintStyle: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadioOption(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<bool>(
            value: true,
            groupValue: isSelected,
            onChanged: (_) => onTap(),
            activeColor: Theme.of(context).primaryColor,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildCheckboxRow(String label, bool value, Function(bool?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          SizedBox(
            height: 20,
            width: 20,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: Theme.of(context).primaryColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart, AddDailyLogProvider provider) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (provider.startDate ?? DateTime.now()) : (provider.endDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    
    if (picked != null) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          isStart ? (provider.startDate ?? DateTime.now()) : (provider.endDate ?? DateTime.now())
        ),
      );
      
      if (time != null) {
        final dateTime = DateTime(picked.year, picked.month, picked.day, time.hour, time.minute);
        if (isStart) {
          provider.setStartDate(dateTime);
        } else {
          provider.setEndDate(dateTime);
        }
      }
    }
  }

  void _showSelectionDialog(
    List<dynamic> items,
    String labelKey,
    Function(Map<String, dynamic>) onSelected,
    String title,
  ) {
    showDialog(
      context: context,
      builder: (context) => _SearchableSelectionDialog(
        items: items,
        labelKey: labelKey,
        onSelected: onSelected,
        title: title,
      ),
    );
  }

  void _showMultiSelectDialog(
    List<dynamic> items,
    List<String> selectedCodes,
    String labelKey,
    Function(List<String>) onChanged,
    String title,
  ) {
    showDialog(
      context: context,
      builder: (context) => _MultiSelectDialog(
        items: items,
        selectedCodes: selectedCodes,
        labelKey: labelKey,
        onChanged: onChanged,
        title: title,
      ),
    );
  }

  String _getEmployeeName(List<dynamic> employees, String code) {
    try {
      final emp = employees.firstWhere((e) => e['code'] == code);
      return emp['ledger_name'] ?? 'Select Employees';
    } catch (e) {
      return 'Select Employees';
    }
  }

  String _getAttendanceTypeName(List<dynamic> types, String code) {
    try {
      final type = types.firstWhere((t) => t['code'] == code);
      return type['name'] ?? 'Select Attendance Type';
    } catch (e) {
      return 'Select Attendance Type';
    }
  }

  String _getProjectName(List<dynamic> projects, String code) {
    try {
      final project = projects.firstWhere((p) => p['code'] == code);
      return project['name'] ?? 'Select Project';
    } catch (e) {
      return 'Select Project';
    }
  }

  String _getWorktypeName(List<dynamic> workTypes, String code) {
    try {
      final workType = workTypes.firstWhere((w) => w['code'] == code);
      return workType['shortnature_work'] ?? 'Select Worktype';
    } catch (e) {
      return 'Select Worktype';
    }
  }

  String _getShiftName(List<dynamic> shifts, String code) {
    try {
      final shift = shifts.firstWhere((s) => s['code'] == code);
      return shift['shift_name'] ?? 'Select shift';
    } catch (e) {
      return 'Select shift';
    }
  }
}

class _SearchableSelectionDialog extends StatefulWidget {
  final List<dynamic> items;
  final String labelKey;
  final Function(Map<String, dynamic>) onSelected;
  final String title;

  const _SearchableSelectionDialog({
    Key? key,
    required this.items,
    required this.labelKey,
    required this.onSelected,
    required this.title,
  }) : super(key: key);

  @override
  State<_SearchableSelectionDialog> createState() => _SearchableSelectionDialogState();
}

class _SearchableSelectionDialogState extends State<_SearchableSelectionDialog> {
  late List<dynamic> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Sort items alphabetically by the label key
    _filteredItems = List.from(widget.items);
    _filteredItems.sort((a, b) {
      final aLabel = (a[widget.labelKey] ?? '').toString().toLowerCase();
      final bLabel = (b[widget.labelKey] ?? '').toString().toLowerCase();
      return aLabel.compareTo(bLabel);
    });
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final label = (item[widget.labelKey] ?? '').toString().toLowerCase();
          return label.contains(query.toLowerCase());
        }).toList();
      }
      
      // Sort filtered results alphabetically
      _filteredItems.sort((a, b) {
        final aLabel = (a[widget.labelKey] ?? '').toString().toLowerCase();
        final bLabel = (b[widget.labelKey] ?? '').toString().toLowerCase();
        return aLabel.compareTo(bLabel);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: _filterItems,
                  decoration: InputDecoration(
                    hintText: 'Search here...',
                    fillColor: Colors.white,
                    filled: true,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _filteredItems.length,
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  return ListTile(
                    title: Text(item[widget.labelKey] ?? '', style: const TextStyle(fontSize: 14)),
                    onTap: () {
                      widget.onSelected(item);
                      Navigator.pop(context);
                    },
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

class _MultiSelectDialog extends StatefulWidget {
  final List<dynamic> items;
  final List<String> selectedCodes;
  final String labelKey;
  final Function(List<String>) onChanged;
  final String title;

  const _MultiSelectDialog({
    Key? key,
    required this.items,
    required this.selectedCodes,
    required this.labelKey,
    required this.onChanged,
    required this.title,
  }) : super(key: key);

  @override
  State<_MultiSelectDialog> createState() => _MultiSelectDialogState();
}

class _MultiSelectDialogState extends State<_MultiSelectDialog> {
  late List<dynamic> _filteredItems;
  late List<String> _tempSelectedCodes;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tempSelectedCodes = List.from(widget.selectedCodes);
    _filteredItems = List.from(widget.items);
    _sortItems();
  }

  void _sortItems() {
    _filteredItems.sort((a, b) {
      final aLabel = (a[widget.labelKey] ?? '').toString().toLowerCase();
      final bLabel = (b[widget.labelKey] ?? '').toString().toLowerCase();
      return aLabel.compareTo(bLabel);
    });
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final label = (item[widget.labelKey] ?? '').toString().toLowerCase();
          return label.contains(query.toLowerCase());
        }).toList();
      }
      _sortItems();
    });
  }

  void _toggleItem(String code) {
    setState(() {
      if (_tempSelectedCodes.contains(code)) {
        _tempSelectedCodes.remove(code);
      } else {
        _tempSelectedCodes.add(code);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                             widget.onChanged(_tempSelectedCodes);
                             Navigator.pop(context);
                          },
                          icon: const Icon(Icons.check, color: Colors.white, size: 24),
                          tooltip: 'Done',
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: _filterItems,
                  decoration: InputDecoration(
                    hintText: 'Search here...',
                    fillColor: Colors.white,
                    filled: true,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                    isDense: true,
                    suffixIcon: _searchController.text.isNotEmpty 
                      ? IconButton(
                          icon: const Icon(Icons.clear), 
                          onPressed: () {
                            _searchController.clear();
                            _filterItems('');
                          }
                        ) 
                      : null,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _filteredItems.length,
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  final code = item['code'].toString();
                  final isSelected = _tempSelectedCodes.contains(code);
                  
                  return ListTile(
                    title: Text(item[widget.labelKey] ?? '', style: const TextStyle(fontSize: 14)),
                    trailing: Checkbox(
                      value: isSelected,
                      onChanged: (_) => _toggleItem(code),
                      activeColor: theme.primaryColor,
                    ),
                    onTap: () => _toggleItem(code),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                 TextButton(
                  onPressed: () {
                    setState(() {
                      _tempSelectedCodes = widget.items.map((e) => e['code'].toString()).toList();
                    });
                  },
                  child: const Text('Select All'),
                 ),
                 TextButton(
                  onPressed: () {
                    setState(() {
                      _tempSelectedCodes.clear();
                    });
                  },
                  child: const Text('Clear All'),
                 ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
