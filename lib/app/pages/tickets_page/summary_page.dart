import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:purta_i_net/app/pages/tickets_page/ticket_details_page.dart';
import 'package:purta_i_net/app/models/ticket_model.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  final TicketService _ticketService = TicketService();

  // Loading states
  bool _isLoadingSummary = false;

  // Date range
  DateTime _startDate = DateTime(2025, 4, 1);
  DateTime _endDate = DateTime.now();

  // Users data
  List<Map<String, dynamic>> _allUsers = [];
  List<String> _selectedUserIds = [];
  
  // Dropdown state
  bool _showUsersDropdown = false;
  final TextEditingController _userSearchController = TextEditingController();
  String _userSearchQuery = '';
  final LayerLink _layerLink = LayerLink();

  // Summary data
  List<Map<String, dynamic>> _summaryData = [];

  // Legend visibility
  final Map<String, bool> _legendVisibility = {
    'completed_count': true,
    'not_started_count': true,
    'ongoing_count': true,
    'onhold_count': true,
    'rework_count': true,
  };

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    super.dispose();
  }

  // Load users list
  Future<void> _loadUsers() async {
    try {
      final response = await _ticketService.getCurrentProjectUsersList();

      if (response['success'] == true) {
        final content = response['content'];
        if (content != null && content['Result'] == true) {
          final users =
              List<Map<String, dynamic>>.from(content['ResultData'] ?? []);

          setState(() {
            _allUsers = users;
            // Select first 6 users by default
            _selectedUserIds = users
                .take(6)
                .map((u) => u['uid']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList();
          });

          // Auto-load summary with default selection
          _loadSummary();
        }
      }
    } catch (e) {
      debugPrint('Error loading users: $e');
    }
  }

  // Load summary data
  Future<void> _loadSummary() async {
    if (_selectedUserIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one user')),
      );
      return;
    }

    setState(() {
      _isLoadingSummary = true;
      _showUsersDropdown = false; // Close dropdown if open
    });

    try {
      final fromDate =
          '${_startDate.year}-${_startDate.month}-${_startDate.day}';
      final toDate = '${_endDate.year}-${_endDate.month}-${_endDate.day}';

      final response = await _ticketService.getListSummaryOfTasks(
        fromDate: fromDate,
        toDate: toDate,
        users: _selectedUserIds,
      );

      if (response['success'] == true) {
        final content = response['content'];
        if (content != null && content['Result'] == true) {
          final data = content['Data'];
          if (data != null && data['list'] != null) {
            setState(() {
              _summaryData = List<Map<String, dynamic>>.from(data['list']);
              _isLoadingSummary = false;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading summary: $e');
      setState(() => _isLoadingSummary = false);
    }
  }

  // Navigate to ticket details by status
  void _navigateToTicketDetails(
      String userId, int statusId, String statusName, String userName) {
    final fromDate = '${_startDate.year}-${_startDate.month}-${_startDate.day}';
    final toDate = '${_endDate.year}-${_endDate.month}-${_endDate.day}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _SummaryTicketDetailsPage(
          userId: userId,
          statusId: statusId,
          statusName: statusName,
          userName: userName,
          fromDate: fromDate,
          toDate: toDate,
        ),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_userSearchQuery.isEmpty) return _allUsers;
    return _allUsers.where((user) {
      final name = user['name']?.toString().toLowerCase() ?? '';
      return name.contains(_userSearchQuery.toLowerCase());
    }).toList();
  }

  int _getTotalCount(String key) {
    int total = 0;
    for (var data in _summaryData) {
      total += int.tryParse(data[key]?.toString() ?? '0') ?? 0;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Stack(
        children: [
          Column(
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
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Ticket Summary',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(8),
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 20),
                      onPressed: () => Navigator.pop(context),
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ),
              // Date Selectors and Users Button
              Container(
                padding: isMobile
                    ? const EdgeInsets.all(8)
                    : const EdgeInsets.all(16),
                color: theme.colorScheme.surface,
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Start Date
                        Expanded(
                          child: _buildDateField('Start Date', _startDate,
                              theme, true, isMobile),
                        ),
                        const SizedBox(width: 8),
                        // End Date
                        Expanded(
                          child: _buildDateField(
                              'End Date', _endDate, theme, false, isMobile),
                        ),
                        const SizedBox(width: 8),
                        // Users Button
                        CompositedTransformTarget(
                          link: _layerLink,
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _showUsersDropdown = !_showUsersDropdown;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 20,
                                vertical: isMobile ? 12 : 16,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.people, size: 18),
                                if (!isMobile) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                      'Users (${_selectedUserIds.length})'),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Get Button
                        ElevatedButton(
                          onPressed:
                              _isLoadingSummary ? null : _loadSummary,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 16 : 24,
                              vertical: isMobile ? 12 : 16,
                            ),
                          ),
                          child: _isLoadingSummary
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Get'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Legend
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                color: theme.colorScheme.surface,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildEnhancedLegendItem('Completed', 'completed_count',
                        Colors.green),
                    _buildEnhancedLegendItem('Not Started',
                        'not_started_count', Colors.red),
                    _buildEnhancedLegendItem('On Going', 'ongoing_count',
                        Colors.orange),
                    _buildEnhancedLegendItem('On Hold', 'onhold_count',
                        Colors.black),
                    _buildEnhancedLegendItem('Rework', 'rework_count',
                        Colors.grey),
                  ],
                ),
              ),

              // Chart
              Expanded(
                child: _isLoadingSummary
                    ? const Center(child: CircularProgressIndicator())
                    : _summaryData.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.bar_chart,
                                    size: 64, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                                const SizedBox(height: 16),
                                Text(
                                  'No data available',
                                  style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 16),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                    'Select users and click Get to load summary',
                                    style: TextStyle(
                                        color: theme.textTheme.bodySmall?.color,
                                        fontSize: 14),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadSummary,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16),
                                child: _buildChartArea(isMobile),
                              ),
                            ),
                ),
              ],
            ),
          if (_showUsersDropdown) _buildUsersDropdown(theme, isMobile),
        ],
      ),
    );
  }

  Widget _buildDateField(String label, DateTime date, ThemeData theme,
      bool isStart, bool isMobile) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (picked != null) {
          setState(() {
            if (isStart) {
              _startDate = picked;
            } else {
              _endDate = picked;
            }
          });
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 8 : 12,
          vertical: isMobile ? 10 : 12,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(isMobile ? 6 : 8),
              decoration: BoxDecoration(
                color: theme.primaryColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(
                Icons.calendar_today,
                size: isMobile ? 14 : 18,
                color: Colors.white,
              ),
            ),
            SizedBox(width: isMobile ? 6 : 12),
            Expanded(
              child: Text(
                '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: isMobile ? 11 : 14,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedLegendItem(String label, String key, Color color) {
    final theme = Theme.of(context);
    final count = _getTotalCount(key);
    final isVisible = _legendVisibility[key] ?? true;

    return InkWell(
      onTap: () {
        setState(() {
          _legendVisibility[key] = !isVisible;
        });
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
            child: isVisible
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 6),
          Text(
            '$label ($count)',
            style: TextStyle(
              fontSize: 12,
              color: isVisible ? theme.textTheme.bodyMedium?.color : theme.textTheme.bodySmall?.color,
              decoration:
                  isVisible ? TextDecoration.none : TextDecoration.lineThrough,
            ),
          ),
        ],
      ),
    );
  }

  // Users dropdown widget
  Widget _buildUsersDropdown(ThemeData theme, bool isMobile) {
    final bool isAllSelected = _selectedUserIds.length == _allUsers.length && _allUsers.isNotEmpty;

    return CompositedTransformFollower(
      link: _layerLink,
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topRight,
      offset: const Offset(0, 5),
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: isMobile ? 280 : 320,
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
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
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
                        const Text(
                          'Select Users',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setState(() => _showUsersDropdown = false),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _userSearchController,
                      onChanged: (value) {
                        setState(() => _userSearchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search users...',
                        hintStyle:
                            TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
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
                  ],
                ),
              ),
              // Users list
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    // Select All Checkbox
                    CheckboxListTile(
                      title: const Text(
                        'Select All',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      value: isAllSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedUserIds = _allUsers
                                .map((u) => u['uid']?.toString() ?? '')
                                .where((id) => id.isNotEmpty)
                                .toList();
                          } else {
                            _selectedUserIds.clear();
                          }
                        });
                      },
                      dense: true,
                      visualDensity:
                          const VisualDensity(horizontal: -4, vertical: -4),
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: theme.primaryColor,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    ..._filteredUsers.map((user) {
                      final userId = user['uid']?.toString() ?? '';
                      final userName = user['name']?.toString() ?? 'Unknown';
                      final isSelected = _selectedUserIds.contains(userId);

                      return CheckboxListTile(
                        title: Text(
                          userName,
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedUserIds.add(userId);
                            } else {
                              _selectedUserIds.remove(userId);
                            }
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartArea(bool isMobile) {
    final theme = Theme.of(context);
    // Calculate max value
    int maxVal = 0;
    for (var d in _summaryData) {
      int total = 0;
      total += int.tryParse(d['not_started_count']?.toString() ?? '0') ?? 0;
      total += int.tryParse(d['ongoing_count']?.toString() ?? '0') ?? 0;
      total += int.tryParse(d['completed_count']?.toString() ?? '0') ?? 0;
      total += int.tryParse(d['onhold_count']?.toString() ?? '0') ?? 0;
      total += int.tryParse(d['rework_count']?.toString() ?? '0') ?? 0;
      if (total > maxVal) maxVal = total;
    }
    // Round up to nearest 10, or 50 if large
    if (maxVal > 100) {
       maxVal = ((maxVal + 49) ~/ 50) * 50;
    } else {
       maxVal = ((maxVal + 9) ~/ 10) * 10;
    }
    if (maxVal == 0) maxVal = 10;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.outline.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Y-Axis Labels
              Column(
                children: _summaryData.map((data) {
                  final userName = data['name']?.toString() ?? 'Unknown';
                  return Container(
                    height: 50, // Fixed height for alignment
                    width: isMobile ? 80 : 120,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      userName,
                      style: TextStyle(
                        fontSize: isMobile ? 11 : 12,
                        fontWeight: FontWeight.w500,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  );
                }).toList(),
              ),
              // Vertical Axis Line
              Container(
                width: 1,
                color: theme.colorScheme.outline.withOpacity(0.5),
                height: _summaryData.length * 50.0,
              ),
              // Chart Area
              Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: _summaryData.length * 50.0,
                      child: Stack(
                        children: [
                          // Full Grid Lines Background
                          Row(
                            children: List.generate(10, (index) {
                              return Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      right: BorderSide(
                                        color: theme.colorScheme.outline.withOpacity(0.2),
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                          // Bars
                          Column(
                            children: _summaryData.map((data) {
                              return SizedBox(
                                height: 50,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildSingleBar(data, maxVal),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // X-Axis Scale
          Row(
            children: [
              SizedBox(width: isMobile ? 80 : 120), // Spacer for labels
              const SizedBox(width: 1), // Spacer for axis line
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(11, (index) {
                    final value = (maxVal * index / 10).round();
                    return Text(
                      value.toString(),
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleBar(Map<String, dynamic> data, int maxValue) {
    final theme = Theme.of(context);
    final notStarted =
        int.tryParse(data['not_started_count']?.toString() ?? '0') ?? 0;
    final ongoing = int.tryParse(data['ongoing_count']?.toString() ?? '0') ?? 0;
    final completed =
        int.tryParse(data['completed_count']?.toString() ?? '0') ?? 0;
    final onHold = int.tryParse(data['onhold_count']?.toString() ?? '0') ?? 0;
    final rework = int.tryParse(data['rework_count']?.toString() ?? '0') ?? 0;
    
    int visibleTotal = 0;
    if (_legendVisibility['completed_count'] ?? true) visibleTotal += completed;
    if (_legendVisibility['not_started_count'] ?? true) visibleTotal += notStarted;
    if (_legendVisibility['ongoing_count'] ?? true) visibleTotal += ongoing;
    if (_legendVisibility['onhold_count'] ?? true) visibleTotal += onHold;
    if (_legendVisibility['rework_count'] ?? true) visibleTotal += rework;

    final userId = data['logged_user_id']?.toString() ?? '';
    final userName = data['name']?.toString() ?? 'Unknown';

    if (visibleTotal == 0) return const SizedBox.shrink();

    return Container(
      height: 32, // Bar thickness
      margin: const EdgeInsets.symmetric(vertical: 9),
      child: FractionallySizedBox(
        widthFactor: (visibleTotal / maxValue).clamp(0.0, 1.0),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            if (completed > 0 && (_legendVisibility['completed_count'] ?? true))
              Expanded(
                flex: completed,
                child: GestureDetector(
                  onTap: () => _navigateToTicketDetails(
                      userId, 3, 'Completed', userName),
                  child: Container(color: Colors.green),
                ),
              ),
            if (notStarted > 0 &&
                (_legendVisibility['not_started_count'] ?? true))
              Expanded(
                flex: notStarted,
                child: GestureDetector(
                  onTap: () => _navigateToTicketDetails(
                      userId, 1, 'Not Started', userName),
                  child: Container(color: Colors.red),
                ),
              ),
            if (ongoing > 0 && (_legendVisibility['ongoing_count'] ?? true))
              Expanded(
                flex: ongoing,
                child: GestureDetector(
                  onTap: () => _navigateToTicketDetails(
                      userId, 2, 'On Going', userName),
                  child: Container(color: Colors.orange),
                ),
              ),
            if (onHold > 0 && (_legendVisibility['onhold_count'] ?? true))
              Expanded(
                flex: onHold,
                child: GestureDetector(
                  onTap: () => _navigateToTicketDetails(
                      userId, 5, 'On Hold', userName),
                  child: Container(color: theme.textTheme.bodyMedium?.color ?? Colors.black),
                ),
              ),
            if (rework > 0 && (_legendVisibility['rework_count'] ?? true))
              Expanded(
                flex: rework,
                child: GestureDetector(
                  onTap: () => _navigateToTicketDetails(
                      userId, 4, 'Rework', userName),
                  child: Container(color: Colors.grey[600]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// SUMMARY TICKET DETAILS PAGE
// ============================================================================
class _SummaryTicketDetailsPage extends StatefulWidget {
  final String userId;
  final int statusId;
  final String statusName;
  final String userName;
  final String fromDate;
  final String toDate;

  const _SummaryTicketDetailsPage({
    required this.userId,
    required this.statusId,
    required this.statusName,
    required this.userName,
    required this.fromDate,
    required this.toDate,
  });

  @override
  State<_SummaryTicketDetailsPage> createState() =>
      _SummaryTicketDetailsPageState();
}

class _SummaryTicketDetailsPageState extends State<_SummaryTicketDetailsPage> {
  final TicketService _ticketService = TicketService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = false;
  List<Map<String, dynamic>> _tickets = [];
  int _totalRecords = 0;
  int _currentPage = 0;
  final int _recordsPerPage = 16;

  String _searchColumn = '';
  String _searchKeys = '';

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() => _isLoading = true);

    try {
      final startingRecord = _currentPage * _recordsPerPage;

      final response = await _ticketService.getTasksListByEmpCode(
        id: widget.statusId,
        fromDate: widget.fromDate,
        toDate: widget.toDate,
        startingRecord: startingRecord,
        noOfRecords: _recordsPerPage,
        column: _searchColumn,
        keys: _searchKeys,
      );

      if (response['success'] == true) {
        final content = response['content'];
        if (content != null && content['Result'] == true) {
          final data = content['Data'];
          if (data != null) {
            setState(() {
              _tickets =
                  List<Map<String, dynamic>>.from(data['task_list'] ?? []);
              _totalRecords =
                  int.tryParse(data['total_records']?.toString() ?? '0') ?? 0;
              _isLoading = false;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading tickets: $e');
      setState(() => _isLoading = false);
    }
  }

  void _nextPage() {
    if ((_currentPage + 1) * _recordsPerPage < _totalRecords) {
      setState(() {
        _currentPage++;
      });
      _loadTickets();
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
      });
      _loadTickets();
    }
  }

  void _performSearch() {
    final searchText = _searchController.text.trim();
    if (searchText.isNotEmpty) {
      setState(() {
        _searchColumn = 'Task';
        _searchKeys = searchText;
        _currentPage = 0; // Reset to first page
      });
      _loadTickets();
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchColumn = '';
      _searchKeys = '';
      _currentPage = 0; // Reset to first page
    });
    _loadTickets();
  }

  Color _getStatusColor() {
    switch (widget.statusId) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.green;
      case 4:
        return Colors.grey;
      case 5:
        return Colors.black;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;
    final hasMorePages = _tickets.length < _totalRecords;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        toolbarHeight: 48,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.userName,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            Text(
              '${widget.statusName} ($_totalRecords)',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
        backgroundColor: theme.primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _currentPage = 0);
          await _loadTickets();
        },
        child: Column(
          children: [
            // Search Bar & Pagination
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: Row(
                children: [
                  // Longer search bar
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search Task Name',
                          hintStyle: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          suffixIcon: IconButton(
                            icon: Icon(Icons.search, color: Colors.grey[600], size: 18),
                            onPressed: _performSearch,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ),
                        onSubmitted: (_) => _performSearch(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Smaller pagination
                  Row(
                    children: [
                      InkWell(
                        onTap: _currentPage > 0 ? _prevPage : null,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_left,
                            size: 16,
                            color: _currentPage > 0
                                ? theme.primaryColor
                                : Colors.grey[400],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.primaryColor, width: 1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          '${_currentPage + 1}',
                          style: TextStyle(fontSize: 11, color: theme.primaryColor),
                        ),
                      ),
                      InkWell(
                        onTap: (_currentPage + 1) * _recordsPerPage < _totalRecords
                            ? _nextPage
                            : null,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: (_currentPage + 1) * _recordsPerPage < _totalRecords
                                ? theme.primaryColor
                                : Colors.grey[400],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Tickets List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _tickets.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox,
                                  size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No tickets found',
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 16),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _tickets.length,
                          itemBuilder: (context, index) {
                            final ticket = _tickets[index];
                            return _buildTicketCard(ticket, isMobile);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket, bool isMobile) {
    final ticketDetail = ticket['ticket_detail']?.toString() ?? 'No details';
    final feedback = ticket['feedback_description']?.toString() ?? '';
    final tags = ticket['tagged_users']?.toString() ?? '';
    final date = ticket['date']?.toString() ?? '';
    final statusColor = _getStatusColor();
    final stageName = ticket['stage_name']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[300]!),
      ),
      child: InkWell(
        onTap: () {
          try {
            final ticketModel = TicketModel.fromJson(ticket);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TicketDetailsPage(ticket: ticketModel),
              ),
            );
          } catch (e) {
            debugPrint('Error creating ticket model: $e');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error opening ticket details')),
            );
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Colored Strip (Status Color)
              Container(
                width: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Task Name + Stage
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              ticketDetail,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Stage Name (Top Right, No Background)
                          Text(
                            stageName,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Feedback (No Background)
                      if (feedback.isNotEmpty)
                        Text(
                          feedback,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 12),
                      // Bottom Row: Tags + Date
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Tags (No Background)
                          Expanded(
                            child: Text(
                              tags,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Date (No Background)
                          Text(
                            date.split(' ').first,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(String colorName) {
    switch (colorName.toLowerCase()) {
      case 'red':
        return Colors.red;
      case 'orange':
        return Colors.orange;
      case 'yellow':
        return Colors.yellow[700]!;
      case 'skyblue':
        return Colors.blue;
      case 'green':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
