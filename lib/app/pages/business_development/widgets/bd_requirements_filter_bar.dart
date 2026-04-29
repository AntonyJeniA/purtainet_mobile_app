import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/bd_requirements_provider.dart';

class BdRequirementsFilterBar extends StatefulWidget {
  final VoidCallback onRefresh;

  const BdRequirementsFilterBar({
    super.key,
    required this.onRefresh,
  });

  @override
  State<BdRequirementsFilterBar> createState() => _BdRequirementsFilterBarState();
}

class _BdRequirementsFilterBarState extends State<BdRequirementsFilterBar> {
  // Overlay & Menu Logic
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final TextEditingController _menuSearchController = TextEditingController();

  // Column Filters State (Matches Diary Logic 100%)
  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Date': true,
    'Project Name': true,
    'Key': true,
    'Billing Address': true,
    'Delivery Address': true,
    'Description': true,
    'Requirements': true,
    'Designs': true,
    'Added By': true,
    '% Completed': true,
    'Edit': true,
  };

  @override
  void dispose() {
    _menuSearchController.dispose();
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
          // Transparent Dismissible Background
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          // Dropdown Menu
          CompositedTransformFollower(
            link: _layerLink,
            offset: const Offset(0, 36), // Offset matching button height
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
                    // Menu Search Header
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
                    // Checkbox List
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
                                         // Update Select All Logic
                                         bool allSelected = _columnFilters.entries
                                             .where((e) => e.key != 'Select All')
                                             .every((e) => e.value);
                                         _columnFilters['Select All'] = allSelected;
                                       }
                                    });
                                    _overlayEntry?.markNeedsBuild();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<BdRequirementsProvider>();
    final purpleColor = const Color(0xFF2C1B4E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          // 1. Filter Button (Overlay Trigger)
          CompositedTransformTarget(
            link: _layerLink,
            child: InkWell(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                _toggleOverlay();
              },
              child: Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.more_vert, size: 18, color: Colors.white), 
              ),
            ),
          ),
          
          const SizedBox(width: 4),

          // 2. Search Bar with Prefix Dropdown (Yellow)
          Expanded(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: theme.colorScheme.outline.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  // Prefix Dropdown (Yellowish BG)
                  Container(
                    width: 100,
                    color: const Color(0xFFFFF9C4), // Light Yellow
                    padding: const EdgeInsets.only(left: 8),
                    alignment: Alignment.centerLeft,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        // Mapping Provider Keys (API Search Scope)
                        value: provider.filterColumns.keys.contains(provider.filterColumns.entries.firstWhere((e) => e.value == provider.searchColumn, orElse: () => MapEntry('Project', '')).key) 
                            ? provider.filterColumns.entries.firstWhere((e) => e.value == provider.searchColumn, orElse: () => MapEntry('Project', '')).key
                            : provider.filterColumns.keys.first,
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.black87, size: 20),
                        style: const TextStyle(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.w500),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            provider.setSearchColumn(newValue);
                          }
                        },
                        items: provider.filterColumns.keys.map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  
                  // Divider
                  Container(width: 1, color: theme.colorScheme.outline.withOpacity(0.5)),

                  // Search Field
                  Expanded(
                    child: TextField(
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                        isDense: true,
                        suffixIcon: Icon(Icons.search, size: 20, color: theme.hintColor),
                      ),
                      onChanged: (value) => provider.setSearchKey(value),
                      onSubmitted: (_) => widget.onRefresh(),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 4),

          // 3. Pagination (Dairy Style)
          _buildDairyStylePagination(theme, provider),
        ],
      ),
    );
  }

  Widget _buildDairyStylePagination(ThemeData theme, BdRequirementsProvider provider) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: provider.currentPage > 1 ? provider.goToPreviousPage : null,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.chevron_left, size: 20, color: provider.currentPage > 1 ? theme.primaryColor : Colors.grey[300]),
          ),
        ),
        const SizedBox(width: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          height: 26,
          constraints: const BoxConstraints(minWidth: 24),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: theme.primaryColor, width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
             '${provider.currentPage}', 
             style: TextStyle(fontSize: 11, color: theme.primaryColor, fontWeight: FontWeight.bold)
          ),
        ),
        const SizedBox(width: 2),
        InkWell(
          onTap: provider.currentPage < provider.totalPages ? provider.goToNextPage : null,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.chevron_right, size: 20, color: provider.currentPage < provider.totalPages ? theme.primaryColor : Colors.grey[300]),
          ),
        ),
      ],
    );
  }
}
