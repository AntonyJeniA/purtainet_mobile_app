import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_leads_provider.dart';

class SalesLeadsFilterBar extends StatefulWidget {
  final VoidCallback onRefresh;

  const SalesLeadsFilterBar({super.key, required this.onRefresh});

  @override
  State<SalesLeadsFilterBar> createState() => _SalesLeadsFilterBarState();
}

class _SalesLeadsFilterBarState extends State<SalesLeadsFilterBar> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final TextEditingController _menuSearchController = TextEditingController();

  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Slno': true,
    'Code': true,
    'Ind Bus': true,
    'Lead Source': true,
    'Company Name': true,
    'Company Type': true,
    'Contact Person': true,
    'Email Id': true,
    'Contact No': true,
    'Designation': true,
    'Location': true,
    'Weblink': true,
    'Mail Sent': true,
    'Remarks': true,
    'Created By': true,
    'Created At': true,
    'Updated By': true,
    'Updated At': true,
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
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          CompositedTransformFollower(
            link: _layerLink,
            offset: const Offset(0, 36),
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
                          hintStyle: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: theme.colorScheme.outline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
                                  title: Text(key, style: const TextStyle(fontSize: 12)),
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
                                    _overlayEntry?.markNeedsBuild();
                                  },
                                  dense: true,
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  controlAffinity: ListTileControlAffinity.leading,
                                  activeColor: theme.primaryColor,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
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
    final provider = context.watch<SalesLeadsProvider>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          // Filter Menu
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

          // Search Bar
          // Search Bar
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
                  // Dropdown (PopupMenuButton style)
                  PopupMenuButton<String>(
                    tooltip: 'Select Column',
                    onSelected: (String newValue) {
                      provider.setSearchColumn(newValue);
                    },
                    itemBuilder: (BuildContext context) {
                      return provider.searchColumns.keys.map((String value) {
                        return PopupMenuItem<String>(
                          value: value,
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                          child: Text(value, style: const TextStyle(fontSize: 12)),
                        );
                      }).toList();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      color: Colors.transparent, 
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                             provider.searchColumns.entries.firstWhere((e) => e.value == provider.searchColumn, orElse: () => const MapEntry('Company Name', '')).key,
                             style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.hintColor),
                        ],
                      ),
                    ),
                  ),
                  
                  Container(width: 1, height: 20, color: theme.colorScheme.outline.withOpacity(0.2)),

                  Expanded(
                    child: TextField(
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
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

          // Status Dropdown
          _buildExistingRemovedDropdown(theme, provider),
        ],
      ),
    );
  }

  Widget _buildExistingRemovedDropdown(ThemeData theme, SalesLeadsProvider provider) {
    String label = 'Existing';
    if (provider.isDeleted == 'yes') label = 'Removed';
    if (provider.isDeleted == 'all') label = 'All';

    return PopupMenuButton<String>(
      tooltip: 'Filter Status',
      onSelected: (val) {
        provider.setIsDeleted(val);
      },
      itemBuilder: (context) => [
        _buildPopupItem(theme, 'no', 'Existing', provider.isDeleted == 'no'),
        _buildPopupItem(theme, 'yes', 'Removed', provider.isDeleted == 'yes'),
        _buildPopupItem(theme, 'all', 'All', provider.isDeleted == 'all'),
      ],
      offset: const Offset(0, 40),
      child: Container(
         height: 36,
         padding: const EdgeInsets.symmetric(horizontal: 12),
         decoration: BoxDecoration(
           color: theme.colorScheme.primaryContainer.withOpacity(0.2),
           borderRadius: BorderRadius.circular(4),
           border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
         ),
         child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
               Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold)),
               const SizedBox(width: 4),
               Icon(Icons.expand_more_rounded, size: 14, color: theme.hintColor),
            ]
         )
      ),
    );
  }

  PopupMenuItem<String> _buildPopupItem(ThemeData theme, String value, String label, bool isSelected) {
    return PopupMenuItem<String>(
      value: value,
      padding: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: isSelected ? theme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

}
