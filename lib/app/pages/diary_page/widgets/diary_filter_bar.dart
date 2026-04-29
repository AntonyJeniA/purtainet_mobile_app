import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../providers/diary_provider.dart';

class DiaryFilterBar extends StatefulWidget {
  final DateTime fromDate;
  final DateTime toDate;
  final Function(DateTime) onFromDateChanged;
  final Function(DateTime) onToDateChanged;
  final VoidCallback onRefresh;

  const DiaryFilterBar({
    super.key,
    required this.fromDate,
    required this.toDate,
    required this.onFromDateChanged,
    required this.onToDateChanged,
    required this.onRefresh,
  });

  @override
  State<DiaryFilterBar> createState() => _DiaryFilterBarState();
}

class _DiaryFilterBarState extends State<DiaryFilterBar> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();
  Timer? _searchDebounce;

  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Code': false,
    'Slno': true,
    'Id': false,
    'Subject': true,
    'My Tag': false,
    'Tagged Count': false,
    'Names Shared By': true,
    'Names Shared To': true,
    'My Tag Id': false,
    'Auth': false,
    'Created By': true,
    'Created At': true,
    'Updated By': false,
    'Updated At': false,
    'Edit': true,
  };

  @override
  void initState() {
    super.initState();
    final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
    _searchController.text = diaryProvider.searchKeyword;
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
          // Transparent dismissible background
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          // Helper to calculate position - aligning slightly below the button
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
                        controller: _menuSearchController,
                        onChanged: (val) {
                          // Force rebuild of overlay to filter list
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
                    // Filter options list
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
                                        // Update Select All state based on others
                                        bool allSelected = _columnFilters.entries
                                            .where((e) => e.key != 'Select All')
                                            .every((e) => e.value);
                                        _columnFilters['Select All'] = allSelected;
                                      }
                                   });
                                   // Also update parent widget slightly to reflect state change if needed? 
                                   // Actually Diary view doesn't use these yet, so local state is fine.
                                   // But if we want to persist, we should probably callback.
                                   // For now, keeping local state logic as requested.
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
    // CRITICAL: Capture provider before the timer to avoid context lookup error
    final provider = Provider.of<DiaryProvider>(context, listen: false);
    _searchDebounce = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        provider.setSearchKeyword(val);
        widget.onRefresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diaryProvider = Provider.of<DiaryProvider>(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Row(
            children: [
              _buildFilterMenuButton(theme),
              const SizedBox(width: 8),
              // EXTREMELY LONG SEARCH FIELD
              Expanded(
                flex: 12, 
                child: Container(
                  height: 36,
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      hintStyle: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      suffixIcon: Icon(Icons.search, color: theme.textTheme.bodySmall?.color, size: 18),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // VERY COMPACT PAGINATION
              _buildCompactPagination(theme, diaryProvider),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // EXACT TICKET VIEW DROPDOWN STYLE
              _buildTypeDropdown(theme, diaryProvider),
              const SizedBox(width: 6),
              // EXACT TICKET VIEW DATE STYLE
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: _buildTicketDatePicker(context, widget.fromDate, true)),
                    const SizedBox(width: 6),
                    Expanded(child: _buildTicketDatePicker(context, widget.toDate, false)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _buildToggleSwitch(theme, diaryProvider),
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
          // Unfocus any active input before opening overlay
          FocusManager.instance.primaryFocus?.unfocus();
          _toggleOverlay();
        },
        child: Container(
          padding: const EdgeInsets.all(8), // Padding 8 + Icon 18 = ~34px height, close to 36
          height: 36, // Enforce 36 height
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

  Widget _buildToggleSwitch(ThemeData theme, DiaryProvider provider) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      padding: EdgeInsets.zero, // Remove outer padding
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _togglePart(theme, Icons.list, provider.isListView, () => provider.toggleView("", true)),
          _togglePart(theme, Icons.grid_view_rounded, !provider.isListView, () => provider.toggleView("", false)),
        ],
      ),
    );
  }

  Widget _togglePart(ThemeData theme, IconData icon, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36, // Full height
        width: 36,
        decoration: BoxDecoration(
          color: active ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(6), // Keep radius logic inside
        ),
        child: Icon(icon, size: 20, color: active ? Colors.white : Colors.grey[600]), // Slightly larger icon
      ),
    );
  }

  Widget _buildCompactPagination(ThemeData theme, DiaryProvider provider) {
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), // Adjusted padding
          height: 28, // Fixed height for alignment
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: theme.primaryColor, width: 1),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text('${provider.currentPage}', style: TextStyle(fontSize: 11, color: theme.primaryColor, fontWeight: FontWeight.bold)),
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

  Widget _buildTypeDropdown(ThemeData theme, DiaryProvider provider) {
    return Container(
      width: 85, // Reduced fixed width further
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: PopupMenuButton<String>(
        onSelected: (val) {
          provider.setIsDeleted(val == 'existing' ? 'no' : 'yes');
          widget.onRefresh();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  provider.isDeleted == 'no' ? 'Existing' : 'Removed',
                  style: TextStyle(
                      fontSize: 12, // Slightly smaller font to fit
                      fontWeight: FontWeight.w500,
                      color: theme.textTheme.bodyMedium?.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18), // Slightly smaller icon
            ],
          ),
        ),
        itemBuilder: (context) => [
          PopupMenuItem(
             value: 'existing',
             child: Container(
               color: provider.isDeleted == 'no' ? theme.colorScheme.primary : theme.colorScheme.surface,
               padding: const EdgeInsets.all(8),
               child: Text('Existing', style: TextStyle( fontSize: 13, color: provider.isDeleted == 'no' ? Colors.white : theme.textTheme.bodyMedium?.color))
             )
          ),
          PopupMenuItem(
             value: 'removed', 
             child: Container(
               color: provider.isDeleted == 'yes' ? theme.colorScheme.primary : theme.colorScheme.surface,
               padding: const EdgeInsets.all(8),
               child: Text('Removed', style: TextStyle( fontSize: 13, color: provider.isDeleted == 'yes' ? Colors.white : theme.textTheme.bodyMedium?.color))
             )
          ),
        ],
      ),
    );
  }

  Widget _buildTicketDatePicker(BuildContext context, DateTime date, bool isStart) {
    final theme = Theme.of(context);
    final df = DateFormat('yyyy-MM-dd');
    
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          if (!mounted) return;
          if (isStart) widget.onFromDateChanged(picked);
          else widget.onToDateChanged(picked);
        }
      },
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
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), bottomLeft: Radius.circular(4)),
              ),
              child: const Icon(Icons.calendar_today, size: 16, color: Colors.white),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  df.format(date), 
                  style: TextStyle(
                      fontSize: 10,
                      color: theme.textTheme.bodyMedium?.color,
                      fontWeight: FontWeight.bold
                  ), 
                  overflow: TextOverflow.ellipsis
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
