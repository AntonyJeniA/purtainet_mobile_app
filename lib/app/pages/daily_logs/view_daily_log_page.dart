import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/view_daily_log_provider.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';

class ViewDailyLogPage extends StatefulWidget {
  final String logCode;

  const ViewDailyLogPage({
    Key? key,
    required this.logCode,
  }) : super(key: key);

  @override
  State<ViewDailyLogPage> createState() => _ViewDailyLogPageState();
}

class _ViewDailyLogPageState extends State<ViewDailyLogPage> {
  final Color _fieldGrey = const Color(0xFFEEEEEE); // Light grey for fields

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    await context.read<ViewDailyLogProvider>().loadDailyLogView(widget.logCode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
          children: [
             // CUSTOM COMPACT HEADER (Matches NewTicketPage)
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
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'View Daily Log',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  
                  // 3-Dot Menu with Feedback
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert,
                        color: Colors.white, size: 20),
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
              child: Consumer<ViewDailyLogProvider>(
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
                             onPressed: _loadData,
                             child: const Text('Retry'),
                          )
                        ],
                      ),
                    );
                  }

                  if (provider.logDetails == null) {
                    return const Center(child: Text('No details found'));
                  }

                  return RefreshIndicator(
                    onRefresh: _loadData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFormSection(provider),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),

    );
  }

  Widget _buildFormSection(ViewDailyLogProvider provider) {
    final log = provider.logDetails!;
    
    // Parse dates
    final startDate = log['start_date_time'] ?? '';
    final endDate = log['end_date_time'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Supervisor
        _buildLabel('Select Supervisor *'),
        _buildDropdownField(
          value: log['supervisor_name'] ?? 'Select Supervisor',
          items: provider.employees,
          itemLabelKey: 'ledger_name',
        ),
        
        // Employee
        _buildLabel('Select Employee *'),
        _buildDropdownField(
          value: log['employee_name'] ?? 'Select Employee',
          items: provider.employees,
          itemLabelKey: 'ledger_name',
        ),

        // Starting Date
        _buildLabel('Starting Date *'),
        _buildDateField(startDate),

        // Ending Date
        _buildLabel('Ending Date *'),
        _buildDateField(endDate),

        // Attendance Type
        _buildLabel('Select Attendance Type *'),
        _buildDropdownField(
          value: log['attendance_type_name'] ?? 'Select Attendance Type',
          items: provider.attendanceTypes,
          itemLabelKey: 'name',
        ),

        // Radio Buttons
        const SizedBox(height: 8),
        Row(
          children: [
            _buildRadioOption('Full day', true),
            const SizedBox(width: 16),
            _buildRadioOption('First half', false),
            const SizedBox(width: 16),
            _buildRadioOption('Second half', false),
          ],
        ),
        const SizedBox(height: 16),

        // Project
        _buildLabel('Select Project *'),
        _buildDropdownField(
          value: log['project_name'] ?? 'Select Project',
          items: provider.projects,
          itemLabelKey: 'project_name',
        ),

        // Worktype
        _buildLabel('Select Worktype *'),
        _buildDropdownField(
          value: log['worktype_name'] ?? 'Select Worktype',
          items: provider.workTypes,
          itemLabelKey: 'shortnature_work',
        ),

        // Invertible
        _buildLabel('Enter Invertible'),
        _buildTextField(log['inveritable']?.toString() ?? 'Select invertable'),

        // Shift
        _buildLabel('Select shift *'),
        _buildDropdownField(
          value: log['shift_name'] ?? 'Regular Shift',
          items: provider.shifts,
          itemLabelKey: 'shift_name',
          isShift: true,
        ),

        const SizedBox(height: 16),
        // Checkboxes
        _buildCheckboxRow('Check for Pay OT', log['pay_overtime'] == '1'),
        _buildCheckboxRow('Check to approve', log['approved'] == '1'),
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

  // Custom widget for the distinctive purple-grey-purple input field
  Widget _buildDropdownField({
    required String value,
    required List<dynamic> items,
    required String itemLabelKey,
    bool isShift = false,
  }) {
    return GestureDetector(
      onTap: () {
        _showSelectionDialog(items, itemLabelKey);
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
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
            // Right Arrow Box
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: Icon(
                isShift ? Icons.keyboard_arrow_down : Icons.arrow_circle_down_outlined,
                 color: Colors.white, 
                 size: 20
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildDateField(String value) {
     String displayValue = value;
     if (value != '0000-00-00 00:00:00' && value.length >= 16) {
       displayValue = value.substring(0, 16);
     } else if (value == '0000-00-00 00:00:00') {
       displayValue = '';
     }
     
     return Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            // Left Icon Box (Calendar)
            Container(
              width: 40,
              color: Theme.of(context).primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.calendar_month, color: Colors.white, size: 20),
            ),
            // Center Text Area
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  displayValue,
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildTextField(String value) {
     return Container(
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
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  value,
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      );
  }
  
  Widget _buildRadioOption(String label, bool selected) {
    return Row(
      children: [
        Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? Colors.blue : Colors.grey,
          size: 18,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildCheckboxRow(String label, bool value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(2),
            ),
            child: value ? const Icon(Icons.check, size: 16, color: Colors.green) : null,
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
        ],
      ),
    );
  }

  void _showSelectionDialog(List<dynamic> items, String labelKey) {
    showDialog(
      context: context,
      builder: (context) => _SearchableSelectionDialog(items: items, labelKey: labelKey),
    );
  }
}

class _SearchableSelectionDialog extends StatefulWidget {
  final List<dynamic> items;
  final String labelKey;

  const _SearchableSelectionDialog({
    Key? key,
    required this.items,
    required this.labelKey,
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
    // Create a copy to sort and filter
    _filteredItems = List.from(widget.items);
    _sortItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _sortItems() {
    _filteredItems.sort((a, b) {
       final labelA = _getItemLabel(a).toLowerCase();
       final labelB = _getItemLabel(b).toLowerCase();
       return labelA.compareTo(labelB);
    });
  }

  String _getItemLabel(dynamic item) {
    String label = item[widget.labelKey] ?? 'N/A';
    if (label == 'N/A' && widget.labelKey == 'project_name') {
        label = item['name'] ?? 'N/A';
    }
    return label;
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final label = _getItemLabel(item).toLowerCase();
          return label.contains(query.toLowerCase());
        }).toList();
      }
      _sortItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header with Search and Close
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  onChanged: _filterItems,
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20, color: Colors.grey),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _filterItems('');
                            },
                             child: const Icon(Icons.clear, size: 16, color: Colors.grey)
                          )
                        : null,
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          
          // List
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: _filteredItems.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text('No items found', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _filteredItems.length,
                      separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                      itemBuilder: (context, index) {
                        final item = _filteredItems[index];
                        final label = _getItemLabel(item);
                        return ListTile(
                          title: Text(label, style: const TextStyle(fontSize: 13)),
                          onTap: () {
                             Navigator.pop(context);
                          },
                          dense: true,
                          visualDensity: VisualDensity.compact,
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
