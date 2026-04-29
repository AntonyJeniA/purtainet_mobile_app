import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:purta_i_net/app/models/ticket_model.dart';
import 'package:purta_i_net/app/pages/tickets_page/new_ticket_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/mobile_tickets_view.dart';
import 'package:purta_i_net/app/pages/tickets_page/elapse_details_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/summary_page.dart';
import 'package:purta_i_net/app/pages/tickets_page/update_wip_dialog.dart';
import 'package:purta_i_net/app/pages/tickets_page/tag_users_dialog.dart';
import 'package:purta_i_net/tokenstorage.dart';
// import 'package:purta_i_net/app/mock_data/mock_tickets.dart'; // No longer needed - using real API

class FullScreenDialog extends StatefulWidget {
  const FullScreenDialog({super.key});

  @override
  State<FullScreenDialog> createState() => _FullScreenDialogState();
}

class _FullScreenDialogState extends State<FullScreenDialog> {
  bool _isFullScreen = false;

  void _toggleFullScreen() {
    setState(() {
      _isFullScreen = !_isFullScreen;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isFullScreen) {
      return Scaffold(
        body: NewTicketPage(
          onToggleFullScreen: _toggleFullScreen,
          isFullScreen: _isFullScreen,
        ),
      );
    } else {
      return Center(
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(32),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 900,
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            child: NewTicketPage(
              onToggleFullScreen: _toggleFullScreen,
              isFullScreen: _isFullScreen,
            ),
          ),
        ),
      );
    }
  }
}

class TicketsListView extends StatefulWidget {
  const TicketsListView({super.key});

  @override
  State<TicketsListView> createState() => _TicketsListViewState();
}

class _TicketsListViewState extends State<TicketsListView> {
  final TicketService _ticketService = TicketService();
  List<TicketModel> _tickets = [];
  bool _isLoading = false;
  String? _errorMessage;
  int _currentPage = 1;
  final int _itemsPerPage = 15;
  final int _totalPages = 371;

  // Store current filters
  List<String>? _currentStatusIds;
  List<String>? _currentStageIds;
  bool _currentBugsMode = false;
  bool _currentTaggedListMode = false;

  // Store default dates from API
  String? _apiFromDate;
  String? _apiToDate;

  bool _showNotStarted = true;
  bool _showOnGoing = true;
  bool _showCompleted = true;
  bool _showRework = true;
  bool _showOnHold = true;
  bool _taggedList = false;
  bool _bugList = false;
  bool _hideHeader = false;
  String _ticketNumberFilter = '15';

  // Sample data for Bug List
  final List<Map<String, dynamic>> _bugListData = [
    {
      'id': 'BUG-001',
      'title': 'Login page not responsive',
      'priority': 'High',
      'status': 'Open',
      'date': '2025-11-15'
    },
    {
      'id': 'BUG-002',
      'title': 'Dashboard loading slow',
      'priority': 'Medium',
      'status': 'In Progress',
      'date': '2025-11-14'
    },
    {
      'id': 'BUG-003',
      'title': 'Export button not working',
      'priority': 'Critical',
      'status': 'Open',
      'date': '2025-11-13'
    },
  ];

  // Sample data for Tagged List
  final List<Map<String, dynamic>> _taggedListData = [
    {
      'id': 'TAG-001',
      'title': 'Review design mockups',
      'taggedUser': 'John Doe',
      'status': 'Pending',
      'date': '2025-11-16'
    },
    {
      'id': 'TAG-002',
      'title': 'Update documentation',
      'taggedUser': 'Jane Smith',
      'status': 'Completed',
      'date': '2025-11-15'
    },
    {
      'id': 'TAG-003',
      'title': 'Code review required',
      'taggedUser': 'Robert Alex',
      'status': 'In Progress',
      'date': '2025-11-14'
    },
  ];

  DateTime? _startDate;
  DateTime? _endDate;

