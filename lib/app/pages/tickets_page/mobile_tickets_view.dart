import 'dart:async';
import 'package:flutter/material.dart';
import 'package:purta_i_net/app/models/ticket_model.dart';
import 'package:purta_i_net/app/pages/tickets_page/new_ticket_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/elapse_details_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/summary_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/update_wip_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/ticket_details_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/view_tags_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/tag_users_dialog.dart';
import 'package:purta_i_net/app/pages/tickets_page/send_mail_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/travels_page.dart';
import 'package:purta_i_net/dropdown_service.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:purta_i_net/tokenstorage.dart';

// Custom painter for bottom bar with curved notch - Instagram style
class _BottomBarPainter extends CustomPainter {
  final Color color;

  _BottomBarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    // Start from top left
    path.moveTo(0, 0);

    // Straight line to start of center notch
    path.lineTo(size.width * 0.35, 0);

    // Center notch curve UPWARD - for + button (curve goes up from bottom)
    path.quadraticBezierTo(
      size.width * 0.38,
      0,
      size.width * 0.40,
      5,
    );
    path.quadraticBezierTo(
      size.width * 0.45,
      20,
      size.width * 0.50,
      20,
    );
    path.quadraticBezierTo(
      size.width * 0.55,
      20,
      size.width * 0.60,
      5,
    );
    path.quadraticBezierTo(
      size.width * 0.62,
      0,
      size.width * 0.65,
      0,
    );

