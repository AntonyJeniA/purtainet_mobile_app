import 'package:flutter/material.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';

class NewTicketPage extends StatefulWidget {
  final VoidCallback? onToggleFullScreen;
  final bool? isFullScreen;

  const NewTicketPage({
    super.key,
    this.onToggleFullScreen,
    this.isFullScreen,
  });

  @override
  State<NewTicketPage> createState() => _NewTicketPageState();
}

class _NewTicketPageState extends State<NewTicketPage> {
  final _formKey = GlobalKey<FormState>();
  final TicketService _ticketService = TicketService();

  // Loading states
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  // Form controllers
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _projectController = TextEditingController();
  final TextEditingController _taskNameController = TextEditingController();
  final TextEditingController _contactNameController = TextEditingController();
  final TextEditingController _durationController =
      TextEditingController(text: '1 Hr');
  final TextEditingController _remarkController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();

  // API Data
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _priorities = [];
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _contacts = [];
  List<Map<String, dynamic>> _companies = [];

  // Selected values
  String? _selectedAddressCode;
  String? _selectedContactCode;
  String? _selectedProjectCode;
  String? _selectedPriorityCode;
  String _selectedMode = 'Remote';
  List<Map<String, dynamic>> _selectedTagUsers = [];

  // Date values
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();

  // File picker
  List<PlatformFile> _selectedFiles = [];

