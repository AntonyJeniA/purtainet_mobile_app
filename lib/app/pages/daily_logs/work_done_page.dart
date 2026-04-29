import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/work_done_provider.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class WorkDonePage extends StatefulWidget {
  final String logCode;

  const WorkDonePage({
    Key? key,
    required this.logCode,
  }) : super(key: key);

  @override
  State<WorkDonePage> createState() => _WorkDonePageState();
}

class _WorkDonePageState extends State<WorkDonePage> {
  final TextEditingController _plannedWorkController = TextEditingController();
  final TextEditingController _completedWorkController = TextEditingController();
  final TextEditingController _listSearchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();

  DateTime _plannedDateTime = DateTime.now();
  DateTime _completedDateTime = DateTime.now();
  bool _isWorkCompleted = false;

  // Filter State matches DailyLogsFilterBar / AdditionalLogPage
  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  String _currentView = 'list';
  String _filterType = 'Existing';
  String _searchByField = 'Code';

  final Map<String, bool> _columnFilters = {
    'Select All': false,
    'Code': true,
    'Slno': true,
    'Planned Datetime': true,
    'Planned For Work': true,
    'Completed Datetime': true,
    'Work Completed': true,
    'Approved': true,
    'Created By': true,
    'Created At': true,
    'Updated By': true,
    'Updated At': true,
    'Edit': true,
  };