    // Straight line to right edge
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    // Draw subtle shadow on top
    final borderPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MobileTicketsView extends StatefulWidget {
  final List<TicketModel> tickets;
  final bool isLoading;
  final String? errorMessage;
  final int currentPage;
  final int totalPages;
  final String? apiFromDate;
  final String? apiToDate;
  final VoidCallback onRefresh;
  final Function(int) onPageChanged;
  final Function(
    List<String> statusIds,
    List<String> stageIds, {
    bool bugs,
    bool taggedList,
    String isDeleted,
    List<String> companyCodes,
    String searchKeyword,
    String? fromDate,
    String? toDate,
  })? onFilterChanged;

  const MobileTicketsView({
    super.key,
    required this.tickets,
    required this.isLoading,
    this.errorMessage,
    required this.currentPage,
    required this.totalPages,
    this.apiFromDate,
    this.apiToDate,
    required this.onRefresh,
    required this.onPageChanged,
    this.onFilterChanged,
  });

  @override
  State<MobileTicketsView> createState() => _MobileTicketsViewState();
}

class _MobileTicketsViewState extends State<MobileTicketsView>
    with SingleTickerProviderStateMixin {
  bool _showExisting = true; // Toggle for Existing/Removed

  bool _taggedListEnabled = false;
  bool _showBugList = false;
  bool _previousBugState = false; // Track previous bug state
  bool _previousTaggedState = false; // Track previous tagged state
  bool _showStatusDropdown = false;
  String? _openMenuId;
  final Map<String, GlobalKey<TooltipState>> _statusTooltipKeys = {};
  int _checkbox1Index = 0;
  int _checkbox2Index = 1;
  bool _checkbox1Checked = true;
  bool _checkbox2Checked = true;

  // Manual status selections
  bool _redChecked = false;
  bool _orangeChecked = false;
  bool _greenChecked = false;
  bool _greyChecked = false;
  bool _blackChecked = false;

  // Filter menu visibility
  bool _showFilterMenu = false;

  bool get _isAnyDropdownOpen =>
      _showStatusDropdown ||
      _showCompaniesDropdown ||
      _showStagesDropdown ||
      _showFilterMenu;

  void _closeAllDropdowns() {
    if (_isAnyDropdownOpen) {
      setState(() {
        _showStatusDropdown = false;
        _showCompaniesDropdown = false;
        _showStagesDropdown = false;
        _showFilterMenu = false;
      });
    }
  }

  // Date selections
  DateTime? _startDate;
  DateTime? _endDate;

  // Method to show date picker dialog
  Future<void> _showDatePickerDialog(
      BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_startDate ?? DateTime.now())
          : (_endDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: theme.primaryColor,
              brightness: theme.brightness,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (!mounted) return;
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          // If end date is before start date, clear it
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
          // If start date is after end date, clear it
          if (_startDate != null && _startDate!.isAfter(_endDate!)) {
            _startDate = null;
          }
        }
      });
      // Trigger filter change to reload tickets with new dates
      if (mounted) {
        _notifyFilterChange();
      }
    }
  }

  // Companies dropdown
  bool _showCompaniesDropdown = false;
  Map<String, bool> _companySelections = {};
  Map<String, String> _companyCodeMap = {}; // Map company name to code
  String _companySearchQuery = '';

  // Search functionality
  String _searchKeyword = '';
  Timer? _searchDebounce;

  // Stages dropdown - will be populated from API
  bool _showStagesDropdown = false;
  Map<String, bool> _stageSelections = {};
  List<Map<String, dynamic>> _apiStages = []; // Store API stages data

  // Status data from API
  List<Map<String, dynamic>> _apiStatuses = []; // Store API statuses data

  // Sample data for tagged list
  final List<Map<String, dynamic>> _taggedListData = [
    {
      'id': 'TAG001',
      'title': 'UI Design Review',
      'description': 'Review the new dashboard UI design',
      'taggedBy': 'John Doe',
      'duration': '2h 30m',
      'status': 'completed',
    },
    {
      'id': 'TAG002',
      'title': 'API Integration',
      'description': 'Integrate payment gateway API',
      'taggedBy': 'Jane Smith',
      'duration': '4h 15m',
      'status': 'on going',
    },
    {
      'id': 'TAG003',
      'title': 'Database Optimization',
      'description': 'Optimize query performance',
      'taggedBy': 'Mike Johnson',
      'duration': '1h 45m',
      'status': 'not started',
    },
  ];

  // Sample data for bug list
  final List<Map<String, dynamic>> _bugListData = [
    {
      'id': 'BUG001',
      'title': 'Login Button Not Working',
      'description': 'Users unable to login on mobile devices',
      'severity': 'High',
      'reportedBy': 'Sarah Wilson',
      'duration': '3h 20m',
    },
    {
      'id': 'BUG002',
      'title': 'Image Upload Fails',
      'description': 'Profile image upload returns error 500',
      'severity': 'Medium',
      'reportedBy': 'Tom Brown',
      'duration': '5h 10m',
    },
    {
      'id': 'BUG003',
      'title': 'Notification Delay',
      'description': 'Push notifications arrive 5 minutes late',
      'severity': 'Low',
      'reportedBy': 'Emily Davis',
      'duration': '2h 05m',
    },
  ];

  // Filter selections
  Map<String, bool> _filterSelections = {
    'Select All': false,
    'Code': false,
    'Task Id': true,
    'Ticket No': false,
    'Date': true,
    'Address Code': false,
    'Address Name': false,
    'Contact Code': false,
    'Contact Name': false,
    'Project Code': false,
    'Project Short Name': false,
    'Ticket Detail': false,
    'Current Status Details': false,
    'Tagged Users': false,
    'Stage Name': false,
    'Status Name': false,
    'Priority Code': false,
    'Priority Name': false,
    'Duration': false,
    'Duration Start': false,
    'Duration End': false,
    'Ticket Mode': false,
    'Task List Code': false,
    'Reporting To': false,
    'Feedback By Name': false,
    'Edit': false,
  };

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _startAutoAnimation();
    _initializeCompanies();

    _loadDropdownData(); // Load stages and statuses from API
    _initializeDefaultDates(); // Set default dates from API
    _loadSavedViewSettings(); // Load saved view settings
  }

  @override
  void didUpdateWidget(MobileTicketsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update dates when API returns new default dates
    if (widget.apiFromDate != oldWidget.apiFromDate ||
        widget.apiToDate != oldWidget.apiToDate) {
      setState(() {
        _initializeDefaultDates();
      });
    }
  }

  // Initialize default dates from widget props (passed from parent)
  void _initializeDefaultDates() {
    // Parse dates from API if available (passed from parent component)
    if (widget.apiFromDate != null && widget.apiFromDate!.isNotEmpty) {
      try {
        _startDate = DateTime.parse(widget.apiFromDate!);
        debugPrint("📅 Set start date from parent API data: $_startDate");
      } catch (e) {
        debugPrint("⚠️ Failed to parse API fromdate: ${widget.apiFromDate}");
      }
    }

    if (widget.apiToDate != null && widget.apiToDate!.isNotEmpty) {
      try {
        _endDate = DateTime.parse(widget.apiToDate!);
        debugPrint("📅 Set end date from parent API data: $_endDate");
      } catch (e) {
        debugPrint("⚠️ Failed to parse API todate: ${widget.apiToDate}");
      }
    }

    // Note: Dates are primarily loaded from API in _loadDropdownData()
    // This method only handles dates passed from parent component
  }

  // Load saved view settings from server
  Future<void> _loadSavedViewSettings() async {
    try {
      debugPrint("🔄 Loading saved view settings...");

      // Call GET view settings API (user ID is fetched internally)
      final viewData = await TicketService().getViewSettings();

      if (viewData != null) {
        debugPrint("✅ Loaded saved view settings: $viewData");

        if (!mounted) return;
        // Apply settings to UI
        setState(() {
          // Apply status selections
          if (viewData['status'] != null && viewData['status'] is List) {
            final statusList = viewData['status'] as List;
            _redChecked = statusList.contains('1');
            _orangeChecked = statusList.contains('2');
            _greenChecked = statusList.contains('3');
            _greyChecked = statusList.contains('4');
            _blackChecked = statusList.contains('5');
            debugPrint(
                "✅ Applied status filters: Red=$_redChecked, Orange=$_orangeChecked, Green=$_greenChecked, Grey=$_greyChecked, Black=$_blackChecked");
          }

          // Apply stage selections
          if (viewData['stages'] != null && viewData['stages'] is List) {
            final stagesList = viewData['stages'] as List;
            // Update stage selections map
            for (var stage in _apiStages) {
              final stageId = stage['stage_id'].toString();
              _stageSelections[stage['stage_name']] =
                  stagesList.contains(stageId);
            }
            debugPrint("✅ Applied stage filters: $_stageSelections");
          }

          // Apply date range
          if (viewData['from_date'] != null &&
              viewData['from_date'].toString().isNotEmpty) {
            try {
              _startDate = DateTime.parse(viewData['from_date']);
              debugPrint("✅ Applied start date: $_startDate");
            } catch (e) {
              debugPrint(
                  "⚠️ Failed to parse from_date: ${viewData['from_date']}");
            }
          }

          if (viewData['to_date'] != null &&
              viewData['to_date'].toString().isNotEmpty) {
            try {
              _endDate = DateTime.parse(viewData['to_date']);
              debugPrint("✅ Applied end date: $_endDate");
            } catch (e) {
              debugPrint("⚠️ Failed to parse to_date: ${viewData['to_date']}");
            }
          }

          // Apply company selections
          if (viewData['companies'] != null && viewData['companies'] is List) {
            final companiesList = viewData['companies'] as List;
            for (var companyCode in companiesList) {
              // Find company name by code and mark as selected
              _companyCodeMap.forEach((name, code) {
                if (code == companyCode) {
                  _companySelections[name] = true;
                }
              });
            }
            debugPrint(
                "✅ Applied company filters: ${companiesList.length} companies selected");
          }
        });

        // Trigger filter change to reload tickets with saved settings
        if (mounted) {
          _notifyFilterChange();
        }

        debugPrint("✅ Saved view settings applied successfully!");
      } else {
        debugPrint("ℹ️ No saved view settings found or failed to load");
      }
    } catch (e) {
      debugPrint("❌ Error loading saved view settings: $e");
    }
  }

  // Load dropdown data from API
  Future<void> _loadDropdownData() async {
    final dropdownService = DropdownService();

    // Load stages first
    final stagesResult = await dropdownService.getTaskStages();
    if (stagesResult['success'] == true && stagesResult['stages'] != null) {
      if (!mounted) return;
      setState(() {
        _apiStages = List<Map<String, dynamic>>.from(stagesResult['stages']);

        // Initialize stage selections with "Select All" first
        _stageSelections = {'Select All': false};

        // Add each stage from API, default "Work" to true
        for (var stage in _apiStages) {
          final stageName = stage['stage_name'] ?? 'Unknown';
          // Default "Work" stage to selected
          _stageSelections[stageName] = stageName.toLowerCase() == 'work';
        }

        debugPrint("✅ Loaded ${_apiStages.length} stages from API");
        debugPrint("📋 Default stage: Work (selected)");
      });
    }

    // Load statuses
    final statusResult = await dropdownService.getStatusList();
    if (statusResult['success'] == true && statusResult['statuses'] != null) {
      if (!mounted) return;
      setState(() {
        _apiStatuses =
            List<Map<String, dynamic>>.from(statusResult['statuses']);
        debugPrint("✅ Loaded ${_apiStatuses.length} statuses from API");
      });
    }

    // Load default date range from API (after stages/statuses are loaded)
    final dateRangeResult = await dropdownService.getDefaultDateRange();
    if (dateRangeResult['success'] == true) {
      final fromDate = dateRangeResult['fromdate'];
      final toDate = dateRangeResult['todate'];

      if (fromDate != null && toDate != null) {
        if (!mounted) return;
        setState(() {
          try {
            _startDate = DateTime.parse(fromDate);
            _endDate = DateTime.parse(toDate);
            debugPrint(
                "✅ Set dates from API - From: $_startDate, To: $_endDate");
          } catch (e) {
            debugPrint("⚠️ Failed to parse API dates: $e");
          }
        });
      }
    } else {
      // Fallback: Use current month if API doesn't return dates
      debugPrint("⚠️ API didn't return dates, using current month as fallback");
      final now = DateTime.now();
      if (!mounted) return;
      setState(() {
        _startDate = DateTime(now.year, now.month, 1);
        _endDate = now;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _startAutoAnimation() {
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _checkbox1Index = (_checkbox1Index + 1) % 5;
          _checkbox2Index = (_checkbox2Index + 1) % 5;
        });
        _startAutoAnimation();
      }
    });
  }

  // Initialize companies from API
  Future<void> _initializeCompanies() async {
    debugPrint("========== LOADING COMPANIES FROM API ==========");

    final ticketService = TicketService();
    final result = await ticketService.getCompaniesList();

    if (result['success'] == true && result['companies'] != null) {
      final companies = List<Map<String, dynamic>>.from(result['companies']);

      if (!mounted) return;
      setState(() {
        // Initialize company selections with "Select All" first
        _companySelections = {'Select All': false};
        _companyCodeMap = {};

        // Add each company from API
        for (var company in companies) {
          final companyName = company['name'] ?? 'Unknown';
          final companyCode = company['code'] ?? '';
          _companySelections[companyName] = false;
          _companyCodeMap[companyName] = companyCode; // Store code mapping
        }

        debugPrint("✅ Loaded ${companies.length} companies from API");
      });
    } else {
      debugPrint("❌ Failed to load companies: ${result['message']}");
    }
  }

  Color _getCheckbox1Color() {
    const colors = [
      Colors.red,
      Colors.orange,
      Colors.green,
      Colors.grey,
      Colors.black
    ];
    return colors[_checkbox1Index];
  }

  Color _getCheckbox2Color() {
    const colors = [
      Colors.red,
      Colors.orange,
      Colors.green,
      Colors.grey,
      Colors.black
    ];
    return colors[_checkbox2Index];
  }

  // Get selected status IDs for API filtering
  List<String> _getSelectedStatusIds() {
    List<String> statusIds = [];

    // Map checkboxes to status IDs from API
    if (_apiStatuses.isNotEmpty) {
      for (var status in _apiStatuses) {
        final statusName = status['name']?.toLowerCase() ?? '';
        final statusId = status['id']?.toString() ?? '';

        if ((statusName == 'not started' && _redChecked) ||
            (statusName == 'on going' && _orangeChecked) ||
            (statusName == 'completed' && _greenChecked) ||
            (statusName == 'rework' && _greyChecked) ||
            (statusName == 'on hold' && _blackChecked)) {
          statusIds.add(statusId);
        }
      }
    }

    return statusIds;
  }

  // Get selected stage IDs for API filtering
  List<String> _getSelectedStageIds() {
    List<String> stageIds = [];

    // Get selected stages from checkboxes
    _stageSelections.forEach((stageName, isSelected) {
      if (isSelected && stageName != 'Select All') {
        // Find the stage ID from API data
        final stage = _apiStages.firstWhere(
          (s) => s['stage_name']?.toLowerCase() == stageName.toLowerCase(),
          orElse: () => {},
        );

        if (stage.isNotEmpty) {
          stageIds.add(stage['stage_id']?.toString() ?? '');
        }
      }
    });

    // If no stages selected, default to "Work" (ID: 3)
    if (stageIds.isEmpty) {
      final workStage = _apiStages.firstWhere(
        (s) => s['stage_name']?.toLowerCase() == 'work',
        orElse: () => {},
      );
      if (workStage.isNotEmpty) {
        stageIds.add(workStage['stage_id']?.toString() ?? '3');
      } else {
        stageIds.add('3'); // Fallback to ID 3
      }
    }

    return stageIds;
  }

  // Apply filters - notify parent to reload tickets from API
  void _applyFilters() {
    if (widget.onFilterChanged != null) {
      final statusIds = _getSelectedStatusIds();
      final stageIds = _getSelectedStageIds();

      debugPrint("🔍 Applying filters - calling API:");
      debugPrint("   Status IDs: $statusIds");
      debugPrint("   Stage IDs: $stageIds");

      widget.onFilterChanged!(statusIds, stageIds);
    }
  }

  // Client-side filtering (until server-side filtering is implemented)
  List<TicketModel> _getFilteredTickets() {
    // Get selected statuses
    List<String> selectedStatuses = [];
    if (_redChecked) selectedStatuses.add('not started');
    if (_orangeChecked) selectedStatuses.add('on going');
    if (_greenChecked) selectedStatuses.add('completed');
    if (_greyChecked) selectedStatuses.add('rework');
    if (_blackChecked) selectedStatuses.add('on hold');

    // Get selected stages
    List<String> selectedStages = [];
    _stageSelections.forEach((stageName, isSelected) {
      if (isSelected && stageName != 'Select All') {
        selectedStages.add(stageName.toLowerCase());
      }
    });

    // Filter tickets by both status and stage
    return widget.tickets.where((ticket) {
      // Check status filter (if any status is selected)
      bool statusMatch = selectedStatuses.isEmpty ||
          selectedStatuses.contains(ticket.statusName?.toLowerCase());

      // Check stage filter (if any stage is selected)
      bool stageMatch = selectedStages.isEmpty ||
          selectedStages.contains(ticket.stageName?.toLowerCase());

      return statusMatch && stageMatch;
    }).toList();
  }

  // Check if no stage is selected (excluding "Select All")
  bool _isNoStageSelected() {
    return _stageSelections.entries
        .where((entry) => entry.key != 'Select All')
        .every((entry) => !entry.value);
  }

  // Check if no status is selected
  bool _isNoStatusSelected() {
    return !_redChecked &&
        !_orangeChecked &&
        !_greenChecked &&
        !_greyChecked &&
        !_blackChecked;
  }

  // Notify parent about filter changes
  void _notifyFilterChange() {
    if (widget.onFilterChanged == null) return;

    // Get selected status IDs
    List<String> selectedStatusIds = [];
    if (_redChecked) selectedStatusIds.add('1');
    if (_orangeChecked) selectedStatusIds.add('2');
    if (_greenChecked) selectedStatusIds.add('3');
    if (_greyChecked) selectedStatusIds.add('4');
    if (_blackChecked) selectedStatusIds.add('5');

    // Get selected stage IDs
    List<String> selectedStageIds = [];
    _stageSelections.forEach((stageName, isSelected) {
      if (isSelected && stageName != 'Select All') {
        // Find stage ID from API data
        final stage = _apiStages.firstWhere(
          (s) => s['stage_name'] == stageName,
          orElse: () => {},
        );
        if (stage.isNotEmpty) {
          selectedStageIds.add(stage['stage_id'].toString());
        }
      }
    });

    // Don't default to "Work" - let parent handle empty stage list
    // If no stages selected, parent will show message

    // Get selected company codes
    List<String> selectedCompanyCodes = [];
    _companySelections.forEach((company, isSelected) {
      if (isSelected && company != 'Select All') {
        // Use the actual company code from the map
        final companyCode = _companyCodeMap[company];
        if (companyCode != null && companyCode.isNotEmpty) {
          selectedCompanyCodes.add(companyCode);
        }
      }
    });

    // Get is_deleted value based on Existing/Removed toggle
    String isDeleted = _showExisting ? '0' : '1';

    // Format dates for API (YYYY-MM-DD)
    String? fromDate;
    String? toDate;
    if (_startDate != null) {
      fromDate =
          '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}';
    }
    if (_endDate != null) {
      toDate =
          '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}';
    }

    // Notify parent to fetch filtered tickets from API with all parameters
    widget.onFilterChanged!(
      selectedStatusIds,
      selectedStageIds,
      bugs: _showBugList,
      taggedList: _taggedListEnabled,
      isDeleted: isDeleted,
      companyCodes: selectedCompanyCodes,
      searchKeyword: _searchKeyword,
      fromDate: fromDate,
      toDate: toDate,
    );

    // Note: Auto-save is now handled by parent component (tickets_list_view.dart)
    // after successful API call, following the web behavior
  }

  // Note: Auto-save functionality moved to parent component (tickets_list_view.dart)
  // This follows the web behavior where save happens after successful API call

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: _closeAllDropdowns,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Column(
            children: [
              _buildTopBar(theme),
              _buildViewToggles(theme),
              Expanded(
                child: _buildTicketsList(theme),
              ),
              _buildBottomBar(theme),
            ],
          ),
          // Fixed right side buttons (WhatsApp Meta AI style)
          _buildFixedRightButtons(theme),
          // Status dropdown with highest z-index
          if (_showStatusDropdown) _buildStatusDropdown(theme),
          // Filter menu
          if (_showFilterMenu) _buildFilterMenu(theme),
          // Companies dropdown - show above
          if (_showCompaniesDropdown) _buildCompaniesDropdown(theme),
          // Stages dropdown - show above
          if (_showStagesDropdown) _buildStagesDropdown(theme),
        ],
      ),
    );
  }

  // Top Bar: Filters, Search, Pagination
  Widget _buildTopBar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          // 3-dot menu button (smaller)
          InkWell(
            onTap: () {
              setState(() {
                if (!_showFilterMenu) {
                  _showStatusDropdown = false;
                  _showCompaniesDropdown = false;
                  _showStagesDropdown = false;
                }
                _showFilterMenu = !_showFilterMenu;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.more_vert, size: 18, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
          // Longer search bar
          Expanded(
            flex: 12,
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outline),
                borderRadius: BorderRadius.circular(4),
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchKeyword = value;
                  });

                  // Cancel previous timer
                  _searchDebounce?.cancel();

                  // Start new timer - search after 800ms of no typing
                  _searchDebounce =
                      Timer(const Duration(milliseconds: 800), () {
                    if (mounted) {
                      _notifyFilterChange(); // Trigger search automatically
                    }
                  });
                },
                onSubmitted: (value) {
                  // Cancel debounce and search immediately when user presses enter
                  _searchDebounce?.cancel();
                  if (mounted) {
                    _notifyFilterChange();
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search...',
                  hintStyle: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.search, color: theme.textTheme.bodySmall?.color, size: 18),
                    onPressed: () {
                      _searchDebounce?.cancel(); // Cancel debounce
                      if (mounted) {
                        _notifyFilterChange(); // Search immediately
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Smaller pagination
          Row(
            children: [
              InkWell(
                onTap: widget.currentPage > 1
                    ? () => widget.onPageChanged(widget.currentPage - 1)
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_left,
                    size: 18,
                    color: widget.currentPage > 1
                        ? theme.primaryColor
                        : theme.colorScheme.outline,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.primaryColor, width: 1),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text('${widget.currentPage}',
                    style: TextStyle(fontSize: 11, color: theme.primaryColor, fontWeight: FontWeight.bold)),
              ),
              InkWell(
                onTap: widget.currentPage < widget.totalPages
                    ? () => widget.onPageChanged(widget.currentPage + 1)
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: widget.currentPage < widget.totalPages
                        ? theme.primaryColor
                        : theme.colorScheme.outline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // View Toggles: Existing/Removed toggle, Date pickers, Status checkboxes - MINIMAL WHITE SPACE
  Widget _buildViewToggles(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          // Existing/Removed toggle button
          Container(
            height: 36,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: PopupMenuButton<String>(
              onSelected: (value) {
                setState(() {
                  _showExisting = value == 'existing';
                });
                _notifyFilterChange(); // Reload tickets with new is_deleted value
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showExisting ? 'Existing' : 'Removed',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'existing',
                  child: Container(
                    color: _showExisting ? theme.colorScheme.primary : theme.colorScheme.surface,
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Existing',
                      style: TextStyle(
                        color: _showExisting ? theme.colorScheme.onPrimary : theme.textTheme.bodyMedium?.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'removed',
                  child: Container(
                    color: !_showExisting ? theme.colorScheme.outline : theme.colorScheme.surface,
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      'Removed',
                      style: TextStyle(
                        color: !_showExisting ? theme.textTheme.bodyMedium?.color : theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Date selection fields matching the design
          Expanded(
            child: Row(
              children: [
                // Start Date Field - Icon with selected date display
                Expanded(
                  child: InkWell(
                    onTap: () => _showDatePickerDialog(context, true),
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomLeft: Radius.circular(4),
                              ),
                            ),
                            child: const Icon(Icons.calendar_today,
                                size: 16, color: Colors.white),
                          ),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                _startDate != null
                                    ? '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}'
                                    : 'Start Date',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: _startDate != null
                                        ? theme.textTheme.bodyMedium?.color
                                        : theme.textTheme.bodySmall?.color),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // End Date Field - Icon with selected date display
                Expanded(
                  child: InkWell(
                    onTap: () => _showDatePickerDialog(context, false),
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                bottomLeft: Radius.circular(4),
                              ),
                            ),
                            child: const Icon(Icons.calendar_today,
                                size: 16, color: Colors.white),
                          ),
                          Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                _endDate != null
                                    ? '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}'
                                    : 'End Date',
                                style: TextStyle(
                                    fontSize: 10,
                                    color: _endDate != null
                                        ? theme.textTheme.bodyMedium?.color
                                        : theme.textTheme.bodySmall?.color),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          // Auto-animating status checkboxes with dropdown
          InkWell(
            onTap: () {
              setState(() {
                if (!_showStatusDropdown) {
                  _showFilterMenu = false;
                  _showCompaniesDropdown = false;
                  _showStagesDropdown = false;
                }
                _showStatusDropdown = !_showStatusDropdown;
              });
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color:
                        _checkbox1Checked ? _getCheckbox1Color() : theme.colorScheme.surface,
                    border: Border.all(color: _getCheckbox1Color(), width: 2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: _checkbox1Checked
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color:
                        _checkbox2Checked ? _getCheckbox2Color() : theme.colorScheme.surface,
                    border: Border.all(color: _getCheckbox2Color(), width: 2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: _checkbox2Checked
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  // Tickets List with enhanced cards and pull-to-refresh
  Widget _buildTicketsList(ThemeData theme) {
    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.errorMessage != null) {
      return Center(
          child: Text(widget.errorMessage!,
              style: const TextStyle(color: Colors.red)));
    }

    // Show bug list if bug button is clicked - use real API data
    if (_showBugList) {
      if (widget.tickets.isEmpty) {
        return const Center(
          child: Text(
            'No Records found.....',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: () async {
          widget.onRefresh();
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          itemCount: widget.tickets.length,
          itemBuilder: (context, index) {
            final ticket = widget.tickets[index];
            return _buildTicketCard(ticket, theme);
          },
        ),
      );
    }

    // Show tagged list if tagged button is enabled - use real API data
    if (_taggedListEnabled) {
      if (widget.tickets.isEmpty) {
        return const Center(
          child: Text(
            'No Records found.....',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: () async {
          widget.onRefresh();
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          itemCount: widget.tickets.length,
          itemBuilder: (context, index) {
            final ticket = widget.tickets[index];
            return _buildTicketCard(ticket, theme);
          },
        ),
      );
    }

    // Check if no status is selected
    if (_isNoStatusSelected()) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.filter_list, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.4)),
              const SizedBox(height: 16),
              Text(
                'Please select minimum one status level.....',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.textTheme.bodySmall?.color,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Check if no stage is selected
    if (_isNoStageSelected()) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.filter_list, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.4)),
              const SizedBox(height: 16),
              Text(
                'Please select minimum one Stage level.....',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.textTheme.bodySmall?.color,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final filteredTickets = _getFilteredTickets();

    if (filteredTickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.4)),
              const SizedBox(height: 16),
              Text(
                'No tickets found for selected filters',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.textTheme.bodySmall?.color,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        widget.onRefresh();
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        itemCount: filteredTickets.length,
        itemBuilder: (context, index) {
          final ticket = filteredTickets[index];
          return _buildTicketCard(ticket, theme);
        },
      ),
    );
  }

  // Enhanced Ticket Card - Matching wireframe design exactly
  Widget _buildTicketCard(TicketModel ticket, ThemeData theme) {
    final statusColor = _getStatusColor(ticket.statusName ?? '');

    return Card(
      margin: const EdgeInsets.only(bottom: 10, left: 0, right: 0),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Round status indicator (left) + Ticket Details + Task ID (right)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Round status indicator with menu - LEFT TOP CORNER
                PopupMenuButton(
                  onOpened: () {
                    if (mounted) {
                      _closeAllDropdowns();
                      setState(() => _openMenuId = ticket.code);
                    }
                  },
                  onCanceled: () {
                    if (mounted) setState(() => _openMenuId = null);
                  },
                  onSelected: (value) async {
                    setState(() => _openMenuId = null);
                    // Handle menu actions
                    switch (value) {
                      case 'view':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TicketDetailsPage(
                              ticket: ticket,
                            ),
                          ),
                        );
                        break;
                      case 'update_wip':
                        // Navigate to Update WIP page
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UpdateWipPage(
                              ticketTitle: ticket.ticketDetail,
                              ticketId: ticket.code,
                            ),
                          ),
                        );

                        if (!mounted) return;
                        // If WIP was saved successfully, refresh the ticket list
                        if (result == true) {
                          widget.onRefresh();
                        }
                        break;
                      case 'travels':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TravelsPage(
                              ticketId: ticket.taskId ?? '',
                              ticketCode: ticket.code ?? '',
                            ),
                          ),
                        );
                        break;
                      case 'send_mail':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SendMailPage(
                              ticketId: ticket.taskId ?? '',
                              ticketCode: ticket.code ?? '',
                              companyName: ticket.addressName ?? '',
                              addressCode: ticket.addressCode ?? '',
                            ),
                          ),
                        );
                        break;
                      case 'tag_users':
                        // Navigate to Tag Users dialog
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TagUsersDialog(
                              ticketCode: ticket.code ?? '',
                              ticketTitle: ticket.ticketDetail ?? '',
                              onTagged: () {
                                if (mounted) {
                                  widget.onRefresh();
                                }
                              },
                            ),
                          ),
                        );
                        if (!mounted) return;
                        break;
                      case 'view_tags':
                        // Navigate to View Tags page
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ViewTagsPage(
                              ticketCode: ticket.code ?? '',
                              ticketTitle: ticket.ticketDetail ?? 'Ticket',
                            ),
                          ),
                        );
                        break;
                    }
                  },
                  icon: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 28),
                    ),
                  ),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          Icon(Icons.visibility, size: 18),
                          SizedBox(width: 8),
                          Text('View Details'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'update_wip',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18),
                          SizedBox(width: 8),
                          Text('Update WIP'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'travels',
                      child: Row(
                        children: [
                          Icon(Icons.directions_car, size: 18),
                          SizedBox(width: 8),
                          Text('Travels'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'send_mail',
                      child: Row(
                        children: [
                          Icon(Icons.mail, size: 18),
                          SizedBox(width: 8),
                          Text('Send Mail'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'tag_users',
                      child: Row(
                        children: [
                          Icon(Icons.local_offer, size: 18),
                          SizedBox(width: 8),
                          Text('Tag Users'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'view_tags',
                      child: Row(
                        children: [
                          Icon(Icons.info, size: 18),
                          SizedBox(width: 8),
                          Text('View Tags'),
                        ],
                      ),
                    ),
                  ],
                  padding: EdgeInsets.zero,
                  offset: const Offset(0, 50),
                ),
                const SizedBox(width: 8),
                // Ticket Details - RIGHT NEXT TO STATUS INDICATOR (bolder and larger)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.ticketDetail ?? 'No details',
                        style: TextStyle(
                            fontSize: 16,
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Task ID - RIGHT TOP CORNER (smaller)
                Text(
                  ticket.taskListCode ?? 'N/A',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Current Status Details - LARGER BOX
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                ticket.currentStatusDetails ?? 'N/A',
                style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color),
                maxLines: 3,
              ),
            ),
            const SizedBox(height: 10),
            // Bottom row: Reporting To (left) & Duration (right)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Reporting To - BOTTOM LEFT
                Expanded(
                  child: Text(
                    ticket.reportingTo ?? 'N/A',
                    style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                  ),
                ),
                const SizedBox(width: 8),
                // Duration - BOTTOM RIGHT CORNER
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: theme.textTheme.bodySmall?.color),
                    const SizedBox(width: 4),
                    Text(
                      ticket.duration ?? 'N/A',
                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Bottom Bar: Curved notch design with elevated "+" button
  Widget _buildBottomBar(ThemeData theme) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Bottom navigation bar with curved notch
        CustomPaint(
          painter: _BottomBarPainter(color: theme.colorScheme.surface),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Companies
                _buildBottomNavItem(Icons.business, 'Companies', theme),
                // Stages
                _buildBottomNavItem(Icons.layers, 'Stages', theme),
                // Spacer for the elevated button
                const SizedBox(width: 56),
                // Elapse
                _buildBottomNavItem(Icons.timer, 'Elapse', theme),
                // Summary
                _buildBottomNavItem(Icons.summarize, 'Summary', theme),
              ],
            ),
          ),
        ),
        // Elevated "+" button
        Positioned(
          top: -20,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: theme.primaryColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              onPressed: () {
                _navigateToNewTicket(context);
              },
              icon: const Icon(Icons.add, size: 32, color: Colors.white),
              padding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    );
  }

  // WhatsApp-style bottom navigation item
  Widget _buildBottomNavItem(IconData icon, String label, ThemeData theme) {
    final isSame = (label == 'Companies' && _showCompaniesDropdown) || 
                   (label == 'Stages' && _showStagesDropdown);
    return InkWell(
      onTap: () {
        if (label == 'Companies') {
          setState(() {
            _showCompaniesDropdown = !_showCompaniesDropdown;
            // Close other dropdowns
            if (_showCompaniesDropdown) {
              _showStagesDropdown = false;
              _showStatusDropdown = false;
              _showFilterMenu = false;
            }
          });
        } else if (label == 'Stages') {
          setState(() {
            _showStagesDropdown = !_showStagesDropdown;
            // Close other dropdowns
            if (_showStagesDropdown) {
              _showCompaniesDropdown = false;
              _showStatusDropdown = false;
              _showFilterMenu = false;
            }
          });
        } else if (label == 'Elapse') {
          _closeAllDropdowns();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ElapseDetailsPage(),
            ),
          );
        } else if (label == 'Summary') {
          _closeAllDropdowns();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const SummaryPage(),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: isSame ? theme.primaryColor : theme.textTheme.bodySmall?.color),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: isSame ? theme.primaryColor : theme.textTheme.bodySmall?.color),
            ),
          ],
        ),
      ),
    );
  }

  // Fixed right-bottom corner buttons
  Widget _buildFixedRightButtons(ThemeData theme) {
    return Positioned(
      right: 12,
      bottom: 90,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tagged list toggle button
          InkWell(
            onTap: () {
              setState(() {
                if (_taggedListEnabled) {
                  // Disabling tagged list - restore previous bug state
                  _taggedListEnabled = false;
                  _showBugList = _previousBugState;
                } else {
                  // Enabling tagged list - save current bug state and disable bugs
                  _previousBugState = _showBugList;
                  _taggedListEnabled = true;
                  _showBugList = false;
                }
              });
              _notifyFilterChange(); // Notify parent to reload with tagged list filter
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color:
                    _taggedListEnabled ? theme.primaryColor : theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.list_alt,
                size: 24,
                color: _taggedListEnabled ? Colors.white : theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Bugs button
          InkWell(
            onTap: () {
              setState(() {
                if (_showBugList) {
                  // Disabling bugs - restore previous tagged state
                  _showBugList = false;
                  _taggedListEnabled = _previousTaggedState;
                } else {
                  // Enabling bugs - save current tagged state and disable tagged list
                  _previousTaggedState = _taggedListEnabled;
                  _showBugList = true;
                  _taggedListEnabled = false;
                }
              });
              _notifyFilterChange(); // Notify parent to reload with bugs filter
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _showBugList ? theme.primaryColor : theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.bug_report,
                  size: 24,
                  color: _showBugList ? Colors.white : theme.textTheme.bodyMedium?.color),
            ),
          ),
        ],
      ),
    );
  }

  // Status dropdown widget with highest z-index - using API data
  Widget _buildStatusDropdown(ThemeData theme) {
    if (_apiStatuses.isEmpty) {
      return Positioned(
        top: 120,
        right: 12,
        child: GestureDetector(
          onTap: () {}, // Prevent tap through to background
          child: Material(
            elevation: 16,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 50,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: theme.colorScheme.outline, width: 1),
              ),
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      top: 120,
      right: 12,
      child: GestureDetector(
        onTap: () {}, // Prevent tap through to background
        child: Material(
          elevation: 16,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 50,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: theme.colorScheme.outline, width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _apiStatuses.map((status) {
                final statusName = status['name'] ??
                    'Unknown'; // API uses 'name', not 'status_name'
                final statusColorFromAPI =
                    status['color'] ?? 'grey'; // Get color from API

                // Map API color string to Flutter Color
                Color statusColor;
                switch (statusColorFromAPI.toLowerCase()) {
                  case 'red':
                    statusColor = Colors.red;
                    break;
                  case 'orange':
                    statusColor = Colors.orange;
                    break;
                  case 'green':
                    statusColor = Colors.green;
                    break;
                  case 'grey':
                  case 'gray':
                    statusColor = Colors.grey[600]!;
                    break;
                  case 'black':
                    statusColor = Colors.black;
                    break;
                  default:
                    statusColor = Colors.grey[400]!;
                }

                // Map status to checkbox state
                bool isChecked;
                switch (statusName.toLowerCase()) {
                  case 'not started':
                    isChecked = _redChecked;
                    break;
                  case 'on going':
                  case 'ongoing':
                    isChecked = _orangeChecked;
                    break;
                  case 'completed':
                    isChecked = _greenChecked;
                    break;
                  case 'rework':
                    isChecked = _greyChecked;
                    break;
                  case 'on hold':
                    isChecked = _blackChecked;
                    break;
                  default:
                    isChecked = false;
                }

                final tooltipKey = _statusTooltipKeys.putIfAbsent(
                    statusName, () => GlobalKey<TooltipState>());
                return _buildStatusDropdownItem(
                  statusName,
                  statusColor,
                  isChecked,
                  () {
                    setState(() {
                      // Toggle the appropriate checkbox based on status name
                      switch (statusName.toLowerCase()) {
                        case 'not started':
                          _redChecked = !_redChecked;
                          break;
                        case 'on going':
                        case 'ongoing':
                          _orangeChecked = !_orangeChecked;
                          break;
                        case 'completed':
                          _greenChecked = !_greenChecked;
                          break;
                        case 'rework':
                          _greyChecked = !_greyChecked;
                          break;
                        case 'on hold':
                          _blackChecked = !_blackChecked;
                          break;
                      }

                      // Notify parent to fetch filtered tickets
                      _notifyFilterChange();
                    });
                  },
                  tooltipKey,
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  // Status dropdown item - only colored bar with checkbox (no text)
  Widget _buildStatusDropdownItem(String label, Color color, bool isChecked,
      VoidCallback onTap, GlobalKey<TooltipState> tooltipKey) {
    final theme = Theme.of(context);
    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.longPress,
      preferBelow: false,
      key: tooltipKey,
      child: GestureDetector(
        onTap: () {
          tooltipKey.currentState?.ensureTooltipVisible();
          onTap();
        },
        child: Container(
          height: 40,
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isChecked ? Colors.white : color,
                border: Border.all(
                  color: theme.colorScheme.surface,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: isChecked ? Icon(Icons.check, size: 16, color: color) : null,
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'not started':
        return Colors.red;
      case 'ongoing':
      case 'on going':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'on hold':
        return Colors.grey;
      case 'rework':
        return Colors.grey[600]!;
      default:
        return Colors.grey[400]!;
    }
  }

  // Filter menu widget - COMPACT SIZE
  Widget _buildFilterMenu(ThemeData theme) {
    return Positioned(
      top: 60,
      left: 12,
      child: GestureDetector(
        onTap: () {}, // Prevent tap through to background
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 200,
            constraints: const BoxConstraints(maxHeight: 400),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with search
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
                    decoration: InputDecoration(
                      hintText: 'Search here...',
                      hintStyle: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide(color: theme.colorScheme.outline),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                // Filter options list
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: _filterSelections.keys.map((key) {
                      return CheckboxListTile(
                        title: Text(
                          key,
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: _filterSelections[key],
                        onChanged: (value) {
                          setState(() {
                            if (key == 'Select All') {
                              // Toggle all
                              _filterSelections.forEach((k, v) {
                                _filterSelections[k] = value ?? false;
                              });
                            } else {
                              _filterSelections[key] = value ?? false;
                              // Update Select All based on other selections
                              bool allSelected = _filterSelections.entries
                                  .where((e) => e.key != 'Select All')
                                  .every((e) => e.value);
                              _filterSelections['Select All'] = allSelected;
                            }
                          });
                        },
                        dense: true,
                        visualDensity:
                            const VisualDensity(horizontal: -4, vertical: -4),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: theme.primaryColor,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Navigate to new ticket creation page
  void _navigateToNewTicket(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NewTicketPage(),
      ),
    );
  }

  // Companies dropdown widget - show above with reduced width
  Widget _buildCompaniesDropdown(ThemeData theme) {
    final filteredCompanies = _companySelections.keys
        .where((company) =>
            company.toLowerCase().contains(_companySearchQuery.toLowerCase()))
        .toList();

    return Positioned(
      bottom: 80,
      left: 12,
      right: 12,
      child: GestureDetector(
        onTap: () {}, // Prevent tap through to background
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: MediaQuery.of(context).size.width * 0.7,
            constraints: const BoxConstraints(maxHeight: 300),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with search
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withOpacity(0.1),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(8),
                      topRight: Radius.circular(8),
                    ),
                  ),
                  child: TextField(
                    onChanged: (value) {
                      setState(() => _companySearchQuery = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search companies...',
                      hintStyle: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4),
                        borderSide: BorderSide(color: theme.colorScheme.outline),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      isDense: true,
                      prefixIcon: const Icon(Icons.search, size: 18),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                // Companies list
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    children: filteredCompanies.map((company) {
                      return CheckboxListTile(
                        title: Text(
                          company,
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: _companySelections[company],
                        onChanged: (value) {
                          setState(() {
                            if (company == 'Select All') {
                              _companySelections.forEach((k, v) {
                                _companySelections[k] = value ?? false;
                              });
                            } else {
                              _companySelections[company] = value ?? false;
                              bool allSelected = _companySelections.entries
                                  .where((e) => e.key != 'Select All')
                                  .every((e) => e.value);
                              _companySelections['Select All'] = allSelected;
                            }
                          });
                          _notifyFilterChange(); // Reload tickets with selected companies
                        },
                        dense: true,
                        visualDensity:
                            const VisualDensity(horizontal: -4, vertical: -4),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: theme.primaryColor,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Stages dropdown widget - show above with smaller width - using API data
  Widget _buildStagesDropdown(ThemeData theme) {
    // If no stages loaded yet, show loading
    if (_stageSelections.isEmpty) {
      return Positioned(
        bottom: 80,
        left: MediaQuery.of(context).size.width * 0.3,
        right: MediaQuery.of(context).size.width * 0.3,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    return Positioned(
      bottom: 80,
      left: MediaQuery.of(context).size.width * 0.3,
      right: MediaQuery.of(context).size.width * 0.3,
      child: GestureDetector(
        onTap: () {}, // Prevent tap through to background
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: _stageSelections.keys.map((stage) {
                return CheckboxListTile(
                  title: Text(
                    stage,
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: _stageSelections[stage],
                  onChanged: (value) {
                    setState(() {
                      if (stage == 'Select All') {
                        _stageSelections.forEach((k, v) {
                          _stageSelections[k] = value ?? false;
                        });
                      } else {
                        _stageSelections[stage] = value ?? false;
                        bool allSelected = _stageSelections.entries
                            .where((e) => e.key != 'Select All')
                            .every((e) => e.value);
                        _stageSelections['Select All'] = allSelected;
                      }
                      // Notify parent to fetch filtered tickets
                      _notifyFilterChange();
                    });
                  },
                  dense: true,
                  visualDensity:
                      const VisualDensity(horizontal: -4, vertical: -4),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: theme.primaryColor,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  // Build tagged card - same format as ticket card
  Widget _buildTaggedCard(Map<String, dynamic> tagged, ThemeData theme) {
    final statusColor = _getStatusColor(tagged['status'] ?? '');

    return Card(
      margin: const EdgeInsets.only(bottom: 10, left: 0, right: 0),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Round status indicator with menu + Details + ID
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Round status indicator with menu
                PopupMenuButton(
                  onOpened: () {
                    _closeAllDropdowns();
                    setState(() => _openMenuId = tagged['id']?.toString());
                  },
                  onCanceled: () => setState(() => _openMenuId = null),
                  onSelected: (value) async {
                    setState(() => _openMenuId = null);
                    // Handle menu actions
                    switch (value) {
                      case 'view':
                        // TODO: Navigate to view details
                        break;
                      case 'update_wip':
                        // Navigate to Update WIP page
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UpdateWipPage(
                              ticketTitle: tagged['title'],
                              ticketId: tagged['code'],
                            ),
                          ),
                        );

                        // If WIP was saved successfully, refresh the list
                        if (result == true) {
                          widget.onRefresh();
                        }
                        break;
                      case 'travels':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TravelsPage(
                              ticketId: tagged['id']?.toString() ?? '',
                              ticketCode: tagged['id']?.toString() ?? '',
                            ),
                          ),
                        );
                        break;
                      case 'send_mail':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SendMailPage(
                              ticketId: tagged['id']?.toString() ?? '',
                              ticketCode: tagged['id']?.toString() ?? '',
                              companyName:
                                  'Sample Company', // Default for sample data
                              addressCode:
                                  'SAMPLE_CODE', // Default for sample data
                            ),
                          ),
                        );
                        break;
                      case 'tag_users':
                        // Navigate to Tag Users dialog
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TagUsersDialog(
                              ticketCode: tagged['code'] ?? '',
                              ticketTitle: tagged['title'] ?? '',
                              onTagged: () {
                                widget.onRefresh();
                              },
                            ),
                          ),
                        );
                        break;
                      case 'view_tags':
                        // Navigate to View Tags page
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ViewTagsPage(
                              ticketCode: tagged['code'] ?? '',
                              ticketTitle: tagged['title'] ?? 'Tagged Ticket',
                            ),
                          ),
                        );
                        break;
                    }
                  },
                  icon: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 28),
                    ),
                  ),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          Icon(Icons.visibility, size: 18),
                          SizedBox(width: 8),
                          Text('View Details'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'update_wip',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18),
                          SizedBox(width: 8),
                          Text('Update WIP'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'travels',
                      child: Row(
                        children: [
                          Icon(Icons.directions_car, size: 18),
                          SizedBox(width: 8),
                          Text('Travels'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'send_mail',
                      child: Row(
                        children: [
                          Icon(Icons.mail, size: 18),
                          SizedBox(width: 8),
                          Text('Send Mail'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'tag_users',
                      child: Row(
                        children: [
                          Icon(Icons.local_offer, size: 18),
                          SizedBox(width: 8),
                          Text('Tag Users'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'view_tags',
                      child: Row(
                        children: [
                          Icon(Icons.info, size: 18),
                          SizedBox(width: 8),
                          Text('View Tags'),
                        ],
                      ),
                    ),
                  ],
                  padding: EdgeInsets.zero,
                  offset: const Offset(0, 50),
                ),
                const SizedBox(width: 8),
                // Details (bolder and larger)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tagged['title'] ?? 'No title',
                        style: TextStyle(
                            fontSize: 16,
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // ID (smaller)
                Text(
                  tagged['id'] ?? 'N/A',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Description box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tagged['description'] ?? 'N/A',
                style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color),
                maxLines: 3,
              ),
            ),
            const SizedBox(height: 10),
            // Bottom row: Tagged by & Duration
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Tagged by: ${tagged['taggedBy'] ?? 'N/A'}',
                    style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: theme.textTheme.bodySmall?.color),
                    const SizedBox(width: 4),
                    Text(
                      tagged['duration'] ?? 'N/A',
                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Build bug card - same format as ticket card
  Widget _buildBugCard(Map<String, dynamic> bug, ThemeData theme) {
    Color severityColor;
    switch (bug['severity']?.toLowerCase()) {
      case 'high':
        severityColor = Colors.red;
        break;
      case 'medium':
        severityColor = Colors.orange;
        break;
      case 'low':
        severityColor = Colors.green;
        break;
      default:
        severityColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10, left: 0, right: 0),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: Round status indicator with menu + Details + ID
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Round status indicator with menu and severity color
                PopupMenuButton(
                  onOpened: () {
                    _closeAllDropdowns();
                    setState(() => _openMenuId = bug['id']?.toString());
                  },
                  onCanceled: () => setState(() => _openMenuId = null),
                  onSelected: (value) async {
                    setState(() => _openMenuId = null);
                    // Handle menu actions
                    switch (value) {
                      case 'view':
                        // TODO: Navigate to view details
                        break;
                      case 'update_wip':
                        // Navigate to Update WIP page
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UpdateWipPage(
                              ticketTitle: bug['title'],
                              ticketId: bug['id'],
                            ),
                          ),
                        );

                        // If WIP was saved successfully, refresh the list
                        if (result == true) {
                          widget.onRefresh();
                        }
                        break;
                      case 'travels':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TravelsPage(
                              ticketId: bug['id']?.toString() ?? '',
                              ticketCode: bug['id']?.toString() ?? '',
                            ),
                          ),
                        );
                        break;
                      case 'send_mail':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SendMailPage(
                              ticketId: bug['id']?.toString() ?? '',
                              ticketCode: bug['id']?.toString() ?? '',
                              companyName:
                                  'Sample Company', // Default for sample data
                              addressCode:
                                  'SAMPLE_CODE', // Default for sample data
                            ),
                          ),
                        );
                        break;
                      case 'tag_users':
                        // Navigate to Tag Users dialog
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TagUsersDialog(
                              ticketCode: bug['id'] ?? '',
                              ticketTitle: bug['title'] ?? '',
                              onTagged: () {
                                widget.onRefresh();
                              },
                            ),
                          ),
                        );
                        break;
                      case 'view_tags':
                        // Navigate to View Tags page
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ViewTagsPage(
                              ticketCode: bug['id'] ?? '',
                              ticketTitle: bug['title'] ?? 'Bug',
                            ),
                          ),
                        );
                        break;
                    }
                  },
                  icon: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: severityColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 28),
                    ),
                  ),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Row(
                        children: [
                          Icon(Icons.visibility, size: 18),
                          SizedBox(width: 8),
                          Text('View Details'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'update_wip',
                      child: Row(
                        children: [
                          Icon(Icons.edit, size: 18),
                          SizedBox(width: 8),
                          Text('Update WIP'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'travels',
                      child: Row(
                        children: [
                          Icon(Icons.directions_car, size: 18),
                          SizedBox(width: 8),
                          Text('Travels'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'send_mail',
                      child: Row(
                        children: [
                          Icon(Icons.mail, size: 18),
                          SizedBox(width: 8),
                          Text('Send Mail'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'tag_users',
                      child: Row(
                        children: [
                          Icon(Icons.local_offer, size: 18),
                          SizedBox(width: 8),
                          Text('Tag Users'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'view_tags',
                      child: Row(
                        children: [
                          Icon(Icons.info, size: 18),
                          SizedBox(width: 8),
                          Text('View Tags'),
                        ],
                      ),
                    ),
                  ],
                  padding: EdgeInsets.zero,
                  offset: const Offset(0, 50),
                ),
                const SizedBox(width: 8),
                // Details (bolder and larger)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bug['title'] ?? 'No title',
                        style: TextStyle(
                            fontSize: 16,
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // ID (smaller)
                Text(
                  bug['id'] ?? 'N/A',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Description box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                bug['description'] ?? 'N/A',
                style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color),
                maxLines: 3,
              ),
            ),
            const SizedBox(height: 10),
            // Bottom row: Reported by & Duration
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Reported by: ${bug['reportedBy'] ?? 'N/A'}',
                    style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: theme.textTheme.bodySmall?.color),
                    const SizedBox(width: 4),
                    Text(
                      bug['duration'] ?? 'N/A',
                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