  final List<String> _modes = ['Remote', 'On-Site', 'Hybrid'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _companyController.dispose();
    _projectController.dispose();
    _taskNameController.dispose();
    _contactNameController.dispose();
    _durationController.dispose();
    _remarkController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  // Load all initial data from APIs
  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Call all APIs in parallel
      final results = await Future.wait([
        _ticketService.getNewTicketUsers(), // API 1
        _ticketService.getTaskPriorities(), // API 2
        _ticketService.getTicketCreateDefaults(), // API 3
        _ticketService.getCompaniesList(), // Get companies list
      ]);

      final usersResult = results[0];
      final prioritiesResult = results[1];
      final defaultsResult = results[2];
      final companiesResult = results[3];

      if (usersResult['success'] == true &&
          prioritiesResult['success'] == true &&
          defaultsResult['success'] == true) {
        _users = List<Map<String, dynamic>>.from(usersResult['users'] ?? []);
        _priorities = List<Map<String, dynamic>>.from(
            prioritiesResult['priorities'] ?? []);
        _companies =
            List<Map<String, dynamic>>.from(companiesResult['companies'] ?? []);

        // Sort all lists alphabetically
        _companies.sort((a, b) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['name'] ?? '').toString().toLowerCase()));
        _users.sort((a, b) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['name'] ?? '').toString().toLowerCase()));
        _priorities.sort((a, b) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['name'] ?? '').toString().toLowerCase()));

        // Set default values from API
        _selectedAddressCode = defaultsResult['add_code'];
        _companyController.text = defaultsResult['add_name'] ?? '';
        _selectedContactCode = defaultsResult['cont_code'];
        _contactNameController.text = defaultsResult['cont_name'] ?? '';

        // Load contacts based on default address code, but NOT projects
        // Projects will show "Not Available" until user clicks on company dropdown
        if (_selectedAddressCode != null) {
          final contactsResult = await _ticketService
              .getContactsByAddressCode(_selectedAddressCode!);

          if (contactsResult['success'] == true) {
            _contacts = List<Map<String, dynamic>>.from(
                contactsResult['contacts'] ?? []);
            // Sort contacts alphabetically
            _contacts.sort((a, b) => (a['contact_name'] ?? '')
                .toString()
                .toLowerCase()
                .compareTo((b['contact_name'] ?? '').toString().toLowerCase()));
          }
        }

        // Set default priority to Medium
        final mediumPriority = _priorities.firstWhere(
          (p) => p['name']?.toString().toLowerCase() == 'medium',
          orElse: () => _priorities.isNotEmpty ? _priorities[0] : {},
        );
        if (mediumPriority.isNotEmpty) {
          _selectedPriorityCode = mediumPriority['code'];
        }

        setState(() {
          _isLoading = false;
        });
        print('✅ NEW TICKET: Data loaded successfully, _isLoading = false');
      } else {
        setState(() {
          _errorMessage = 'Failed to load initial data';
          _isLoading = false;
        });
        print('❌ NEW TICKET: Failed to load data');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
      print('❌ NEW TICKET: Error loading data: $e');
    }
  }

  // Handle company selection change
  Future<void> _onCompanyChanged(String? addressCode) async {
    if (addressCode == null) return;

    setState(() {
      _selectedAddressCode = addressCode;
      _selectedContactCode = null;
      _selectedProjectCode = null;
      _contactNameController.clear();
      _projectController.clear();
      _projects = [];
      _contacts = [];
    });

    // Load projects and contacts for selected company
    try {
      final results = await Future.wait([
        _ticketService.getProjectsByAddressCode(addressCode),
        _ticketService.getContactsByAddressCode(addressCode),
      ]);

      final projectsResult = results[0];
      final contactsResult = results[1];

      setState(() {
        if (projectsResult['success'] == true) {
          _projects =
              List<Map<String, dynamic>>.from(projectsResult['projects'] ?? []);
          // Sort projects alphabetically
          _projects.sort((a, b) => (a['project_name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo((b['project_name'] ?? '').toString().toLowerCase()));
        }

        if (contactsResult['success'] == true) {
          _contacts =
              List<Map<String, dynamic>>.from(contactsResult['contacts'] ?? []);
          // Sort contacts alphabetically
          _contacts.sort((a, b) => (a['contact_name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo((b['contact_name'] ?? '').toString().toLowerCase()));
        }
      });
    } catch (e) {
      if (mounted) {
      ToastHelper.showError(context, 'Error loading company data: $e');
    }
    }
  }

  // Save/Create new ticket
  Future<void> _saveTicket() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedAddressCode == null ||
      _selectedContactCode == null ||
      _selectedPriorityCode == null) {
    ToastHelper.showError(context, 'Please fill all required fields');
    return;
  }

    setState(() => _isSaving = true);

    final dateFormat = DateFormat('yyyy-MM-dd');

    final result = await _ticketService.createTicket(
      ledgerAddress: _selectedAddressCode!,
      ledgerContact: _selectedContactCode!,
      projectCode: _selectedProjectCode ?? '',
      taskName: _taskNameController.text,
      priority: _selectedPriorityCode!,
      duration: _durationController.text,
      mode: _selectedMode,
      remark: _remarkController.text,
      durationStart: dateFormat.format(_startDate),
      durationEnd: dateFormat.format(_endDate),
      tags: _tagsController.text,
    );

    setState(() => _isSaving = false);

    if (result['success'] == true) {
    if (mounted) {
      ToastHelper.showSuccess(context, result['message'] ?? 'Ticket created successfully');
      Navigator.pop(
          context, true); // Return true to indicate success and refresh list
    }
  } else {
    if (mounted) {
      ToastHelper.showError(context, result['message'] ?? 'Failed to create ticket');
    }
  }
  }

  @override
  Widget build(BuildContext context) {
    print(
        '🎨 NEW TICKET BUILD: _isLoading=$_isLoading, _errorMessage=$_errorMessage, _users.length=${_users.length}, _companies.length=${_companies.length}');

    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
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
                    'New Ticket',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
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
                if (!isMobile) ...[
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                    icon: Icon(
                      widget.isFullScreen == true
                          ? Icons.fullscreen_exit
                          : Icons.fullscreen,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: widget.onToggleFullScreen,
                    tooltip: widget.isFullScreen == true
                        ? 'Exit Fullscreen'
                        : 'Fullscreen',
                  ),
                ],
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
            child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_errorMessage!,
                          style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadInitialData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadInitialData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Input Form Header
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color:
                                    theme.primaryColor.withValues(alpha: 0.8),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(8),
                                  topRight: Radius.circular(8),
                                ),
                              ),
                              child: const Text(
                                'Input Form',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                            // Form Container
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(8),
                                  bottomRight: Radius.circular(8),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Company Name and Project Row
                                  if (isMobile) ...[
                                    _buildFormField(
                                      label: 'Company Name',
                                      isRequired: true,
                                      child: _buildCompanyDropdown(theme),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFormField(
                                      label: 'Project',
                                      isRequired: false,
                                      child: _buildProjectDropdown(theme),
                                    ),
                                  ] else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Company Name',
                                            isRequired: true,
                                            child: _buildCompanyDropdown(theme),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Project',
                                            isRequired: false,
                                            child: _buildProjectDropdown(theme),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Task Name
                                  _buildFormField(
                                    label: 'Task Name',
                                    isRequired: true,
                                    child: _buildTextFieldWithInfoIcon(
                                      controller: _taskNameController,
                                      hintText: 'Enter Task Name',
                                      theme: theme,
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Contact Name and Priority Row
                                  if (isMobile) ...[
                                    _buildFormField(
                                      label: 'Contact Name',
                                      isRequired: true,
                                      child: _buildContactDropdown(theme),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFormField(
                                      label: 'Priority',
                                      isRequired: true,
                                      child: _buildPriorityDropdown(theme),
                                    ),
                                  ] else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Contact Name',
                                            isRequired: true,
                                            child: _buildContactDropdown(theme),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Priority',
                                            isRequired: true,
                                            child:
                                                _buildPriorityDropdown(theme),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Mode and Duration Row
                                  if (isMobile) ...[
                                    _buildFormField(
                                      label: 'Mode',
                                      isRequired: true,
                                      child: _buildDropdownWithInfoIcon(
                                        value: _selectedMode,
                                        items: _modes,
                                        onChanged: (value) {
                                          setState(
                                              () => _selectedMode = value!);
                                        },
                                        theme: theme,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFormField(
                                      label: 'Duration',
                                      isRequired: true,
                                      child: _buildTextFieldWithInfoIcon(
                                        controller: _durationController,
                                        hintText: '1 Hr',
                                        theme: theme,
                                      ),
                                    ),
                                  ] else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Mode',
                                            isRequired: true,
                                            child: _buildDropdownWithInfoIcon(
                                              value: _selectedMode,
                                              items: _modes,
                                              onChanged: (value) {
                                                setState(() =>
                                                    _selectedMode = value!);
                                              },
                                              theme: theme,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Duration',
                                            isRequired: true,
                                            child: _buildTextFieldWithInfoIcon(
                                              controller: _durationController,
                                              hintText: '1 Hr',
                                              theme: theme,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Duration Start and End Date Row
                                  if (isMobile) ...[
                                    _buildFormField(
                                      label: 'Select Duration Start',
                                      isRequired: true,
                                      child: _buildDateField(
                                        date: _startDate,
                                        onTap: () => _selectDate(context, true),
                                        theme: theme,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFormField(
                                      label: 'Select Duration End',
                                      isRequired: true,
                                      child: _buildDateField(
                                        date: _endDate,
                                        onTap: () =>
                                            _selectDate(context, false),
                                        theme: theme,
                                      ),
                                    ),
                                  ] else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Select Duration Start',
                                            isRequired: true,
                                            child: _buildDateField(
                                              date: _startDate,
                                              onTap: () =>
                                                  _selectDate(context, true),
                                              theme: theme,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _buildFormField(
                                            label: 'Select Duration End',
                                            isRequired: true,
                                            child: _buildDateField(
                                              date: _endDate,
                                              onTap: () =>
                                                  _selectDate(context, false),
                                              theme: theme,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Remark
                                  _buildFormField(
                                    label: 'Remark ( Max : 1000 letters )',
                                    isRequired: true,
                                    child: _buildMultilineTextFieldWithInfoIcon(
                                      controller: _remarkController,
                                      hintText: 'Enter Remark',
                                      theme: theme,
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Tags - User selection
                                  _buildFormField(
                                    label: 'Tags (Select Users)',
                                    isRequired: false,
                                    child: InkWell(
                                      onTap: _showTagUsersDialog,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 48,
                                            constraints: const BoxConstraints(
                                              minHeight: 48,
                                            ),
                                            decoration: BoxDecoration(
                                              color: theme.primaryColor,
                                              borderRadius:
                                                  const BorderRadius.only(
                                                topLeft: Radius.circular(4),
                                                bottomLeft: Radius.circular(4),
                                              ),
                                            ),
                                            child: const Center(
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                    vertical: 12.0),
                                                child: Icon(Icons.people,
                                                    color: Colors.white,
                                                    size: 20),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                minHeight: 48,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 12),
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                    color: Colors.grey[300]!),
                                                borderRadius:
                                                    const BorderRadius.only(
                                                  topRight: Radius.circular(4),
                                                  bottomRight:
                                                      Radius.circular(4),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child:
                                                        _selectedTagUsers
                                                                .isEmpty
                                                            ? Text(
                                                                'Select Users',
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 14,
                                                                  color: Colors
                                                                          .grey[
                                                                      600],
                                                                ),
                                                              )
                                                            : Wrap(
                                                                spacing: 8,
                                                                runSpacing: 8,
                                                                children:
                                                                    _selectedTagUsers
                                                                        .map(
                                                                            (user) {
                                                                  return Container(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .only(
                                                                      left: 8,
                                                                      right: 4,
                                                                      top: 4,
                                                                      bottom: 4,
                                                                    ),
                                                                    decoration:
                                                                        BoxDecoration(
                                                                      color: theme
                                                                          .primaryColor
                                                                          .withValues(
                                                                              alpha: 0.1),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              4),
                                                                      border:
                                                                          Border
                                                                              .all(
                                                                        color: theme
                                                                            .primaryColor
                                                                            .withValues(alpha: 0.3),
                                                                      ),
                                                                    ),
                                                                    child: Row(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        Text(
                                                                          user['name'] ??
                                                                              '',
                                                                          style:
                                                                              TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            color:
                                                                                theme.primaryColor,
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                        const SizedBox(
                                                                            width:
                                                                                4),
                                                                        InkWell(
                                                                          onTap:
                                                                              () {
                                                                            setState(() {
                                                                              _selectedTagUsers.removeWhere((u) => u['id'] == user['id']);
                                                                              // Store user IDs (comma-separated) for API, not names
                                                                              _tagsController.text = _selectedTagUsers.map((u) => u['id'].toString()).join(',');
                                                                            });
                                                                          },
                                                                          child:
                                                                              Icon(
                                                                            Icons.close,
                                                                            size:
                                                                                16,
                                                                            color:
                                                                                theme.primaryColor,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  );
                                                                }).toList(),
                                                              ),
                                                  ),
                                                  Icon(Icons.arrow_drop_down,
                                                      color: Colors.grey[600]),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Upload Files
                                  _buildFormField(
                                    label: 'Upload files',
                                    isRequired: false,
                                    child: SizedBox(
                                      height: 48,
                                      child: Row(
                                        children: [
                                          ElevatedButton(
                                            onPressed: _pickFiles,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.grey[300],
                                              foregroundColor: Colors.black87,
                                              elevation: 0,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 12,
                                              ),
                                            ),
                                            child: const Text('Choose files'),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              _selectedFiles.isEmpty
                                                  ? 'No file chosen'
                                                  : '${_selectedFiles.length} file(s) selected',
                                              style: TextStyle(
                                                color: _selectedFiles.isEmpty
                                                    ? Colors.grey
                                                    : Colors.black87,
                                                fontSize: 14,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Action Buttons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton(
                                  onPressed: _isSaving ? null : _saveTicket,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  child: _isSaving
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Colors.white),
                                          ),
                                        )
                                      : const Text('Save',
                                          style: TextStyle(fontSize: 16)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
    );
    }

  Widget _buildFormField({
    required String label,
    required bool isRequired,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildTextFieldWithInfoIcon({
    required TextEditingController controller,
    required String hintText,
    required ThemeData theme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: TextFormField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hintText,
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                errorStyle: const TextStyle(height: 0, fontSize: 0),
              ),
              validator: (value) => null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultilineTextFieldWithInfoIcon({
    required TextEditingController controller,
    required String hintText,
    required ThemeData theme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 150,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Padding(
            padding: EdgeInsets.only(top: 12.0),
            child: Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: TextFormField(
            controller: controller,
            maxLines: 5,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: hintText,
              border: OutlineInputBorder(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
                borderSide: BorderSide(color: theme.primaryColor, width: 2),
              ),
              contentPadding: const EdgeInsets.all(12),
              errorStyle: const TextStyle(height: 0, fontSize: 0),
            ),
            validator: (value) => null,
          ),
        ),
      ],
    );
  }

  // Build priority dropdown with API data
  Widget _buildPriorityDropdown(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.flag, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: DropdownButtonFormField<String>(
              value: _selectedPriorityCode,
              isExpanded: true,
              menuMaxHeight: 300,
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.colorScheme.primaryContainer,
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
              items: _priorities.map((priority) {
                return DropdownMenuItem<String>(
                  value: priority['code'],
                  child: Text(
                    priority['name'] ?? '',
                    style: const TextStyle(fontSize: 14),
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedPriorityCode = value;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownWithInfoIcon({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
    required ThemeData theme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.info_outline, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: DropdownButtonFormField<String>(
              value: value,
              isExpanded: true,
              menuMaxHeight: 300,
              icon: const Icon(Icons.arrow_drop_down),
              decoration: InputDecoration(
                filled: true,
                fillColor: theme.colorScheme.primaryContainer,
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, style: const TextStyle(fontSize: 14)),
                );
              }).toList(),
              onChanged: onChanged,
              validator: (value) => null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField({
    required DateTime date,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Center(
              child: Icon(Icons.calendar_today, color: Colors.white, size: 20),
            ),
          ),
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
              ),
              child: Text(
                '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // File picker method
  Future<void> _pickFiles() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
      );

      if (result != null) {
        setState(() {
          _selectedFiles = result.files;
        });
      }
    } catch (e) {
      if (mounted) {
      ToastHelper.showError(context, 'Error picking files: $e');
    }
    }
  }

  // Show tag users dialog
  Future<void> _showTagUsersDialog() async {
    final selectedUsers = await showDialog<List<Map<String, dynamic>>>(
      context: context,
      builder: (context) => _TagUsersDialog(
        users: _users,
        selectedUsers: _selectedTagUsers,
      ),
    );

    if (selectedUsers != null) {
      setState(() {
        _selectedTagUsers = selectedUsers;
        // Store user IDs (comma-separated) for API, not names
        _tagsController.text = selectedUsers.map((u) => u['id'].toString()).join(',');
      });
    }
  }

  // Show project selection dialog
  Future<void> _showProjectSelectionDialog(ThemeData theme) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Project'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _projects.length,
            itemBuilder: (context, index) {
              final project = _projects[index];
              return ListTile(
                title: Text(project['project_name'] ?? ''),
                onTap: () {
                  Navigator.pop(context, project['project_code']);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedProjectCode = selected;
        final project = _projects.firstWhere(
          (p) => p['project_code'] == selected,
          orElse: () => {},
        );
        _projectController.text = project['project_name'] ?? '';
      });
    }
  }

  // Build company dropdown
  Widget _buildCompanyDropdown(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.business, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: DropdownButtonFormField<String>(
              value: _selectedAddressCode,
              isExpanded: true,
              menuMaxHeight: 300,
              icon: const Icon(Icons.arrow_drop_down),
              decoration: InputDecoration(
                hintText: 'Select Company',
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
              items: _companies.map((company) {
                return DropdownMenuItem<String>(
                  value: company['code'],
                  child: Text(
                    company['name'] ?? '',
                    style: const TextStyle(fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  final company = _companies.firstWhere(
                    (c) => c['code'] == value,
                    orElse: () => {},
                  );
                  _companyController.text = company['name'] ?? '';
                  _onCompanyChanged(value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // Build project dropdown
  Widget _buildProjectDropdown(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.folder, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: _selectedProjectCode == null
                ? InkWell(
                    onTap: () async {
                      // Load projects when user clicks on "Not Available"
                      if (_selectedAddressCode != null) {
                        if (_projects.isEmpty) {
                          // Load projects if not already loaded
                          final projectsResult = await _ticketService
                              .getProjectsByAddressCode(_selectedAddressCode!);
                          if (projectsResult['success'] == true) {
                            setState(() {
                              _projects = List<Map<String, dynamic>>.from(
                                  projectsResult['projects'] ?? []);
                              _projects.sort((a, b) => (a['project_name'] ?? '')
                                  .toString()
                                  .toLowerCase()
                                  .compareTo((b['project_name'] ?? '')
                                      .toString()
                                      .toLowerCase()));
                            });
                          }
                        }
                        // Show project selection dialog
                        if (_projects.isNotEmpty) {
                          await _showProjectSelectionDialog(theme);
                        }
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        border: Border.all(color: Theme.of(context).colorScheme.outline),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '***** Not Available *****',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                          Icon(Icons.arrow_drop_down, color: theme.colorScheme.onSurfaceVariant),
                        ],
                      ),
                    ),
                  )
                : DropdownButtonFormField<String>(
                    value: _selectedProjectCode,
                    isExpanded: true,
                    menuMaxHeight: 300,
                    icon: const Icon(Icons.arrow_drop_down),
                    hint: const Text(
                      'Select Project',
                      style: TextStyle(fontSize: 14),
                    ),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        ),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        ),
                        borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(4),
                          bottomRight: Radius.circular(4),
                        ),
                        borderSide:
                            BorderSide(color: theme.primaryColor, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                    ),
                    items: _projects.map((project) {
                      return DropdownMenuItem<String>(
                        value: project['project_code'],
                        child: Text(
                          project['project_name'] ?? '',
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedProjectCode = value;
                        final project = _projects.firstWhere(
                          (p) => p['project_code'] == value,
                          orElse: () => {},
                        );
                        _projectController.text = project['project_name'] ?? '';
                      });
                    },
                  ),
          ),
        ),
      ],
    );
  }

  // Build contact dropdown
  Widget _buildContactDropdown(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Center(
            child: Icon(Icons.person, color: Colors.white, size: 20),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: DropdownButtonFormField<String>(
              value: _selectedContactCode,
              isExpanded: true,
              menuMaxHeight: 300,
              icon: const Icon(Icons.arrow_drop_down),
              decoration: InputDecoration(
                hintText: _contacts.isEmpty
                    ? 'Select company first'
                    : 'Select Contact',
                border: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(4),
                    bottomRight: Radius.circular(4),
                  ),
                  borderSide: BorderSide(color: theme.primaryColor, width: 2),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
              items: _contacts.map((contact) {
                return DropdownMenuItem<String>(
                  value: contact['code'],
                  child: Text(
                    contact['contact_name'] ?? '',
                    style: const TextStyle(fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _contacts.isEmpty
                  ? null
                  : (value) {
                      setState(() {
                        _selectedContactCode = value;
                        final contact = _contacts.firstWhere(
                          (c) => c['code'] == value,
                          orElse: () => {},
                        );
                        _contactNameController.text =
                            contact['contact_name'] ?? '';
                      });
                    },
            ),
          ),
        ),
      ],
    );
  }
}

// Tag Users Dialog Widget
class _TagUsersDialog extends StatefulWidget {
  final List<Map<String, dynamic>> users;
  final List<Map<String, dynamic>> selectedUsers;

  const _TagUsersDialog({
    required this.users,
    required this.selectedUsers,
  });

  @override
  State<_TagUsersDialog> createState() => _TagUsersDialogState();
}

class _TagUsersDialogState extends State<_TagUsersDialog> {
  late List<Map<String, dynamic>> _selectedUsers;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredUsers = [];

  @override
  void initState() {
    super.initState();
    _selectedUsers = List.from(widget.selectedUsers);
    _filteredUsers = widget.users;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterUsers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredUsers = widget.users;
      } else {
        _filteredUsers = widget.users
            .where((user) =>
                user['name']
                    ?.toString()
                    .toLowerCase()
                    .contains(query.toLowerCase()) ??
                false)
            .toList();
      }
    });
  }

  bool _isUserSelected(Map<String, dynamic> user) {
    return _selectedUsers.any((u) => u['id'] == user['id']);
  }

  void _toggleUser(Map<String, dynamic> user) {
    setState(() {
      if (_isUserSelected(user)) {
        _selectedUsers.removeWhere((u) => u['id'] == user['id']);
      } else {
        _selectedUsers.add(user);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        width: 400,
        height: 500,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Users',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Search field
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onChanged: _filterUsers,
            ),
            const SizedBox(height: 16),

            // Selected count
            Text(
              '${_selectedUsers.length} user(s) selected',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: 8),

            // Users list
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: ListView.builder(
                  itemCount: _filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = _filteredUsers[index];
                    final isSelected = _isUserSelected(user);

                    return ListTile(
                      dense: true,
                      title: Text(
                        user['name'] ?? '',
                        style: const TextStyle(fontSize: 14),
                      ),
                      leading: Checkbox(
                        value: isSelected,
                        onChanged: (_) => _toggleUser(user),
                        activeColor: theme.primaryColor,
                      ),
                      onTap: () => _toggleUser(user),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, _selectedUsers),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
