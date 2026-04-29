import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'feedback_page.dart';

class TagUsersDialog extends StatefulWidget {
  final String ticketCode;
  final String ticketTitle;
  final VoidCallback onTagged;

  const TagUsersDialog({
    super.key,
    required this.ticketCode,
    required this.ticketTitle,
    required this.onTagged,
  });

  @override
  State<TagUsersDialog> createState() => _TagUsersDialogState();
}

class _TagUsersDialogState extends State<TagUsersDialog> {
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  // Form data
  final TextEditingController _commentController = TextEditingController();

  // Dropdown data
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _departments = [];
  List<Map<String, dynamic>> _designations = [];
  List<Map<String, dynamic>> _verticals = [];

  // Selected values
  final List<Map<String, dynamic>> _selectedUsers = [];
  final List<Map<String, dynamic>> _selectedDepartments = [];
  final List<Map<String, dynamic>> _selectedDesignations = [];
  final List<Map<String, dynamic>> _selectedVerticals = [];

  // Expandable sections state
  bool _usersExpanded = true;
  bool _designationExpanded = true;
  bool _departmentExpanded = true;
  bool _verticalsExpanded = true;

  // Search field expand/collapse state for each section (start collapsed)
  bool _usersSearchExpanded = false;
  bool _designationSearchExpanded = false;
  bool _departmentSearchExpanded = false;
  bool _verticalsSearchExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final ticketService = TicketService();

