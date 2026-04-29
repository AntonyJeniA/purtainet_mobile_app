
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/contact_provider.dart';

class ContactFilterBar extends StatefulWidget {
  final VoidCallback onRefresh;

  const ContactFilterBar({
    super.key,
    required this.onRefresh,
  });

  @override
  State<ContactFilterBar> createState() => _ContactFilterBarState();
}

class _ContactFilterBarState extends State<ContactFilterBar> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();
  Timer? _searchDebounce;

  final Map<String, bool> _columnFilters = {
    'Select All': false, // Changed from true to false
    'Code': false,
    'Slno': true,
    'Name': true,
    'Phone No': true,
    'Email': true,
    'Created By': true,
    'Created At': true,
    'Updated By': false,
    'Updated At': false,
    'Edit': true,
  };

  // Map Human Readable Name -> API Column Name
  final Map<String, String> _searchFieldMap = {
    'Code': 'code',
    'Slno': 'slno',
    'Name': 'username',
    'Phone No': 'phone_no',
    'Email': 'email',
    'Created By': 'created_by',
    'Created At': 'created_at',
    'Updated By': 'updated_by',
    'Updated At': 'updated_at',
    // 'Edit': '', // Not a searchable field
  };
  
  // Reverse Map for Dropdown display logic if needed or just use Keys
  String _getSearchFieldLabel(String apiKey) {
    return _searchFieldMap.entries.firstWhere((e) => e.value == apiKey, orElse: () => MapEntry('Name', 'username')).key;
  }

  @override
  void initState() {
    super.initState();
    final contactProvider = Provider.of<ContactProvider>(context, listen: false);
    _searchController.text = contactProvider.searchQuery;
  }

  @override
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();

  @override
  void dispose() {
    _searchController.dispose();
    _menuSearchController.dispose();
    _searchDebounce?.cancel();
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _toggleOverlay() {
    if (_overlayEntry != null) {
      _removeOverlay();
    } else {
      _overlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_overlayEntry!);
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
                constraints: const BoxConstraints(maxHeight: 400),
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
                        onChanged: (val) {
                          _overlayEntry?.markNeedsBuild();
                        },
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
                          fillColor: Colors.white,
                          filled: true,
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    Flexible(
                       child: StatefulBuilder(
                         builder: (context, setState) {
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
                                 title: Text(
                                   key,
                                   style: const TextStyle(fontSize: 12),
                                 ),
                                 value: _columnFilters[key],
                                 onChanged: (value) {
                                   setState(() {
                                      if (key == 'Select All') {
                                        _columnFilters.forEach((k, v) => _columnFilters[k] = value!);
                                      } else {
                                        _columnFilters[key] = value!;
                                        bool allSelected = _columnFilters.entries
                                            .where((e) => e.key != 'Select All')
                                            .every((e) => e.value);
                                        _columnFilters['Select All'] = allSelected;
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

  void _onSearchChanged(String val) {
    if (!mounted) return;
    _searchDebounce?.cancel();
    final provider = Provider.of<ContactProvider>(context, listen: false);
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
    final contactProvider = Provider.of<ContactProvider>(context);

    // Filter Bar Logic
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          // Row 1: Filters Menu -> Expanded Dropdown -> Toggle -> Paginator
          Row(
            children: [
              _buildFilterMenuButton(theme),
              const SizedBox(width: 8),
              Expanded(child: _buildTypeDropdown(theme, contactProvider)),
              const SizedBox(width: 8),
              _buildToggleSwitch(theme, contactProvider),
              const SizedBox(width: 8),
              _buildCompactPagination(theme, contactProvider),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 36,
            clipBehavior: Clip.antiAlias, // Ensures internal components respect parent radius
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
              borderRadius: BorderRadius.circular(4),
              color: Colors.white,
            ),
            child: Row(
              children: [
                // Attached Search Column Dropdown - No internal radius
                _buildSearchColumnDropdown(theme, contactProvider),
                
                // Vertical Divider for clear attachment
                Container(width: 1, color: theme.colorScheme.outline),

                // Text Field
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search here..',
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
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
          padding: const EdgeInsets.all(8),
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Icon(Icons.more_vert, size: 18, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildToggleSwitch(ThemeData theme, ContactProvider provider) {
    return Container(
      height: 36,
      width: 80, // Reduced width
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        children: [
          Expanded(child: _togglePart(theme, Icons.list, provider.isListView, () => provider.toggleView(true))),
          Expanded(child: _togglePart(theme, Icons.grid_view_rounded, !provider.isListView, () => provider.toggleView(false))),
        ],
      ),
    );
  }

  Widget _togglePart(ThemeData theme, IconData icon, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 32,
        decoration: BoxDecoration(
          color: active ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Icon(icon, size: 18, color: active ? Colors.white : Colors.grey[600]),
      ),
    );
  }

  Widget _buildCompactPagination(ThemeData theme, ContactProvider provider) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: provider.currentPage > 1 ? () {
            provider.setCurrentPage(provider.currentPage - 1);
            widget.onRefresh();
          } : null,
          child: Container(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.chevron_left, size: 20, color: provider.currentPage > 1 ? theme.primaryColor : Colors.grey[300]),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: theme.primaryColor, width: 1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text('${provider.currentPage}', style: TextStyle(fontSize: 12, color: theme.primaryColor, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: provider.currentPage < provider.totalPages ? () {
            provider.setCurrentPage(provider.currentPage + 1);
            widget.onRefresh();
          } : null,
          child: Container(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.chevron_right, size: 20, color: provider.currentPage < provider.totalPages ? theme.primaryColor : Colors.grey[300]),
          ),
        ),
      ],
    );
  }

  // Row 1 Dropdown: Existing / Removed / All
  Widget _buildTypeDropdown(ThemeData theme, ContactProvider provider) {
    return Container(
      // width: removed to allow flexible expansion
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9C4), 
        borderRadius: BorderRadius.circular(0),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButtonHideUnderline(
        child: ButtonTheme(
          alignedDropdown: true,
          child: DropdownButton<String>(
            isExpanded: true,
            value: provider.isDeleted,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
            icon: const Icon(Icons.keyboard_arrow_down, size: 18),
            padding: EdgeInsets.zero,
            items: [
              _buildDropdownItem(theme, 'no', 'Existing', provider.isDeleted),
              _buildDropdownItem(theme, 'yes', 'Removed', provider.isDeleted),
              _buildDropdownItem(theme, 'all', 'All', provider.isDeleted),
            ],
            onChanged: (val) {
              if (val != null) {
                provider.setIsDeleted(val);
                widget.onRefresh();
              }
            },
             selectedItemBuilder: (context) {
                return [
                  Align(alignment: Alignment.centerLeft, child: Text('Existing')),
                  Align(alignment: Alignment.centerLeft, child: Text('Removed')),
                  Align(alignment: Alignment.centerLeft, child: Text('All')),
                ];
             },
          ),
        ),
      ),
    );
  }

  DropdownMenuItem<String> _buildDropdownItem(ThemeData theme, String value, String label, String groupValue) {
    final isSelected = value == groupValue;
    return DropdownMenuItem<String>(
      value: value,
      child: Container(
        color: isSelected ? theme.primaryColor : const Color(0xFFE8F5E9), // Light Green for items
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchColumnDropdown(ThemeData theme, ContactProvider provider) {
      // Find current label
      String label = _getSearchFieldLabel(provider.searchField);
      
      return Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        color: const Color(0xFFFFF9C4), // Light Yellow header
        child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
                value: provider.searchField,
                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                style: const TextStyle(fontSize: 13, color: Colors.black87),
                onChanged: (val) {
                    if (val != null) {
                        provider.setSearchField(val);
                        if (provider.searchQuery.isNotEmpty) {
                            widget.onRefresh();
                        }
                    }
                },
                items: _searchFieldMap.entries.map((e) {
                    final isSelected = e.value == provider.searchField;
                    return DropdownMenuItem<String>(
                        value: e.value,
                        child: Container(
                            color: isSelected ? theme.primaryColor : const Color(0xFFE8F5E9),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                            width: 120, // ensure width
                            child: Text(e.key, style: TextStyle(color: isSelected ? Colors.white : Colors.black))
                        )
                    );
                }).toList(),
                selectedItemBuilder: (context) {
                    return _searchFieldMap.entries.map((e) {
                         return Center(child: Text(e.key));
                    }).toList();
                },
            ),
        )
      );
  }
}
