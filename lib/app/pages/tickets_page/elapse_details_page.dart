import 'package:flutter/material.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:purta_i_net/app/services/elapse_service.dart';
import 'package:purta_i_net/tokenstorage.dart';

class ElapseDetailsPage extends StatefulWidget {
  const ElapseDetailsPage({super.key});

  @override
  State<ElapseDetailsPage> createState() => _ElapseDetailsPageState();
}

class _ElapseDetailsPageState extends State<ElapseDetailsPage> {
  final ElapseService _elapseService = ElapseService();
  final TokenStorage _tokenStorage = TokenStorage();
  
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  String? _errorMessage;
  
  // Users list
  List<Map<String, dynamic>> _users = [];
  String? _selectedUserId;
  String? _selectedUserName;
  
  // Elapse data from API
  List<Map<String, dynamic>> _elapseData = [];
  List<Map<String, dynamic>> _groupedData = [];
  List<Map<String, dynamic>> _summaryData = [];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    // Load users list first
    await _loadUsers();
    
    // Get current user ID from storage
    final currentUserId = await _tokenStorage.getUserId();
    debugPrint("TokenStorage: Fetched UserID = $currentUserId");
    
    if (currentUserId != null) {
      // CRITICAL FIX: Use the current user ID directly for elapse report
      // Don't try to match with names - use the actual user ID
      setState(() {
        _selectedUserId = currentUserId.toString();
        _selectedUserName = 'Current User';
      });
      
      debugPrint("✅ Using current user ID directly: $_selectedUserId");
      
      // Try to find the user name from the users list for display
      if (_users.isNotEmpty) {
        final matchingUser = _users.firstWhere(
          (u) => u['uid']?.toString() == currentUserId.toString(),
          orElse: () => {},
        );
        
        if (matchingUser.isNotEmpty && matchingUser['name'] != null) {
          setState(() {
            _selectedUserName = matchingUser['name'];
          });
          debugPrint("✅ Found matching user name: $_selectedUserName");
        } else {
          debugPrint("⚠️ User name not found in list, using 'Current User'");
        }
      }
      
      // Load elapse report with the current user ID
      await _loadElapseReport();
    } else {
      debugPrint("❌ Current user ID is null");
      setState(() {
        _errorMessage = 'Unable to load user information. Please try logging in again.';
      });
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _elapseService.getCurrentProjectUsers();

    if (result['success'] == true) {
      setState(() {
        _users = List<Map<String, dynamic>>.from(result['users'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Failed to load users';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadElapseReport() async {
    if (_selectedUserId == null) {
      setState(() {
        _errorMessage = 'Please select a user';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _elapseService.getElapseReport(
      userId: _selectedUserId!,
      date: _selectedDate,
    );

    if (result['success'] == true) {
      final data = result['data'];
      setState(() {
        _elapseData = List<Map<String, dynamic>>.from(data['list'] ?? []);
        _groupedData = List<Map<String, dynamic>>.from(data['grp_list'] ?? []);
        _summaryData = List<Map<String, dynamic>>.from(data['grp'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Failed to load report';
        _elapseData = [];
        _isLoading = false;
      });
    }
  }

  // Mock data for elapse details (fallback)
  final List<Map<String, dynamic>> _mockElapseData = [
    {
      'ticketRequest': 'Tickets and attendance module',
      'currentStatus': 'Working on the ticket page new create fo',
      'stage': 'Work',
      'status': 'On Going',
      'startTime': '08:56:22',
      'endTime': '03:46:43',
      'timeTaken': '2 hr 9 min',
      'location': '',
      'ticketName': 'Tickets and attendance module',
      'projectKey': '***** Not Available *****',
      'timeTakenRight': '16:01',
    },
    {
      'ticketRequest': 'API Integration and Testing',
      'currentStatus': 'Learning new API documentation',
      'stage': 'Learning',
      'status': 'On Going',
      'startTime': '03:46:43',
      'endTime': '05:01:56',
      'timeTaken': '1 hr 15 min',
      'location': '',
      'ticketName': '',
      'projectKey': '',
      'timeTakenRight': '',
    },
    {
      'ticketRequest': 'Database Optimization',
      'currentStatus': 'Planning database schema changes',
      'stage': 'Planning',
      'status': 'On Going',
      'startTime': '05:01:56',
      'endTime': '05:43:41',
      'timeTaken': '0 hr 41 min',
      'location': '',
      'ticketName': '',
      'projectKey': '',
      'timeTakenRight': '',
    },
    {
      'ticketRequest': 'New Team Member Onboarding',
      'currentStatus': 'Training on project architecture',
      'stage': 'Training',
      'status': 'On Going',
      'startTime': '05:43:41',
      'endTime': '06:33:46',
      'timeTaken': '0 hr 50 min',
      'location': '',
      'ticketName': '',
      'projectKey': '',
      'timeTakenRight': '',
    },
    {
      'ticketRequest': 'Mobile App Development',
      'currentStatus': 'Working on responsive design',
      'stage': 'Work',
      'status': 'On Going',
      'startTime': '06:33:46',
      'endTime': '07:52:15',
      'timeTaken': '1 hr 18 min',
      'location': '',
      'ticketName': '',
      'projectKey': '',
      'timeTakenRight': '',
    },
    {
      'ticketRequest': 'Code Review and Refactoring',
      'currentStatus': 'Learning best practices for clean code',
      'stage': 'Learning',
      'status': 'On Going',
      'startTime': '07:52:15',
      'endTime': '11:48:24',
      'timeTaken': '3 hr 56 min',
      'location': '',
      'ticketName': '',
      'projectKey': '',
      'timeTakenRight': '',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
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
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Elapse Details',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                if (!isMobile)
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                    icon: const Icon(Icons.crop_square,
                        color: Colors.white, size: 20),
                    onPressed: () {},
                    tooltip: 'Maximize',
                  ),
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
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await _loadElapseReport();
              },
              child: Column(
                children: [
            // Date Selector with attached search button and details icon
            Container(
              padding:
                  isMobile ? const EdgeInsets.all(8) : const EdgeInsets.all(16),
              color: theme.colorScheme.surface,
              child: Column(
                children: [
                  // Date Selector Row
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: _selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2030),
                                  );
                                  if (date != null) {
                                    setState(() => _selectedDate = date);
                                    _loadElapseReport();
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    border: Border.all(color: theme.colorScheme.outline),
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(4),
                                      bottomLeft: Radius.circular(4),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.calendar_today, size: 16),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_selectedDate.day.toString().padLeft(2, '0')}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.year}',
                                        style: const TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: _isLoading ? null : _loadElapseReport,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: _isLoading ? Colors.grey : theme.primaryColor,
                                  borderRadius: const BorderRadius.only(
                                    topRight: Radius.circular(4),
                                    bottomRight: Radius.circular(4),
                                  ),
                                  border: Border.all(
                                    color: _isLoading ? Colors.grey : theme.primaryColor,
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : const Icon(Icons.search, size: 18, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Details Icon Button
                      InkWell(
                        onTap: _summaryData.isEmpty ? null : () => _showDetailsDialog(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _summaryData.isEmpty ? theme.colorScheme.tertiaryContainer : theme.primaryColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Icon(
                            Icons.table_chart_outlined,
                            size: 20,
                            color: _summaryData.isEmpty ? theme.textTheme.bodySmall?.color : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),

            // Data Table
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _elapseData.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.4)),
                              const SizedBox(height: 16),
                              Text(
                                _errorMessage ?? 'No data available for selected date',
                                style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : isMobile
                          ? _buildMobileView()
                          : _buildDesktopView(theme),
            ),
          ],
        ),
      ),
    ),
  ],
),
    );
  }

  Widget _buildDesktopView(ThemeData theme) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: Container(
          color: theme.colorScheme.surface,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(theme.primaryColor),
            columnSpacing: 16,
            horizontalMargin: 16,
            columns: const [
              DataColumn(
                label: Text(
                  'Ticket Request',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Current Status',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Stage',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Status',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Start time',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'End Time',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Time Taken',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Location',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Ticket Name',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Project key',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Time Taken',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
            ],
            rows: _elapseData.map((data) {
              // Get status color
              Color statusColor = Colors.orange;
              final statusColorStr = data['status_color']?.toString().toLowerCase() ?? '';
              if (statusColorStr == 'red') statusColor = Colors.red;
              else if (statusColorStr == 'orange') statusColor = Colors.orange;
              else if (statusColorStr == 'green') statusColor = Colors.green;
              else if (statusColorStr == 'grey') statusColor = Colors.grey;
              else if (statusColorStr == 'black') statusColor = Colors.black;

              return DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 150,
                      child: Text(
                        data['task_name'] ?? '',
                        style: const TextStyle(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 200,
                      child: Text(
                        data['content'] ?? '',
                        style: const TextStyle(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        data['stage_name'] ?? '',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        data['status_name'] ?? '',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                  ),
                  DataCell(Text(data['from_time'] ?? '',
                      style: const TextStyle(fontSize: 11))),
                  DataCell(Text(data['to_time'] ?? '',
                      style: const TextStyle(fontSize: 11))),
                  DataCell(Text(data['time_taken'] ?? '',
                      style: const TextStyle(fontSize: 11))),
                  DataCell(Text(data['latitude'] ?? '',
                      style: const TextStyle(fontSize: 11))),
                  DataCell(
                    SizedBox(
                      width: 150,
                      child: Text(
                        data['task_name'] ?? '',
                        style: const TextStyle(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 150,
                      child: Text(
                        data['ticket_no'] ?? '',
                        style: const TextStyle(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(Text(data['time_taken'] ?? '',
                      style: const TextStyle(fontSize: 11))),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileView() {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _elapseData.length,
      itemBuilder: (context, index) {
        final theme = Theme.of(context);
        final data = _elapseData[index];
        
        // Get status color
        Color statusColor = Colors.orange;
        final statusColorStr = data['status_color']?.toString().toLowerCase() ?? '';
        if (statusColorStr == 'red') statusColor = Colors.red;
        else if (statusColorStr == 'orange') statusColor = Colors.orange;
        else if (statusColorStr == 'green') statusColor = Colors.green;
        else if (statusColorStr == 'grey') statusColor = Colors.grey;
        else if (statusColorStr == 'black') statusColor = Colors.black;
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              childrenPadding: const EdgeInsets.only(left: 14, right: 14, bottom: 14),
              leading: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data['task_name'] ?? 'No Task Name',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textTheme.bodyMedium?.color,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        data['stage_name'] ?? '',
                        style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data['content'] ?? '',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodyMedium?.color,
                      fontWeight: FontWeight.normal,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          children: [
                            const TextSpan(
                              text: 'Start: ',
                              style: TextStyle(fontWeight: FontWeight.normal),
                            ),
                            TextSpan(
                              text: data['from_time'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          children: [
                            const TextSpan(
                              text: 'End: ',
                              style: TextStyle(fontWeight: FontWeight.normal),
                            ),
                            TextSpan(
                              text: data['to_time'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      data['time_taken'] ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodyMedium?.color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow('Ticket Name', data['task_name'] ?? 'N/A'),
                      const SizedBox(height: 8),
                      _buildDetailRow('Ticket No', data['ticket_no'] ?? 'N/A'),
                      const SizedBox(height: 8),
                      _buildDetailRow('Created By', data['created_by'] ?? 'N/A'),
                      const SizedBox(height: 8),
                      _buildDetailRow('Status', data['status_name'] ?? 'N/A'),
                      const SizedBox(height: 8),
                      _buildDetailRow('Time Taken', data['time_taken'] ?? 'N/A'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Text(': ', style: TextStyle(fontSize: 11)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  void _showDetailsDialog(BuildContext context) {
    final theme = Theme.of(context);
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.table_chart, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Task Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              
              // Summary Table
              Flexible(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Table Header
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(8),
                              topRight: Radius.circular(8),
                            ),
                          ),
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2),
                              1: FlexColumnWidth(1.5),
                              2: FlexColumnWidth(1),
                            },
                            children: [
                              TableRow(
                                children: [
                                  _buildTableHeaderCell('Ticket Name'),
                                  _buildTableHeaderCell('Project Key'),
                                  _buildTableHeaderCell('Time Taken'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        
                        // Table Body
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(8),
                              bottomRight: Radius.circular(8),
                            ),
                          ),
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(2),
                              1: FlexColumnWidth(1.5),
                              2: FlexColumnWidth(1),
                            },
                            children: _summaryData.map((summary) {
                              return TableRow(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: Colors.grey[200]!),
                                  ),
                                ),
                                children: [
                                  _buildTableCell(summary['_task_name_'] ?? 'N/A'),
                                  _buildTableCell(summary['_project_short_name_'] ?? 'N/A'),
                                  _buildTableCell(
                                    summary['_total_time_taken_'] ?? 'N/A',
                                    isBold: true,
                                  ),
                                ],
                              );
                            }).toList(),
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
      ),
    );
  }

  Widget _buildTableHeaderCell(String text) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildTableCell(String text, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: Colors.black87,
        ),
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