    try {
      // Call all 4 APIs in parallel
      final results = await Future.wait([
        ticketService.getCurrentProjectUsers(),
        ticketService.getDepartments(),
        ticketService.getDesignations(),
        ticketService.getExpertVerticals(),
      ]);

      final usersResult = results[0];
      final departmentsResult = results[1];
      final designationsResult = results[2];
      final verticalsResult = results[3];
      
      if (!mounted) return;

      if (usersResult['success'] == true &&
          departmentsResult['success'] == true &&
          designationsResult['success'] == true &&
          verticalsResult['success'] == true) {
        setState(() {
          _users = List<Map<String, dynamic>>.from(usersResult['users'] ?? []);
          _departments = List<Map<String, dynamic>>.from(
              departmentsResult['departments'] ?? []);
          _designations = List<Map<String, dynamic>>.from(
              designationsResult['designations'] ?? []);
          _verticals = List<Map<String, dynamic>>.from(
              verticalsResult['verticals'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load data';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveTag() async {
    if (_selectedUsers.isEmpty &&
        _selectedDepartments.isEmpty &&
        _selectedDesignations.isEmpty &&
        _selectedVerticals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please select at least one user, department, designation, or vertical'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final ticketService = TicketService();
    final result = await ticketService.addTag(
      ticketCode: widget.ticketCode,
      comment: _commentController.text,
      users: _selectedUsers,
      designations: _selectedDesignations,
      departments: _selectedDepartments,
      verticals: _selectedVerticals,
    );

    setState(() => _isSaving = false);

    if (result['success'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Tagged successfully')),
        );
        widget.onTagged();
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to tag'),
            backgroundColor: Colors.red,
          ),
        );
      }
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
                    'Tag Users',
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
                          SizedBox(width: 10),
                          Text('Feedback', style: TextStyle(fontSize: 13)),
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
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorView()
                    : RefreshIndicator(
                        onRefresh: _loadInitialData,
                        child: _buildForm(primaryColor),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.red[300]),
          const SizedBox(height: 12),
          Text(_errorMessage!, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loadInitialData,
            child: const Text('Retry', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(Color primaryColor) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Ticket Details
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ticket Details: ${widget.ticketTitle}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Remarks',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _commentController,
                maxLines: 3,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Example: Complete this task',
                  hintStyle: const TextStyle(fontSize: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  contentPadding: const EdgeInsets.all(10),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Users Section
        _buildExpandableSection(
          title: 'Users',
          isExpanded: _usersExpanded,
          onToggle: () => setState(() => _usersExpanded = !_usersExpanded),
          child: _buildUsersSelector(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 10),

        // Designation Section
        _buildExpandableSection(
          title: 'Designation',
          isExpanded: _designationExpanded,
          onToggle: () =>
              setState(() => _designationExpanded = !_designationExpanded),
          child: _buildDesignationSelector(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 10),

        // Department Section
        _buildExpandableSection(
          title: 'Department',
          isExpanded: _departmentExpanded,
          onToggle: () =>
              setState(() => _departmentExpanded = !_departmentExpanded),
          child: _buildDepartmentSelector(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 10),

        // Verticals Section
        _buildExpandableSection(
          title: 'Verticals',
          isExpanded: _verticalsExpanded,
          onToggle: () =>
              setState(() => _verticalsExpanded = !_verticalsExpanded),
          child: _buildVerticalsSelector(),
          primaryColor: primaryColor,
        ),
        const SizedBox(height: 16),

        // Save Button - Small, Bottom Right
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ElevatedButton(
              onPressed: _isSaving ? null : _saveTag,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 12),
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
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(6),
                  topRight: const Radius.circular(6),
                  bottomLeft:
                      isExpanded ? Radius.zero : const Radius.circular(6),
                  bottomRight:
                      isExpanded ? Radius.zero : const Radius.circular(6),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) child,
        ],
      ),
    );
  }

  Widget _buildUsersSelector() {
    return _buildInlineSelector(
      items: _users,
      selectedItems: _selectedUsers,
      labelKey: 'name',
      idKey: 'uid',
      searchHint: 'Search users',
      onSelectionChanged: (selected) {
        setState(() {
          _selectedUsers.clear();
          _selectedUsers.addAll(selected);
        });
      },
      isExpanded: _usersSearchExpanded,
      onToggleExpand: () {
        setState(() {
          _usersSearchExpanded = !_usersSearchExpanded;
        });
      },
    );
  }

  Widget _buildDesignationSelector() {
    return _buildInlineSelector(
      items: _designations,
      selectedItems: _selectedDesignations,
      labelKey: 'name',
      idKey: 'code',
      searchHint: 'Search designations',
      onSelectionChanged: (selected) {
        setState(() {
          _selectedDesignations.clear();
          _selectedDesignations.addAll(selected);
        });
      },
      isExpanded: _designationSearchExpanded,
      onToggleExpand: () {
        setState(() {
          _designationSearchExpanded = !_designationSearchExpanded;
        });
      },
    );
  }

  Widget _buildDepartmentSelector() {
    return _buildInlineSelector(
      items: _departments,
      selectedItems: _selectedDepartments,
      labelKey: 'name',
      idKey: 'code',
      searchHint: 'Search departments',
      onSelectionChanged: (selected) {
        setState(() {
          _selectedDepartments.clear();
          _selectedDepartments.addAll(selected);
        });
      },
      isExpanded: _departmentSearchExpanded,
      onToggleExpand: () {
        setState(() {
          _departmentSearchExpanded = !_departmentSearchExpanded;
        });
      },
    );
  }

  Widget _buildVerticalsSelector() {
    return _buildInlineSelector(
      items: _verticals,
      selectedItems: _selectedVerticals,
      labelKey: 'name',
      idKey: 'code',
      searchHint: 'Search verticals',
      onSelectionChanged: (selected) {
        setState(() {
          _selectedVerticals.clear();
          _selectedVerticals.addAll(selected);
        });
      },
      isExpanded: _verticalsSearchExpanded,
      onToggleExpand: () {
        setState(() {
          _verticalsSearchExpanded = !_verticalsSearchExpanded;
        });
      },
    );
  }

  Widget _buildInlineSelector({
    required List<Map<String, dynamic>> items,
    required List<Map<String, dynamic>> selectedItems,
    required String labelKey,
    required String idKey,
    required String searchHint,
    required Function(List<Map<String, dynamic>>) onSelectionChanged,
    required bool isExpanded,
    required VoidCallback onToggleExpand,
  }) {
    return _InlineSelectorWidget(
      key: ValueKey(searchHint), // Unique key for each selector
      items: items,
      selectedItems: selectedItems,
      labelKey: labelKey,
      idKey: idKey,
      searchHint: searchHint,
      onSelectionChanged: onSelectionChanged,
      isExpanded: isExpanded,
      onToggleExpand: onToggleExpand,
    );
  }
}

// Inline Selector Widget with Search
class _InlineSelectorWidget extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> selectedItems;
  final String labelKey;
  final String idKey;
  final String searchHint;
  final Function(List<Map<String, dynamic>>) onSelectionChanged;
  final bool isExpanded;
  final VoidCallback onToggleExpand;

  const _InlineSelectorWidget({
    super.key,
    required this.items,
    required this.selectedItems,
    required this.labelKey,
    required this.idKey,
    required this.searchHint,
    required this.onSelectionChanged,
    required this.isExpanded,
    required this.onToggleExpand,
  });

  @override
  State<_InlineSelectorWidget> createState() => _InlineSelectorWidgetState();
}

class _InlineSelectorWidgetState extends State<_InlineSelectorWidget> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredItems = [];

  @override
  void initState() {
    super.initState();
    _filteredItems = widget.items;
    _searchController.addListener(_filterItems);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterItems() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredItems = widget.items;
      } else {
        _filteredItems = widget.items.where((item) {
          final label = (item[widget.labelKey] ?? '').toString().toLowerCase();
          return label.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Text(
            widget.searchHint.replaceAll('Search ', '').capitalize(),
            style: TextStyle(
              fontSize: 11,
              color: theme.textTheme.bodySmall?.color,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),

          // Selected Items as Chips (like reference image)
          if (widget.selectedItems.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.selectedItems.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item[widget.labelKey] ?? '',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 5),
                      InkWell(
                        onTap: () {
                          final newSelection = List<Map<String, dynamic>>.from(
                              widget.selectedItems);
                          newSelection.removeWhere(
                            (selected) =>
                                selected[widget.idKey] == item[widget.idKey],
                          );
                          widget.onSelectionChanged(newSelection);
                        },
                        child: Icon(
                          Icons.close,
                          size: 13,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          if (widget.selectedItems.isNotEmpty) const SizedBox(height: 8),

          // Search Field (primary purple color with expand icon)
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: Theme.of(context).primaryColor.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: widget.searchHint,
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onToggleExpand,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      widget.isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      color: Theme.of(context).primaryColor,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Suggestions Header and Items List (show only when expanded)
          if (widget.isExpanded) ...[
            // Suggestions Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Suggestions',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: theme.textTheme.bodyMedium?.color,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Items List
            if (_filteredItems.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'No items found',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredItems.length,
                itemBuilder: (context, index) {
                  final item = _filteredItems[index];
                  final itemId = item[widget.idKey];
                  final isSelected = widget.selectedItems.any(
                    (selected) => selected[widget.idKey] == itemId,
                  );

                  return CheckboxListTile(
                    dense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    title: Text(
                      item[widget.labelKey] ?? '',
                      style: const TextStyle(fontSize: 13),
                    ),
                    value: isSelected,
                    onChanged: (checked) {
                      final newSelection =
                          List<Map<String, dynamic>>.from(widget.selectedItems);
                      if (checked == true) {
                        newSelection.add(item);
                      } else {
                        newSelection.removeWhere(
                          (selected) => selected[widget.idKey] == itemId,
                        );
                      }
                      widget.onSelectionChanged(newSelection);
                    },
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

// Extension to capitalize first letter
extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