  // Filter checkboxes
  bool _filterSelectAll = true;
  bool _filterDurationStart = true;
  bool _filterDurationEnd = true;
  bool _filterTaskListCode = true;
  bool _filterReportingTo = true;
  bool _filterFeedbackDescription = false;
  bool _filterFeedbackValue = false;
  bool _filterStageNames = true;
  bool _filterStatusName = true;
  bool _filterPriorityCode = false;
  bool _filterPriorityName = false;
  bool _filterTicketDetail = true;
  bool _filterTaggedUsers = true;

  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initializeData(); // Load saved view settings first, then tickets
  }

  // Initialize data in the correct order
  Future<void> _initializeData() async {
    await _loadSavedViewSettings(); // Load saved view settings first
    await _loadTickets(); // Then load tickets with the applied settings
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    debugPrint("🔄 Loading tickets - Page: $_currentPage");
    debugPrint(
        "   Using filters - Status: $_currentStatusIds, Stage: $_currentStageIds");
    debugPrint(
        "   Bugs mode: $_currentBugsMode, Tagged List mode: $_currentTaggedListMode");

    try {
      final response = await _ticketService.getTicketsList(
        startingRecord: (_currentPage - 1) * _itemsPerPage,
        noOfRecords: _itemsPerPage,
        statusId: _currentStatusIds,
        stages: _currentStageIds,
        bugs: _currentBugsMode ? 1 : 0,
        reqTaggedList: _currentTaggedListMode,
      );

      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _tickets = response['tickets'] as List<TicketModel>;
            _isLoading = false;
            // Store default dates from API response
            _apiFromDate = response['fromdate'];
            _apiToDate = response['todate'];
          });
          debugPrint("✅ Loaded ${_tickets.length} tickets");
          if (_apiFromDate != null || _apiToDate != null) {
            debugPrint(
                "📅 Default dates from API - From: $_apiFromDate, To: $_apiToDate");
          }

          // Save view settings after successful load
          if (_currentStatusIds != null && _currentStageIds != null) {
            _ticketService.saveViewSettings(
              statusIds: _currentStatusIds!,
              stageIds: _currentStageIds!,
              companyIds: [], // No company filter in regular load
              fromDate: _apiFromDate ?? "",
              toDate: _apiToDate ?? "",
              recordCount: 15,
            );
          }
        } else {
          setState(() {
            _errorMessage = response['message'] ?? 'Failed to load tickets';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  // Load tickets with filters (status and stage)
  Future<void> _loadTicketsWithFilters(
    List<String> statusIds,
    List<String> stageIds, {
    bool bugs = false,
    bool taggedList = false,
    String isDeleted = '0',
    List<String> companyCodes = const [],
    String searchKeyword = '',
    String? fromDate,
    String? toDate,
  }) async {
    // Check if no stages selected - show error message
    if (stageIds.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please select minimum one Stage level.....';
        _tickets = [];
        _currentStatusIds = null;
        _currentStageIds = null;
      });
      debugPrint("⚠️ No stages selected - showing message");
      return;
    }

    // Store the current filters including bugs and tagged list state
    _currentStatusIds = statusIds.isNotEmpty ? statusIds : null;
    _currentStageIds = stageIds.isNotEmpty ? stageIds : null;
    _currentBugsMode = bugs;
    _currentTaggedListMode = taggedList;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _currentPage = 1; // Reset to page 1 when filters change
    });

    debugPrint("🔍 Loading tickets with filters:");
    debugPrint("   Status IDs: $statusIds");
    debugPrint("   Stage IDs: $stageIds");
    debugPrint("   Bugs: $bugs");
    debugPrint("   Tagged List: $taggedList");
    debugPrint("   Is Deleted: $isDeleted");
    debugPrint("   Company Codes: $companyCodes");
    debugPrint("   Search Keyword: $searchKeyword");
    debugPrint("   From Date: $fromDate");
    debugPrint("   To Date: $toDate");

    try {
      // Build search parameter with column and keyword
      List<Map<String, String>>? searchParam;
      if (searchKeyword.isNotEmpty) {
        searchParam = [
          {
            'incolumn':
                'ticket_detail', // Always search in ticket_detail column
            'keyword': searchKeyword,
            'matchingtype': '',
            'moreless': '',
          }
        ];
      }

      final response = await _ticketService.getTicketsList(
        startingRecord: 0, // Always start from page 1 when filtering
        noOfRecords: _itemsPerPage,
        statusId: _currentStatusIds,
        stages: _currentStageIds,
        bugs: bugs ? 1 : 0,
        reqTaggedList: taggedList,
        isDeleted: isDeleted,
        companyCodes: companyCodes.isNotEmpty ? companyCodes : null,
        search: searchParam,
        fromDate: fromDate ?? "",
        toDate: toDate,
      );

      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _tickets = response['tickets'] as List<TicketModel>;
            _isLoading = false;
            // Store default dates from API response
            _apiFromDate = response['fromdate'];
            _apiToDate = response['todate'];
          });
          debugPrint("✅ Loaded ${_tickets.length} filtered tickets");
          if (_apiFromDate != null || _apiToDate != null) {
            debugPrint(
                "📅Default dates from API - From: $_apiFromDate, To: $_apiToDate");
          }

          // 3. Call the Save API (NEW LOGIC - The "Web" Behavior)
          // We don't await this, let it run in background
          _ticketService.saveViewSettings(
            statusIds: statusIds,
            stageIds: stageIds,
            companyIds: companyCodes,
            fromDate: fromDate ?? "",
            toDate: toDate ?? "",
            recordCount: 15, // or your variable
          );
        } else {
          setState(() {
            _errorMessage = response['message'] ?? 'Failed to load tickets';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  // Load tagged list tickets
  Future<void> _loadTaggedList() async {
    // Clear current filters when loading tagged list
    _currentStatusIds = null;
    _currentStageIds = null;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _currentPage = 1;
    });

    debugPrint("🏷️ Loading tagged list tickets (independent of filters)");

    try {
      final response = await _ticketService.getTaggedList(
        startingRecord: 0,
        noOfRecords: _itemsPerPage,
      );

      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _tickets = response['tickets'] as List<TicketModel>;
            _isLoading = false;
          });
          debugPrint("✅ Loaded ${_tickets.length} tagged tickets");
        } else {
          setState(() {
            _errorMessage =
                response['message'] ?? 'Failed to load tagged tickets';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  // Load bug list tickets
  Future<void> _loadBugList() async {
    // Clear current filters when loading bug list
    _currentStatusIds = null;
    _currentStageIds = null;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _currentPage = 1;
    });

    debugPrint("🐛 Loading bug list tickets (independent of filters)");

    try {
      final response = await _ticketService.getBugList(
        startingRecord: 0,
        noOfRecords: _itemsPerPage,
      );

      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _tickets = response['tickets'] as List<TicketModel>;
            _isLoading = false;
          });
          debugPrint("✅ Loaded ${_tickets.length} bug tickets");
        } else {
          setState(() {
            _errorMessage = response['message'] ?? 'Failed to load bug tickets';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An error occurred: $e';
          _isLoading = false;
        });
      }
    }
  }

  // Save view settings
  Future<void> _saveViewSettings() async {
    try {
      debugPrint("🔄 Saving view settings...");

      // Get user ID from token storage
      final userId = await TokenStorage().getUserId();
      if (userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User not authenticated'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Get auth key for QgSDBZ parameter
      final authKey = await TokenStorage().getAuthKey();
      if (authKey == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentication key not found'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Build status array from checkboxes
      List<String> statusIds = [];
      if (_showNotStarted) statusIds.add('1');
      if (_showOnGoing) statusIds.add('2');
      if (_showCompleted) statusIds.add('3');
      if (_showRework) statusIds.add('4');
      if (_showOnHold) statusIds.add('5');

      // Build stages array (for now using default, you can add stage selection UI later)
      List<String> stageIds = _currentStageIds ?? ['3', '4'];

      // Build companies array (for now empty, you can add company selection UI later)
      List<String> companyCodes = [];

      // Format dates
      String fromDate = _startDate != null
          ? '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}'
          : _apiFromDate ?? '';
      String toDate = _endDate != null
          ? '${_endDate!.year}-${_endDate!.month.toString().padLeft(2, '0')}-${_endDate!.day.toString().padLeft(2, '0')}'
          : _apiToDate ?? '';

      // Build view data matching the API payload structure
      final viewData = {
        'view_code': 'wiYIY2', // Tickets view code
        'view_description': 'Tickets View',
        'records_showing': int.parse(_ticketNumberFilter),
        'filters': {
          'task_id': true,
          'date': true,
          'ticket_detail': _filterTicketDetail,
          'current_status_details': true,
          'stage_name': _filterStageNames,
          'status_name': _filterStatusName,
          'duration': true,
          'duration_start': _filterDurationStart,
          'duration_end': _filterDurationEnd,
          'ticket_mode': true,
          'reporting_to': _filterReportingTo,
          'edit': true,
        },
        'column_value': 'ticket_detail',
        'list_view': true,
        'grid_view': false,
        'options_collapse': false,
        'status': statusIds,
        'companies': companyCodes,
        'from_date': fromDate,
        'to_date': toDate,
        'stages': stageIds,
      };

      debugPrint("📤 Saving view data: $viewData");

      // Call save API
      _ticketService.saveViewSettings(
        statusIds: statusIds,
        stageIds: stageIds,
        companyIds: companyCodes,
        fromDate: fromDate,
        toDate: toDate,
        recordCount: int.parse(_ticketNumberFilter),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('View settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("❌ Error saving view settings: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Load saved view settings
  Future<void> _loadSavedViewSettings() async {
    try {
      debugPrint("🔄 Loading saved view settings...");

      // Call GET view settings API (user ID is fetched internally)
      final viewData = await _ticketService.getViewSettings();

      if (viewData != null) {
        debugPrint("✅ Loaded saved view settings: $viewData");

        if (!mounted) return;
        // Apply settings to UI
        setState(() {
          // Apply status selections
          if (viewData['status'] != null && viewData['status'] is List) {
            final statusList = viewData['status'] as List;
            _showNotStarted = statusList.contains('1');
            _showOnGoing = statusList.contains('2');
            _showCompleted = statusList.contains('3');
            _showRework = statusList.contains('4');
            _showOnHold = statusList.contains('5');
            debugPrint(
                "✅ Applied status filters: NotStarted=$_showNotStarted, OnGoing=$_showOnGoing, Completed=$_showCompleted, Rework=$_showRework, OnHold=$_showOnHold");
          }

          // Apply stage selections
          if (viewData['stages'] != null && viewData['stages'] is List) {
            final stagesList = viewData['stages'] as List;
            _currentStageIds = stagesList.map((s) => s.toString()).toList();
            debugPrint("✅ Applied stage filters: $_currentStageIds");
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

          // Apply records showing
          if (viewData['records_showing'] != null) {
            _ticketNumberFilter = viewData['records_showing'].toString();
            debugPrint("✅ Applied records showing: $_ticketNumberFilter");
          }

          // Apply column filters
          if (viewData['filters'] != null && viewData['filters'] is Map) {
            final filters = viewData['filters'] as Map;
            _filterTicketDetail = filters['ticket_detail'] ?? true;
            _filterStageNames = filters['stage_name'] ?? true;
            _filterStatusName = filters['status_name'] ?? true;
            _filterDurationStart = filters['duration_start'] ?? true;
            _filterDurationEnd = filters['duration_end'] ?? true;
            _filterReportingTo = filters['reporting_to'] ?? true;
            debugPrint("✅ Applied column filters");
          }
        });

        // Update current filter IDs for API calls
        List<String> statusIds = [];
        if (_showNotStarted) statusIds.add('1');
        if (_showOnGoing) statusIds.add('2');
        if (_showCompleted) statusIds.add('3');
        if (_showRework) statusIds.add('4');
        if (_showOnHold) statusIds.add('5');
        _currentStatusIds = statusIds;

        debugPrint("✅ Saved view settings applied successfully!");
      } else {
        debugPrint("ℹ️ No saved view settings found or failed to load");
      }
    } catch (e) {
      debugPrint("❌ Error loading saved view settings: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: isMobile
          ? MobileTicketsView(
              tickets: _tickets, // Use real API data
              isLoading: _isLoading,
              errorMessage: _errorMessage,
              currentPage: _currentPage,
              totalPages: _totalPages,
              apiFromDate: _apiFromDate,
              apiToDate: _apiToDate,
              onRefresh: _loadTickets,
              onPageChanged: (page) {
                setState(() => _currentPage = page);
                _loadTickets();
              },
              onFilterChanged: (statusIds, stageIds,
                  {bugs = false,
                  taggedList = false,
                  isDeleted = '0',
                  companyCodes = const [],
                  searchKeyword = '',
                  fromDate,
                  toDate}) {
                _loadTicketsWithFilters(
                  statusIds,
                  stageIds,
                  bugs: bugs,
                  taggedList: taggedList,
                  isDeleted: isDeleted,
                  companyCodes: companyCodes,
                  searchKeyword: searchKeyword,
                  fromDate: fromDate,
                  toDate: toDate,
                );
              },
            )
          : Column(
              children: [
                _buildHeader(theme, isMobile),
                if (!_hideHeader) _buildFilters(theme),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    color: theme.colorScheme.surface,
                    child: _bugList
                        ? _buildBugList(theme)
                        : _taggedList
                            ? _buildTaggedList(theme)
                            : _buildDataTable(theme),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeader(ThemeData theme, bool isMobile) {
    return Container(
      padding:
          EdgeInsets.symmetric(horizontal: isMobile ? 8 : 16, vertical: 12),
      color: theme.primaryColor,
      child: Row(
        children: [
          Text(
            isMobile
                ? 'Tickets(${_tickets.length})'
                : 'Tickets(${_tickets.length})',
            style: TextStyle(
                color: Colors.white,
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.bold),
          ),
          SizedBox(width: isMobile ? 8 : 16),
          InkWell(
            onTap: () {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const FullScreenDialog(),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                border: Border.all(color: Colors.white, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.add, size: 16, color: Colors.white),
                  SizedBox(width: 4),
                  Text('New',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildHeaderButton('Bugs', Icons.bug_report, theme, onTap: () {
            setState(() {
              _bugList = !_bugList;
              if (_bugList) _taggedList = false;
            });
            if (_bugList) {
              _loadBugList();
            } else {
              _loadTickets();
            }
          }),
          const SizedBox(width: 8),
          _buildHeaderIconButton(Icons.list, theme),
          const SizedBox(width: 8),
          _buildHeaderIconButton(Icons.grid_view, theme),
          const SizedBox(width: 8),
          _buildHeaderIconButton(Icons.filter_list, theme, tooltip: 'Filters'),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search tickets...',
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 60,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
            child: TextField(
              controller: TextEditingController(text: _ticketNumberFilter),
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              onChanged: (value) => setState(() => _ticketNumberFilter = value),
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.save, color: Colors.white, size: 22),
            onPressed: () => _saveViewSettings(),
            tooltip: 'Save View Settings',
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white, size: 22),
            onPressed: () => _loadTickets(),
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: Icon(
                _hideHeader
                    ? Icons.keyboard_double_arrow_down
                    : Icons.keyboard_double_arrow_up,
                color: Colors.white,
                size: 22),
            onPressed: () => setState(() => _hideHeader = !_hideHeader),
            tooltip: _hideHeader ? 'Show Filters' : 'Hide Filters',
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButton(String label, IconData icon, ThemeData theme,
      {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap ?? () {},
      onHover: (hovering) {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor,
          border: Border.all(color: Colors.white, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderButtonWithDropdown(
      String label, IconData icon, ThemeData theme) {
    return PopupMenuButton(
      offset: const Offset(0, 40),
      color: Colors.white,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor,
          border: Border.all(color: Colors.white, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 4),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Container(
            width: 200,
            constraints: const BoxConstraints(maxHeight: 300),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 32,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search here...',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildFilterCheckbox('Select All', _filterSelectAll,
                            (v) => setState(() => _filterSelectAll = v!)),
                        _buildFilterCheckbox('Code', true, (v) {}),
                        _buildFilterCheckbox('Task Id', _filterTaskListCode,
                            (v) => setState(() => _filterTaskListCode = v!)),
                        _buildFilterCheckbox('Ticket No', true, (v) {}),
                        _buildFilterCheckbox('Date', true, (v) {}),
                        _buildFilterCheckbox('Address Code', false, (v) {}),
                        _buildFilterCheckbox('Address Name', false, (v) {}),
                        _buildFilterCheckbox('Contact Code', false, (v) {}),
                        _buildFilterCheckbox('Contact Name', false, (v) {}),
                        _buildFilterCheckbox('Project Code', false, (v) {}),
                        _buildFilterCheckbox(
                            'Project Short Name', false, (v) {}),
                        _buildFilterCheckbox(
                            'Ticket Detail',
                            _filterTicketDetail,
                            (v) => setState(() => _filterTicketDetail = v!)),
                        _buildFilterCheckbox(
                            'Current Status Details', true, (v) {}),
                        _buildFilterCheckbox('Tagged Users', _filterTaggedUsers,
                            (v) => setState(() => _filterTaggedUsers = v!)),
                        _buildFilterCheckbox('Stage Name', _filterStageNames,
                            (v) => setState(() => _filterStageNames = v!)),
                        _buildFilterCheckbox('Status Name', _filterStatusName,
                            (v) => setState(() => _filterStatusName = v!)),
                        _buildFilterCheckbox(
                            'Priority Code',
                            _filterPriorityCode,
                            (v) => setState(() => _filterPriorityCode = v!)),
                        _buildFilterCheckbox(
                            'Priority Name',
                            _filterPriorityName,
                            (v) => setState(() => _filterPriorityName = v!)),
                        _buildFilterCheckbox('Duration', true, (v) {}),
                        _buildFilterCheckbox(
                            'Duration Start',
                            _filterDurationStart,
                            (v) => setState(() => _filterDurationStart = v!)),
                        _buildFilterCheckbox('Duration End', _filterDurationEnd,
                            (v) => setState(() => _filterDurationEnd = v!)),
                        _buildFilterCheckbox('Ticket Mode', true, (v) {}),
                        _buildFilterCheckbox('Task List Code', true, (v) {}),
                        _buildFilterCheckbox('Reporting To', _filterReportingTo,
                            (v) => setState(() => _filterReportingTo = v!)),
                        _buildFilterCheckbox(
                            'Feedback Description',
                            _filterFeedbackDescription,
                            (v) => setState(
                                () => _filterFeedbackDescription = v!)),
                        _buildFilterCheckbox(
                            'Feedback By Name',
                            _filterFeedbackValue,
                            (v) => setState(() => _filterFeedbackValue = v!)),
                      ],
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

  Widget _buildFilterCheckbox(
      String label, bool value, Function(bool?) onChanged) {
    return SizedBox(
      height: 28,
      child: CheckboxListTile(
        title: Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.black87)),
        value: value,
        onChanged: onChanged,
        dense: true,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
      ),
    );
  }

  Widget _buildHeaderIconButton(IconData icon, ThemeData theme,
      {String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: () {},
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.primaryColor,
            border: Border.all(color: Colors.white, width: 1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildFilters(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              _buildPagination(theme),
              const SizedBox(width: 16),
              _buildDropdownWithArrow('Existing', theme),
              const SizedBox(width: 16),
              _buildSearchWithDropdown(theme),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStatusCheckbox('Not Started', Colors.red, _showNotStarted,
                  (v) => setState(() => _showNotStarted = v!)),
              _buildStatusCheckbox('On Going', Colors.orange, _showOnGoing,
                  (v) => setState(() => _showOnGoing = v!)),
              _buildStatusCheckbox('Completed', Colors.green, _showCompleted,
                  (v) => setState(() => _showCompleted = v!)),
              _buildStatusCheckbox('Rework', Colors.grey[600]!, _showRework,
                  (v) => setState(() => _showRework = v!)),
              _buildStatusCheckbox('On Hold', Colors.black, _showOnHold,
                  (v) => setState(() => _showOnHold = v!)),
              const Spacer(),
              const Text('Tagged List',
                  style: TextStyle(fontSize: 14, color: Colors.black87)),
              const SizedBox(width: 8),
              Switch(
                value: _taggedList,
                onChanged: (v) {
                  setState(() {
                    _taggedList = v;
                    if (_taggedList) _bugList = false;
                  });
                  if (_taggedList) {
                    _loadTaggedList();
                  } else {
                    _loadTickets();
                  }
                },
                activeColor: theme.primaryColor,
              ),
              const SizedBox(width: 16),
              _buildCompaniesDropdown(theme),
              const SizedBox(width: 8),
              _buildStagesDropdown(theme),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor),
                child: const Text('Rolling List',
                    style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ElapseDetailsPage(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor),
                child:
                    const Text('Elapse', style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SummaryPage(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor),
                child: const Text('Summary',
                    style: TextStyle(color: Colors.white)),
              ),
              const SizedBox(width: 16),
              _buildDateSelector('Start Date', _startDate, theme, (date) {
                setState(() => _startDate = date);
              }),
              const SizedBox(width: 8),
              _buildDateSelector('End Date', _endDate, theme, (date) {
                setState(() => _endDate = date);
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchWithDropdown(ThemeData theme) {
    return Expanded(
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[400]!),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: Colors.grey[400]!)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Ticket Detail', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
            ),
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search here...',
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ),
            InkWell(
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: const Icon(Icons.search, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownWithArrow(String hint, ThemeData theme) {
    return PopupMenuButton<String>(
      offset: const Offset(0, 40),
      onSelected: (value) {
        // Handle selection
      },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(hint,
                  style: const TextStyle(fontSize: 14, color: Colors.white)),
            ),
            const Icon(Icons.arrow_drop_down, size: 20, color: Colors.white),
            Container(
              width: 1,
              height: 36,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            InkWell(
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.all(8),
                child: const Icon(Icons.arrow_forward,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'Existing',
          child: Text('Existing',
              style: TextStyle(fontSize: 13, color: Colors.black87)),
        ),
        const PopupMenuItem(
          value: 'Removed',
          child: Text('Removed',
              style: TextStyle(fontSize: 13, color: Colors.black87)),
        ),
      ],
    );
  }

  Widget _buildDateFieldWithArrow(String hint, ThemeData theme) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.primaryColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 8),
          const Icon(Icons.calendar_today, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            hint,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(width: 8),
          Container(
            width: 1,
            height: 36,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          InkWell(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(Icons.arrow_forward,
                  color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateSelector(String label, DateTime? selectedDate,
      ThemeData theme, Function(DateTime?) onDateSelected) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (date != null) {
          onDateSelected(date);
        }
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              selectedDate != null
                  ? '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}'
                  : label,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompaniesDropdown(ThemeData theme) {
    final companies = [
      'Select All',
      'Aadithya Metal Corporation',
      'Alpharubix Infotech Solutions Pvt Ltd',
      'Altimetrik India Private Limited',
      'Aluminium and Hardware Centre',
      'AMSys Solutions India Pvt Ltd',
      'Anika Developers',
      'Atabur Rahaman & co',
      'August Global Creation Pvt. Ltd.',
      'Balaji Electricals',
      'Balaji Safety Equipements',
      'Baruni Consultants',
      'BBK Engineering Works',
      'Beckman Coulter India Pvt Ltd',
      'Best Properties',
      'Bhuvanesh',
      'Brigade Enterprises Limited',
      'Carewel Facilities India Pvt. Ltd.',
      'Competences Factory Pvt Ltd',
      'Consolidated Construction Consortium Limited (CCCL)',
      'CREATIVE FACADE ENGINEERS',
      'D & J Corp Developers',
      'Delve concepts and construction pvt ltd',
      'Designtheme Innoventics',
      'Dhanlaxmi Hardware & Electrical',
      'Duplicate 2',
      'FABS Facilities And Building Solutions Pvt. Ltd.',
      'Facilities And Building Solutions Pvt. Ltd',
      'Flywheels Embedded Research Pvt. Ltd.',
      'Frontier Heights',
      'Frontier Shelter PVT LTD',
      'Fusion Glass',
      'Green Channel Logistics Centre',
      'Hindustan Tools',
      'HR Pros Consulting Pvt Ltd',
      'Iconica Projects',
      'Jones Lang LaSalle Property Consultant Pvt Ltd (JLL)',
      'JSR INFRABUILD',
      'Kamdhenu Steel Furniture_20200522',
      'Karnataka Constructions',
      'Kavach Networks Pvt Ltd',
      'Keshav Aluminium Pvt Ltd',
      'KlimArt Pvt Ltd',
      'Larsen & Toubro Limited',
      'Lineartech Automation',
      'Live-in Space Corp Serve Pvt Ltd',
      'M Moser Design Associates (India) Private Limited',
      'M N Service Providers',
      'Mayuri',
      'Mega Aluminium',
      'MN Service Providers (Work Shop)',
      'Mr.muniyappa',
      'N G Associates',
      'Nikitha Facade Systems',
      'OTIS Elevator Company (India) Limited',
      'Our Lady of the Sacred Heart Church - OLSH',
      'Ozone Group',
      'P Anusuya & Co',
      'Petrotech International',
      'PHOENIX GROUP',
      'Proman Engineering Associates',
      'Purohit Electronics and Stationers',
      'Rathi Associates',
      'Redifice Developers (India) Private Limited',
      'RMZ Ecoworld',
      'Sai Insulation India',
      'Sattva Data Centre',
      'Sevasadan Orphanage & Training institute',
      'Shanthi Facade System',
      'Shanthi Facade Systems',
      'Shapes & Structures',
      'Shiv Scaffolding & Shuttering',
      'Shriram @ Southern Crest',
      'Shriram Chirping Woods',
      'Shriram Greenfield',
      'Shriram Properties Ltd.',
      'Shriram Signiaa',
      'Shrivision Homes Pvt Ltd',
      'Simpragma Solutions Pvt. Ltd.',
      'Solaris - Disha Loharuka Group',
      'Spaces Design',
      'Sreeramachandra Reddy Constructions',
      'Sri Gopikrishna Infrastructure Private Limited',
      'Sri Manjunatha Enterprises',
      'Sumithra LSV Consultants',
      'swanlines',
      'Swastik Safety Glass (Bangalore) PVT LTD',
      'The Studio by Nandita Manwani',
      'Udaya Ravindra and Manoj',
      'UKB construction Management Pvt Ltd.',
      'Vardhaman Extrusion',
      'VBHC Value Homes Pvt Ltd',
      'Venkataramanan Associates',
      'Vivansaa Group',
      'Winze Technologies Pvt Ltd',
    ];

    return PopupMenuButton(
      offset: const Offset(0, -300),
      color: Colors.white,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('Companies',
                style: TextStyle(fontSize: 14, color: Colors.white)),
            SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 20, color: Colors.white),
          ],
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Container(
            width: 300,
            constraints: const BoxConstraints(maxHeight: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search companies...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4)),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 18),
                  ),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: companies.map((company) {
                        return SizedBox(
                          height: 32,
                          child: CheckboxListTile(
                            title: Text(company,
                                style: const TextStyle(fontSize: 11)),
                            value: company == 'Select All',
                            onChanged: (v) {},
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            visualDensity: const VisualDensity(
                                horizontal: -4, vertical: -4),
                          ),
                        );
                      }).toList(),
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

  Widget _buildStagesDropdown(ThemeData theme) {
    final stages = ['Select All', 'Learning', 'Planning', 'Training', 'Work'];

    return PopupMenuButton(
      offset: const Offset(0, -150),
      color: Colors.white,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text('Stages', style: TextStyle(fontSize: 14, color: Colors.white)),
            SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 20, color: Colors.white),
          ],
        ),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Container(
            width: 200,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: stages.map((stage) {
                return SizedBox(
                  height: 32,
                  child: CheckboxListTile(
                    title: Text(stage, style: const TextStyle(fontSize: 12)),
                    value: stage == 'Select All',
                    onChanged: (v) {},
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    visualDensity:
                        const VisualDensity(horizontal: -4, vertical: -4),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPagination(ThemeData theme) {
    // Calculate which pages to show
    int startPage = 1;
    int endPage = 5;

    if (_currentPage > 3) {
      startPage = _currentPage - 2;
      endPage = _currentPage + 2;
    }

    if (endPage > _totalPages) {
      endPage = _totalPages;
    }

    return Row(
      children: [
        // Previous button
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: InkWell(
            onTap: () {
              if (_currentPage > 1) {
                setState(() => _currentPage--);
                _loadTickets();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(Icons.chevron_left,
                  size: 20,
                  color: _currentPage > 1 ? theme.primaryColor : Colors.grey),
            ),
          ),
        ),
        // First page
        if (startPage > 1) ...[
          _buildPageButton(1, theme),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('...', style: TextStyle(color: Colors.black87)),
          ),
        ],
        // Page numbers
        for (int i = startPage; i <= endPage; i++) _buildPageButton(i, theme),
        // Last page
        if (endPage < _totalPages) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text('...', style: TextStyle(color: Colors.black87)),
          ),
          _buildPageButton(_totalPages, theme),
        ],
        // Next button
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: InkWell(
            onTap: () {
              if (_currentPage < _totalPages) {
                setState(() => _currentPage++);
                _loadTickets();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(Icons.chevron_right,
                  size: 20,
                  color: _currentPage < _totalPages
                      ? theme.primaryColor
                      : Colors.grey),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPageButton(int pageNumber, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        onTap: () {
          setState(() => _currentPage = pageNumber);
          _loadTickets();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color:
                _currentPage == pageNumber ? theme.primaryColor : Colors.white,
            border: Border.all(
                color: _currentPage == pageNumber
                    ? theme.primaryColor
                    : Colors.grey[400]!),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '$pageNumber',
            style: TextStyle(
              color: _currentPage == pageNumber ? Colors.white : Colors.black87,
              fontWeight: _currentPage == pageNumber
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String hint, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.primaryColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(hint, style: const TextStyle(fontSize: 14, color: Colors.white)),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_drop_down, size: 20, color: Colors.white),
        ],
      ),
    );
  }

  Widget _buildStatusCheckbox(
      String label, Color color, bool value, Function(bool?) onChanged) {
    return Tooltip(
      message: label,
      child: Checkbox(
        value: value,
        onChanged: onChanged,
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return color;
          }
          return Colors.white;
        }),
        side: BorderSide(color: color, width: 2),
      ),
    );
  }

  Widget _buildDataTable(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
          child:
              Text(_errorMessage!, style: const TextStyle(color: Colors.red)));
    }

    const double fixedColumnWidth = 100.0;
    const double viewColumnWidth = 60.0;

    return Column(
      children: [
        // Fixed Header Row
        Container(
          color: theme.primaryColor,
          child: Row(
            children: [
              // Fixed columns header
              Container(
                width: viewColumnWidth + fixedColumnWidth,
                height: 48,
                color: theme.primaryColor,
                child: Row(
                  children: [
                    SizedBox(
                      width: viewColumnWidth,
                      child: Center(
                        child: Text(
                          'View',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: fixedColumnWidth,
                      child: Center(
                        child: Text(
                          'Task Id',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Scrollable columns header
              Expanded(
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildHeaderCell('Date', 120),
                      _buildHeaderCell('Ticket Detail', 300),
                      _buildHeaderCell('Current Status Details', 200),
                      _buildHeaderCell('Stage', 120),
                      _buildHeaderCell('Status', 120),
                      _buildHeaderCell('Duration', 100),
                      _buildHeaderCell('Duration Start', 150),
                      _buildHeaderCell('Duration End', 150),
                      _buildHeaderCell('Ticket Mode', 120),
                      _buildHeaderCell('Reporting To', 150),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Data Rows
        Expanded(
          child: RawScrollbar(
            controller: _verticalController,
            thumbVisibility: true,
            thickness: 12,
            thumbColor: theme.primaryColor,
            trackColor: Colors.grey[300],
            trackVisibility: true,
            radius: const Radius.circular(6),
            child: SingleChildScrollView(
              controller: _verticalController,
              scrollDirection: Axis.vertical,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fixed columns
                  Column(
                    children: _tickets.asMap().entries.map((entry) {
                      final index = entry.key;
                      final ticket = entry.value;
                      final rowColor =
                          index % 2 == 0 ? Colors.white : Colors.grey[50];

                      return Container(
                        width: viewColumnWidth + fixedColumnWidth,
                        height: 56,
                        color: rowColor,
                        child: Row(
                          children: [
                            SizedBox(
                              width: viewColumnWidth,
                              child:
                                  Center(child: _buildViewMenu(ticket, theme)),
                            ),
                            SizedBox(
                              width: fixedColumnWidth,
                              child: Center(
                                child: Text(
                                  ticket.code ?? '',
                                  style: const TextStyle(
                                      fontSize: 13, color: Colors.black87),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                  // Scrollable columns
                  Expanded(
                    child: RawScrollbar(
                      controller: _horizontalController,
                      thumbVisibility: true,
                      thickness: 12,
                      thumbColor: theme.primaryColor,
                      trackColor: Colors.grey[300],
                      trackVisibility: true,
                      radius: const Radius.circular(6),
                      child: SingleChildScrollView(
                        controller: _horizontalController,
                        scrollDirection: Axis.horizontal,
                        child: Column(
                          children: _tickets.asMap().entries.map((entry) {
                            final index = entry.key;
                            final ticket = entry.value;
                            final rowColor =
                                index % 2 == 0 ? Colors.white : Colors.grey[50];
                            final borderColor = _getStatusColor(index);

                            return Container(
                              height: 56,
                              color: rowColor,
                              child: Row(
                                children: [
                                  _buildDataCell(
                                      ticket.date?.substring(0, 10) ?? '', 120),
                                  _buildDataCellWithBorder(
                                      ticket.ticketDetail ?? '',
                                      300,
                                      borderColor),
                                  _buildDataCell(ticket.statusName ?? '', 200),
                                  _buildDataCell(ticket.stageName ?? '', 120),
                                  _buildDataCell(ticket.statusName ?? '', 120),
                                  _buildDataCell('1 Hr', 100),
                                  _buildDataCell(
                                      ticket.date?.substring(0, 10) ?? '', 150),
                                  _buildDataCell(
                                      ticket.date?.substring(0, 10) ?? '', 150),
                                  _buildDataCell('Remote', 120),
                                  _buildDataCell('Robert Alex', 150),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCell(String text, double width) {
    return Container(
      width: width,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }

  Widget _buildDataCell(String text, double width) {
    return Container(
      width: width,
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
      ),
    );
  }

  Widget _buildDataCellWithBorder(
      String text, double width, Color borderColor) {
    return Container(
      width: width,
      height: 56,
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: borderColor, width: 4)),
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
      ),
    );
  }

  Color _getStatusColor(int index) {
    final colors = [Colors.red, Colors.orange, Colors.grey[600]!, Colors.green];
    return colors[index % colors.length];
  }

  Widget _buildViewMenu(TicketModel ticket, ThemeData theme) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 18),
      onSelected: (value) async {
        if (value == 'Update WIP') {
          // Show Update WIP dialog
          final result = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) => UpdateWipDialog(
              ticketCode: ticket.code ?? '',
              onWipSaved: () {
                // This callback will be called before the dialog closes
                // We'll refresh the list after the dialog closes
              },
            ),
          );

          // If WIP was saved successfully, refresh the ticket list
          if (result == true) {
            _loadTickets();
          }
        } else if (value == 'Tag Users') {
          // Show Tag Users dialog
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TagUsersDialog(
                ticketCode: ticket.code ?? '',
                ticketTitle: ticket.ticketDetail ?? '',
                onTagged: () {
                  _loadTickets();
                },
              ),
            ),
          );
        } else if (value == 'View Tags') {
          // Navigate to View Tags page
          Navigator.pushNamed(
            context,
            '/view-tags',
            arguments: {'ticketCode': ticket.code},
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('$value selected for ticket ${ticket.code}')),
          );
        }
      },
      itemBuilder: (context) => [
        _buildMenuItem(Icons.visibility, 'View Details'),
        _buildMenuItem(Icons.edit, 'Edit'),
        _buildMenuItem(Icons.delete, 'Remove'),
        _buildMenuItem(Icons.update, 'Update WIP'),
        _buildMenuItem(Icons.flight, 'Travels'),
        _buildMenuItem(Icons.merge, 'Merge Ticket'),
        _buildMenuItem(Icons.mail, 'Send Mail'),
        _buildMenuItem(Icons.people, 'Tag Users'),
        _buildMenuItem(Icons.label, 'View Tags'),
      ],
    );
  }

  PopupMenuItem<String> _buildMenuItem(IconData icon, String text) {
    return PopupMenuItem<String>(
      value: text,
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildBugList(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bug List',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _bugListData.length,
              itemBuilder: (context, index) {
                final bug = _bugListData[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    theme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                bug['id'],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor,
                                ),
                              ),
                            ),
                            const Spacer(),
                            _buildPriorityBadge(bug['priority']),
                            const SizedBox(width: 8),
                            _buildStatusBadge(bug['status']),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          bug['title'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              bug['date'],
                              style: const TextStyle(
                                  fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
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

  Widget _buildTaggedList(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tagged List',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _taggedListData.length,
              itemBuilder: (context, index) {
                final tagged = _taggedListData[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color:
                                    theme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                tagged['id'],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryColor,
                                ),
                              ),
                            ),
                            const Spacer(),
                            _buildStatusBadge(tagged['status']),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tagged['title'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              tagged['taggedUser'],
                              style: const TextStyle(
                                  fontSize: 13, color: Colors.grey),
                            ),
                            const SizedBox(width: 16),
                            const Icon(Icons.calendar_today,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              tagged['date'],
                              style: const TextStyle(
                                  fontSize: 13, color: Colors.grey),
                            ),
                          ],
                        ),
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

  Widget _buildPriorityBadge(String priority) {
    Color color;
    switch (priority) {
      case 'Critical':
        color = Colors.red;
        break;
      case 'High':
        color = Colors.orange;
        break;
      case 'Medium':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        priority,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status) {
      case 'Open':
        color = Colors.red;
        break;
      case 'In Progress':
        color = Colors.orange;
        break;
      case 'Completed':
        color = Colors.green;
        break;
      case 'Pending':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
