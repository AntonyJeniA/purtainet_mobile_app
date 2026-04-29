import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/providers/daily_logs_provider.dart';
import '../vehicles_page.dart';
import '../travel_rates_page.dart';
import '../attendance_types_page.dart';

class DailyLogsFilterBar extends StatefulWidget {
  final VoidCallback onRefresh;

  const DailyLogsFilterBar({
    super.key,
    required this.onRefresh,
  });

  @override
  State<DailyLogsFilterBar> createState() => _DailyLogsFilterBarState();
}

class _DailyLogsFilterBarState extends State<DailyLogsFilterBar> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();
  Timer? _searchDebounce;
  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  final Map<String, bool> _columnFilters = {
    'Select All': false,
    'Slno': true,
    'Shift Name': true,
    'Employee Name': true,
    'Project Name': true,
    'Start Date Time': true,
    'End Date Time': true,
    'Attendance Type': true,
    'Supervisor Name': false,
    'Worktype Name': false,
    'Att Payable': false,
    'Pay Overtime': false,
    'Invertiable': false,
    'Is Locked': false,
    'Created By': false,
    'Created At': false,
    'Updated By': false,
    'Updated At': false,
    'Edit': false,
  };

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<DailyLogsProvider>(context, listen: false);
    _searchController.text = provider.searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _menuSearchController.dispose();
    _searchDebounce?.cancel();
    _removeOverlay();
    _removeSearchFieldOverlay();
    super.dispose();
  }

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
    final provider = Provider.of<DailyLogsProvider>(context, listen: false);
    
    final Map<String, String> fields = {
      'shift_name': 'Shift Name',
      'supervisor_name': 'Supervisor Name',
      'employee_name': 'Employee Name',
      'project_name': 'Project Name',
      'worktype_name': 'Worktype Name',
      'start_time': 'Start Date Time',
      'end_time': 'End Date Time',
      'attendance_type': 'Attendance Type',
      'att_payable': 'Att Payable',
      'pay_overtime': 'Pay Overtime',
      'invertiable': 'Invertiable',
      'is_locked': 'Is Locked',
      'created_by': 'Created By',
      'created_at': 'Created At',
      'updated_by': 'Updated By',
      'updated_at': 'Updated At',
      'edit': 'Edit',
    };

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
                width: 180,
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: fields.entries.map((e) {
                    final isSelected = provider.searchField == e.key;
                    return InkWell(
                      onTap: () {
                        provider.setSearchField(e.key);
                        if (provider.searchQuery.isNotEmpty) widget.onRefresh();
                        _removeSearchFieldOverlay();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        color: isSelected ? theme.primaryColor : Colors.transparent,
                        child: Text(
                          e.value,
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

  void _onSearchChanged(String val) {
    if (!mounted) return;
    _searchDebounce?.cancel();
    final provider = Provider.of<DailyLogsProvider>(context, listen: false);
    _searchDebounce = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        provider.setSearchQuery(val);
        widget.onRefresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<DailyLogsProvider>(context);

    String displayDateStr = DateFormat('dd MMM yyyy').format(provider.selectedDate ?? DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildFilterMenuButton(theme),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSearchBar(theme, provider),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildExistingRemovedDropdown(theme, provider)),
              const SizedBox(width: 6),
              Expanded(child: _buildApprovedDropdown(theme, provider)),
              const SizedBox(width: 6),
              Expanded(child: _buildLogTypeDropdown(theme, provider)),
              const SizedBox(width: 6),
              Expanded(child: _buildTicketDatePicker(context, provider, displayDateStr)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterMenuButton(ThemeData theme) {
    return CompositedTransformTarget(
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
    );
  }

  Widget _buildSearchBar(ThemeData theme, DailyLogsProvider provider) {
    return Container(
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
                      _getSearchLabel(provider.searchField),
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
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search logs...',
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
    );
  }

  String _getSearchLabel(String field) {
    final Map<String, String> fields = {
      'shift_name': 'Shift',
      'supervisor_name': 'Supervisor',
      'employee_name': 'Name',
      'project_name': 'Project',
      'worktype_name': 'Worktype',
      'attendance_type': 'Log Type',
    };
    return fields[field] ?? 'Name';
  }

  Widget _buildExistingRemovedDropdown(ThemeData theme, DailyLogsProvider provider) {
    String label = 'Existing';
    if (provider.isDeleted == 'yes') label = 'Removed';
    if (provider.isDeleted == 'all') label = 'All';

    return _buildBaseDropdown(
      theme: theme,
      label: label,
      onSelected: (val) {
        provider.setIsDeleted(val);
        widget.onRefresh();
      },
      items: [
        _buildPopupItem(theme, 'no', 'Existing', provider.isDeleted == 'no'),
        _buildPopupItem(theme, 'yes', 'Removed', provider.isDeleted == 'yes'),
        _buildPopupItem(theme, 'all', 'All', provider.isDeleted == 'all'),
      ],
    );
  }

  Widget _buildApprovedDropdown(ThemeData theme, DailyLogsProvider provider) {
    return _buildBaseDropdown(
      theme: theme,
      label: provider.isApproved == 'yes' ? 'Approved' : 'Unapproved',
      onSelected: (val) {
        provider.setIsApproved(val);
        widget.onRefresh();
      },
      items: [
        _buildPopupItem(theme, 'yes', 'Approved', provider.isApproved == 'yes'),
        _buildPopupItem(theme, 'no', 'Unapproved', provider.isApproved == 'no'),
      ],
    );
  }

  Widget _buildLogTypeDropdown(ThemeData theme, DailyLogsProvider provider) {
    String label = 'Attendance type';
    if (provider.logType == 'Vehicle') label = 'Vehicles';
    if (provider.logType == 'Travel') label = 'Travels Rates';

    return _buildBaseDropdown(
      theme: theme,
      label: label,
      onSelected: (val) {
        if (val == 'Vehicle') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VehiclesPage()),
          );
        } else if (val == 'Travel') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const TravelRatesPage()),
          );
        } else if (val == 'Attendance') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AttendanceTypesPage()),
          );
        } else {
          provider.setLogType(val);
          widget.onRefresh();
        }
      },
      items: [
        _buildPopupItem(theme, 'Attendance', 'Attendance type', provider.logType == 'Attendance'),
        _buildPopupItem(theme, 'Vehicle', 'Vehicles', provider.logType == 'Vehicle'),
        _buildPopupItem(theme, 'Travel', 'Travels Rates', provider.logType == 'Travel'),
      ],
    );
  }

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
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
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
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildTicketDatePicker(BuildContext context, DailyLogsProvider provider, String displayStr) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: provider.selectedDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          builder: (context, child) {
            return Theme(
              data: theme.copyWith(
                dividerColor: Colors.transparent, // Remove unwanted lines
                colorScheme: theme.colorScheme.copyWith(
                  primary: theme.primaryColor,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          provider.setDate(picked);
          widget.onRefresh();
        }
      },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(color: theme.primaryColor.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 1))
          ],
        ),
        child: Row(
          children: [
            const SizedBox(width: 8),
            const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                displayStr,
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