  final List<String> _searchFields = [
    'Code',
    'Slno',
    'Planned Datetime',
    'Planned For Work',
    'Completed Datetime',
    'Work Completed',
    'Approved',
    'Created By',
    'Created At',
    'Updated By',
    'Updated At',
    'Edit'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WorkDoneProvider>().loadWorkDoneList(widget.logCode);
    });
  }

  @override
  void dispose() {
    _plannedWorkController.dispose();
    _completedWorkController.dispose();
    _listSearchController.dispose();
    _menuSearchController.dispose();
    _removeOverlay();
    _removeSearchFieldOverlay();
    super.dispose();
  }

  // --- OVERLAY LOGIC (Copied from AdditionalLogPage) ---
  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _removeSearchFieldOverlay() {
    _searchFieldOverlayEntry?.remove();
    _searchFieldOverlayEntry = null;
  }

  void _toggleOverlay() {
    _removeSearchFieldOverlay();
    if (_overlayEntry != null) {
      _removeOverlay();
    } else {
      _overlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_overlayEntry!);
    }
  }

  void _toggleSearchFieldOverlay() {
    _removeOverlay();
    if (_searchFieldOverlayEntry != null) {
      _removeSearchFieldOverlay();
    } else {
      _searchFieldOverlayEntry = _createSearchFieldOverlayEntry();
      Overlay.of(context).insert(_searchFieldOverlayEntry!);
    }
  }

  OverlayEntry _createOverlayEntry() {
    final theme = Theme.of(context);
    return OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          CompositedTransformFollower(
            link: _layerLink,
            offset: const Offset(0, 40),
            showWhenUnlinked: false,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 200,
                constraints: const BoxConstraints(maxHeight: 350),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(8),
                          topRight: Radius.circular(8),
                        ),
                      ),
                      child: TextField(
                        controller: _menuSearchController,
                        onChanged: (val) => _overlayEntry?.markNeedsBuild(),
                        decoration: InputDecoration(
                          hintText: 'Search here...',
                          hintStyle: TextStyle(fontSize: 10, color: theme.textTheme.bodySmall?.color),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: theme.colorScheme.outline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          isDense: true,
                          fillColor: Colors.white,
                          filled: true,
                        ),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    Flexible(
                      child: StatefulBuilder(
                        builder: (context, setOverlayState) {
                           final filteredKeys = _columnFilters.keys.where((key) {
                             if (_menuSearchController.text.isEmpty) return true;
                             return key.toLowerCase().contains(_menuSearchController.text.toLowerCase());
                           }).toList();
  
                          return ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            itemCount: filteredKeys.length,
                            itemBuilder: (context, index) {
                              final key = filteredKeys[index];
                              return CheckboxListTile(
                                title: Text(key, style: const TextStyle(fontSize: 11)),
                                value: _columnFilters[key],
                                onChanged: (val) {
                                  setOverlayState(() {
                                    if (key == 'Select All') {
                                      _columnFilters.forEach((k, v) => _columnFilters[k] = val!);
                                    } else {
                                      _columnFilters[key] = val!;
                                      _columnFilters['Select All'] = _columnFilters.entries
                                          .where((e) => e.key != 'Select All')
                                          .every((e) => e.value);
                                    }
                                  });
                                  _overlayEntry?.markNeedsBuild();
                                },
                                dense: true,
                                visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                controlAffinity: ListTileControlAffinity.leading,
                                activeColor: theme.primaryColor,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              );
                            },
                          );
                        }
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  OverlayEntry _createSearchFieldOverlayEntry() {
    final theme = Theme.of(context);
    return OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeSearchFieldOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          CompositedTransformFollower(
            link: _searchFieldLink,
            offset: const Offset(0, 36),
            showWhenUnlinked: false,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 150,
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: _searchFields.map((e) {
                    final isSelected = _searchByField == e;
                    return InkWell(
                      onTap: () {
                        setState(() => _searchByField = e);
                        _removeSearchFieldOverlay();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        color: isSelected ? theme.primaryColor : Colors.transparent,
                        child: Text(
                          e,
                          style: TextStyle(
                            fontSize: 11,
                            color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDateTime(BuildContext context, bool isPlanned) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: isPlanned ? _plannedDateTime : _completedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(isPlanned ? _plannedDateTime : _completedDateTime),
      );
      if (pickedTime != null) {
        setState(() {
          final newDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
          if (isPlanned) {
            _plannedDateTime = newDateTime;
          } else {
            _completedDateTime = newDateTime;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<WorkDoneProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 1. HEADER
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
                    'Planning and Workdone',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                    tooltip: 'Options',
                    onSelected: (value) {
                      if (value == 'feedback') {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const FeedbackPage()));
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'feedback', child: Row(children: [Icon(Icons.feedback_outlined, size: 18), SizedBox(width: 8), Text('Feedback')])),
                    ],
                  ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // 2. FILTERS & SEARCH
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                Row(
                  children: [
                    CompositedTransformTarget(
                      link: _layerLink,
                      child: InkWell(
                        onTap: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          _toggleOverlay();
                        },
                        child: Container(
                          height: 36,
                          width: 36,
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(Icons.tune_rounded, size: 20, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildBaseDropdown(
                        theme: theme,
                        label: _filterType,
                        onSelected: (val) => setState(() => _filterType = val),
                        items: ['Existing', 'Removed', 'All'].map((e) => _buildPopupItem(theme, e, e, _filterType == e)).toList(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                       height: 36,
                       padding: const EdgeInsets.all(4),
                       decoration: BoxDecoration(
                         color: theme.colorScheme.primaryContainer.withOpacity(0.2),
                         borderRadius: BorderRadius.circular(4),
                         border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                       ),
                       child: Row(
                         children: [
                           InkWell(
                             onTap: () => setState(() => _currentView = 'list'),
                             child: Container(
                               padding: const EdgeInsets.symmetric(horizontal: 10),
                               decoration: BoxDecoration(
                                 color: _currentView == 'list' ? theme.primaryColor : Colors.transparent,
                                 borderRadius: BorderRadius.circular(4),
                               ),
                               alignment: Alignment.center,
                               child: Icon(Icons.list, size: 18, color: _currentView == 'list' ? Colors.white : theme.hintColor),
                             ),
                           ),
                           const SizedBox(width: 4),
                           InkWell(
                             onTap: () => setState(() => _currentView = 'grid'),
                             child: Container(
                               padding: const EdgeInsets.symmetric(horizontal: 10),
                               decoration: BoxDecoration(
                                 color: _currentView == 'grid' ? theme.primaryColor : Colors.transparent,
                                 borderRadius: BorderRadius.circular(4),
                               ),
                               alignment: Alignment.center,
                               child: Icon(Icons.grid_view, size: 18, color: _currentView == 'grid' ? Colors.white : theme.hintColor),
                             ),
                           ),
                         ],
                       ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      CompositedTransformTarget(
                        link: _searchFieldLink,
                        child: InkWell(
                          onTap: _toggleSearchFieldOverlay,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _searchByField,
                                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                                Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.hintColor),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: theme.colorScheme.outline.withOpacity(0.2), indent: 8, endIndent: 8),
                      Expanded(
                        child: TextField(
                          controller: _listSearchController,
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Search actions...',
                            hintStyle: TextStyle(fontSize: 11, color: theme.hintColor),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            suffixIcon: Icon(Icons.search_rounded, color: theme.primaryColor, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: provider.isLoading && provider.workDoneList.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- INPUT FORM ---
                        _buildLabel('Planned Datetime *'),
                        _buildPickerField(
                          value: DateFormat('yyyy-MM-dd HH:mm').format(_plannedDateTime),
                          onTap: () => _selectDateTime(context, true),
                          theme: theme,
                          icon: Icons.calendar_today,
                        ),
                        const SizedBox(height: 16),
                        _buildLabel('Planned Work *'),
                        _buildTextArea(theme, _plannedWorkController, 'Enter Planned for Work'),
                        const SizedBox(height: 16),
                        _buildLabel('Complete Datetime *'),
                        _buildPickerField(
                          value: DateFormat('yyyy-MM-dd HH:mm').format(_completedDateTime),
                          onTap: () => _selectDateTime(context, false),
                          theme: theme,
                          icon: Icons.calendar_today,
                        ),
                        const SizedBox(height: 16),
                        _buildLabel('Completed Work *'),
                        _buildTextArea(theme, _completedWorkController, 'Enter Ended Time'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _buildLabel('Work Completed *'),
                            const SizedBox(width: 8),
                            Checkbox(
                              value: _isWorkCompleted,
                              onChanged: (val) => setState(() => _isWorkCompleted = val ?? false),
                              activeColor: theme.primaryColor,
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                        
                        // --- LIST CONTENT ---
                        const Text('Records:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        provider.workDoneList.isEmpty 
                            ? Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: Text(
                                  provider.errorMessage.isNotEmpty ? provider.errorMessage : "No records found", 
                                  style: const TextStyle(color: Colors.grey)
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: provider.workDoneList.length,
                                itemBuilder: (context, index) {
                                  final item = provider.workDoneList[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.black, width: 1),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Header Row
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item['planned_for_work'] ?? 'N/A',
                                                  style: const TextStyle(fontSize: 14, color: Colors.black, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                              PopupMenuButton<String>(
                                                padding: EdgeInsets.zero,
                                                icon: const Icon(Icons.more_vert, color: Colors.black),
                                                onSelected: (val) async {
                                                  if (val == 'view') {
                                                    final details = await provider.getPlanningWorkdoneDetails(item['code'] ?? '');
                                                    if (details != null && mounted) {
                                                      _fillFields(details);
                                                    } else if (mounted) {
                                                      ToastHelper.showError(context, provider.errorMessage);
                                                    }
                                                  }
                                                },
                                                itemBuilder: (context) => [
                                                  const PopupMenuItem(value: 'view', child: Text('View')),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Date Details
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Planned: ${item['planned_datetime'] ?? 'N/A'}',
                                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Completed: ${item['completed_datetime'] == "0000-00-00 00:00:00" ? "0000-00-00 00:00:00" : (item['completed_datetime'] ?? "0000-00-00 00:00:00")}',
                                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                        
                        const SizedBox(height: 20), 
                      ],
                    ),
                  ),
                ),
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---
  
  Widget _buildBaseDropdown({
    required ThemeData theme,
    required String label,
    required Function(String) onSelected,
    required List<PopupMenuEntry<String>> items,
  }) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: PopupMenuButton<String>(
        onSelected: onSelected,
        offset: const Offset(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
              ),
              Icon(Icons.expand_more_rounded, size: 14, color: theme.hintColor),
            ],
          ),
        ),
        itemBuilder: (context) => items,
      ),
    );
  }

  PopupMenuItem<String> _buildPopupItem(ThemeData theme, String value, String label, bool isSelected) {
    return PopupMenuItem<String>(
      value: value,
      padding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(color: isSelected ? theme.primaryColor : Colors.transparent, borderRadius: BorderRadius.circular(4)),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          text: text.replaceAll('*', ''),
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          children: [
            if (text.contains('*'))
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerField({
    required String value, 
    required VoidCallback onTap,
    required ThemeData theme,
    required IconData icon,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        child: Row(
          children: [
            Container(
              width: 40,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(value, style: const TextStyle(color: Colors.black87, fontSize: 13)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextArea(ThemeData theme, TextEditingController controller, String hint) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: controller,
        maxLines: 4,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
          contentPadding: const EdgeInsets.all(12),
        ),
        style: const TextStyle(fontSize: 13, color: Colors.black87),
      ),
    );
  }

  void _fillFields(Map<String, dynamic> item) {
    setState(() {
      _plannedWorkController.text = item['planned_for_work'] ?? '';
      _completedWorkController.text = item['completed_work_text'] ?? item['work_completed_text'] ?? '';
      
      try {
        final pdt = item['planned_datetime'];
        if (pdt != null && pdt != "0000-00-00 00:00:00") {
          _plannedDateTime = DateFormat('yyyy-MM-dd HH:mm:ss').parse(pdt);
        }
        
        final cdt = item['completed_datetime'];
        if (cdt != null && cdt != "0000-00-00 00:00:00") {
          _completedDateTime = DateFormat('yyyy-MM-dd HH:mm:ss').parse(cdt);
        }
      } catch (e) {
        debugPrint('Error parsing dates: $e');
      }

      final wc = item['work_completed'];
      _isWorkCompleted = wc == "yes" || wc == "1" || wc == "Work Completed";
    });
    
    ToastHelper.showSuccess(context, 'Details loaded');
  }

  Widget _buildCardLabel(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          color: theme.primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value == "0000-00-00 00:00:00" ? 'N/A' : value,
          style: const TextStyle(fontSize: 11, color: Colors.black87),
        ),
      ],
    );
  }
}
