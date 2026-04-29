import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';

class ViewTagsPage extends StatefulWidget {
  final String ticketCode;
  final String ticketTitle;

  const ViewTagsPage({
    super.key,
    required this.ticketCode,
    required this.ticketTitle,
  });

  @override
  State<ViewTagsPage> createState() => _ViewTagsPageState();
}

class _ViewTagsPageState extends State<ViewTagsPage> {
  bool _isLoading = true;
  String? _errorMessage;

  // Expandable sections state
  bool _usersExpanded = true;
  bool _designationExpanded = false;
  bool _departmentExpanded = false;
  bool _verticalsExpanded = false;

  // Data from API
  Map<String, dynamic> _users = {};
  List<dynamic> _designations = [];
  List<dynamic> _departments = [];
  List<dynamic> _verticals = [];

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final ticketService = TicketService();
    final result = await ticketService.getTicketTags(widget.ticketCode);

    if (result['success'] == true) {
      setState(() {
        // Fix type casting - convert dynamic Map to Map<String, dynamic>
        final usersData = result['users'];
        if (usersData != null && usersData is Map) {
          _users = Map<String, dynamic>.from(
            usersData.map((key, value) => MapEntry(
                  key.toString(),
                  value is Map ? Map<String, dynamic>.from(value) : value,
                )),
          );
        } else {
          _users = {};
        }

        _designations = result['designations'] ?? [];
        _departments = result['departments'] ?? [];
        _verticals = result['verticals'] ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        // Don't show error for "No tags found" - just show empty state
        _users = {};
        _designations = [];
        _departments = [];
        _verticals = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER
          Container(
            height: 44,
            width: double.infinity,
            color: primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                // Back button (simulating implicit leading behavior + custom look)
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
                    'Tagged List',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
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
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadTags,
              color: primaryColor,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? _buildErrorView()
                      : _buildTagsContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 100),
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadTags,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTagsContent() {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Users Section
        _buildExpandableSection(
          title: 'Users',
          isExpanded: _usersExpanded,
          onToggle: () => setState(() => _usersExpanded = !_usersExpanded),
          child: _buildUsersList(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 12),

        // Designation Section
        _buildExpandableSection(
          title: 'Designation',
          isExpanded: _designationExpanded,
          onToggle: () =>
              setState(() => _designationExpanded = !_designationExpanded),
          child: _buildDesignationList(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 12),

        // Department Section
        _buildExpandableSection(
          title: 'Department',
          isExpanded: _departmentExpanded,
          onToggle: () =>
              setState(() => _departmentExpanded = !_departmentExpanded),
          child: _buildDepartmentList(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 12),

        // Verticals Section
        _buildExpandableSection(
          title: 'Verticals',
          isExpanded: _verticalsExpanded,
          onToggle: () =>
              setState(() => _verticalsExpanded = !_verticalsExpanded),
          child: _buildVerticalsList(),
          primaryColor: primaryColor,
        ),
      ],
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget child,
    required Color primaryColor,
  }) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(8),
                  topRight: const Radius.circular(8),
                  bottomLeft:
                      isExpanded ? Radius.zero : const Radius.circular(8),
                  bottomRight:
                      isExpanded ? Radius.zero : const Radius.circular(8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
          // Content
          if (isExpanded) child,
        ],
      ),
    );
  }

  Widget _buildUsersList() {
    final theme = Theme.of(context);
    if (_users.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No users tagged',
          style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 14),
        ),
      );
    }

    return Column(
      children: _users.entries.map((entry) {
        final user = entry.value as Map<String, dynamic>;
        final username = user['username'] ?? 'Unknown User';
        final comment = user['comment'] ?? '';
        final code = user['code'] ?? '';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (comment.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        comment,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
                onPressed: () {
                  // TODO: Implement delete tag functionality
                  _showDeleteConfirmation(username, code);
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDesignationList() {
    final theme = Theme.of(context);
    if (_designations.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No designations tagged',
          style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 14),
        ),
      );
    }

    return Column(
      children: _designations.map((designation) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  designation.toString(),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
                onPressed: () {
                  // TODO: Implement delete designation
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDepartmentList() {
    final theme = Theme.of(context);
    if (_departments.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No departments tagged',
          style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 14),
        ),
      );
    }

    return Column(
      children: _departments.map((department) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  department.toString(),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
                onPressed: () {
                  // TODO: Implement delete department
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildVerticalsList() {
    final theme = Theme.of(context);
    if (_verticals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No verticals tagged',
          style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 14),
        ),
      );
    }

    return Column(
      children: _verticals.map((vertical) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  vertical.toString(),
                  style: const TextStyle(fontSize: 15),
                ),
              ),
              IconButton(
                icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
                onPressed: () {
                  // TODO: Implement delete vertical
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showDeleteConfirmation(String username, String code) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Tag'),
        content:
            Text('Are you sure you want to remove $username from this ticket?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement delete API call
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Delete functionality coming soon')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
