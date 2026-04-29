import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_analysis_provider.dart';

class SalesAnalysisFilterBar extends StatefulWidget {
  final VoidCallback onRefresh;

  const SalesAnalysisFilterBar({
    super.key,
    required this.onRefresh,
  });

  @override
  State<SalesAnalysisFilterBar> createState() => _SalesAnalysisFilterBarState();
}

class _SalesAnalysisFilterBarState extends State<SalesAnalysisFilterBar> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();
  Timer? _searchDebounce;
  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<SalesAnalysisProvider>(context, listen: false);
    _searchController.text = provider.searchKey;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _menuSearchController.dispose();
    _searchDebounce?.cancel();
    _removeOverlay();
    _removeSearchFieldOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _removeSearchFieldOverlay() {
    _searchFieldOverlayEntry?.remove();
    _searchFieldOverlayEntry = null;
  }

  void _toggleOverlay() {
    _removeSearchFieldOverlay();
    if (_overlayEntry != null) {
      _removeOverlay();
    } else {
      _overlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_overlayEntry!);
    }
  }

  void _toggleSearchFieldOverlay() {
    _removeOverlay();
    if (_searchFieldOverlayEntry != null) {
      _removeSearchFieldOverlay();
    } else {
      _searchFieldOverlayEntry = _createSearchFieldOverlayEntry();
      Overlay.of(context).insert(_searchFieldOverlayEntry!);
    }
  }

  OverlayEntry _createOverlayEntry() {
    final theme = Theme.of(context);
    final provider = Provider.of<SalesAnalysisProvider>(context, listen: false);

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
                width: 200, // Reduced width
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
                        onChanged: (val) => _overlayEntry?.markNeedsBuild(),
                        decoration: InputDecoration(
                          hintText: 'Search columns...',
                          hintStyle: TextStyle(fontSize: 10, color: theme.textTheme.bodySmall?.color),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(4),
                            borderSide: BorderSide(color: theme.colorScheme.outline),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          isDense: true,
                          fillColor: Colors.white,
                          filled: true,
                        ),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    Flexible(
                      child: StatefulBuilder(
                        builder: (context, setOverlayState) {
                           final filters = provider.filters;
                           final filteredKeys = filters.keys.where((key) {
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
                                title: Text(key, style: const TextStyle(fontSize: 11)),
                                value: filters[key],
                                onChanged: (val) {
                                  if (val != null) {
                                      provider.setFilter(key, val);
                                      setOverlayState(() {});
                                  }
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

  OverlayEntry _createSearchFieldOverlayEntry() {
    final theme = Theme.of(context);
    final provider = Provider.of<SalesAnalysisProvider>(context, listen: false);
    
    // Map Display Name -> API Parameter Value
    final Map<String, String> fields = {
      'Date': 'date',
      'Ledger Address': 'ledger_address_name',
      'Delivery Address': 'delivery_address_name',
      'Contact Name': 'ledger_contact_name',
      'Worktype': 'major_worktype',
      'Created By': 'created_by',
      'Updated By': 'updated_by',
    };

    return OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeSearchFieldOverlay,
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),
          CompositedTransformFollower(
            link: _searchFieldLink,
            offset: const Offset(0, 36),
            showWhenUnlinked: false,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 180, // Reduced width
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: fields.entries.map((e) {
                    final isSelected = provider.columnValue == e.value;
                    return InkWell(
                      onTap: () {
                         provider.setSearchField(e.value);
                         if (provider.searchKey.isNotEmpty) {
                            provider.fetchLogs(refresh: true);
                         }
                        _removeSearchFieldOverlay();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        color: isSelected ? theme.primaryColor.withOpacity(0.1) : Colors.transparent,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                e.key,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? theme.primaryColor : theme.textTheme.bodyMedium?.color,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check, size: 14, color: theme.primaryColor),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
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
    final provider = Provider.of<SalesAnalysisProvider>(context, listen: false);
    _searchDebounce = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        provider.setSearchKey(val);
        provider.fetchLogs(refresh: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<SalesAnalysisProvider>(context);

    // Determines the label to show in the search box
    String searchLabel = "Ledger Address";
    final Map<String, String> fieldsReverse = {
      'date': 'Date',
      'ledger_address_name': 'Ledger Address',
      'delivery_address_name': 'Delivery Address',
      'ledger_contact_name': 'Contact Name',
      'major_worktype': 'Worktype',
      'created_by': 'Created By',
      'updated_by': 'Updated By',
    };
    if (fieldsReverse.containsKey(provider.columnValue)) {
      searchLabel = fieldsReverse[provider.columnValue]!;
    } else if (provider.columnValue == "Ledger Address") {
       // Fallback/Default check
       searchLabel = "Ledger Address";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildFilterMenuButton(theme),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSearchBar(theme, searchLabel),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStatusDropdown(theme)),
              const SizedBox(width: 8),
              Expanded(child: _buildOutlinedButton(theme, "Plan")),
              const SizedBox(width: 8),
              Expanded(child: _buildOutlinedButton(theme, "Status")),
               const SizedBox(width: 8),
              Expanded(child: _buildRecordsShowingInput(theme)),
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
          FocusManager.instance.primaryFocus?.unfocus();
          _toggleOverlay();
        },
        child: Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Icon(Icons.tune_rounded, size: 20, color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme, String label) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          CompositedTransformTarget(
            link: _searchFieldLink,
            child: InkWell(
              onTap: _toggleSearchFieldOverlay,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                 constraints: const BoxConstraints(maxWidth: 140),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                        child: Text(
                            label,
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                        ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.hintColor),
                  ],
                ),
              ),
            ),
          ),
          VerticalDivider(width: 1, color: theme.colorScheme.outline.withOpacity(0.2), indent: 8, endIndent: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search sales...',
                hintStyle: TextStyle(fontSize: 11, color: theme.hintColor),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                suffixIcon: Icon(Icons.search_rounded, color: theme.primaryColor, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutlinedButton(ThemeData theme, String label) {
    return Container(
      height: 36, // Match height of row
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.settings, size: 14, color: theme.primaryColor),
        ],
      ),
    );
  }

  Widget _buildStatusDropdown(ThemeData theme) {
    return Container(
         height: 36, // Match height
         padding: const EdgeInsets.symmetric(horizontal: 8),
         decoration: BoxDecoration(
           color: theme.colorScheme.primaryContainer.withOpacity(0.2),
           borderRadius: BorderRadius.circular(4),
           border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
         ),
         child: Row(
           mainAxisAlignment: MainAxisAlignment.spaceBetween,
           children: [
             Expanded(
                child: Text(
                  "Status",
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black),
                  overflow: TextOverflow.ellipsis,
                ),
             ),
             const SizedBox(width: 4),
             Icon(Icons.arrow_drop_down, size: 16, color: theme.primaryColor),
           ],
         ),
    );
  }

  Widget _buildRecordsShowingInput(ThemeData theme) {
    final provider = Provider.of<SalesAnalysisProvider>(context, listen: false);
    return Container(
      height: 36, // Match height
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
         color: theme.colorScheme.primaryContainer.withOpacity(0.2),
         borderRadius: BorderRadius.circular(4),
         border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: TextField(
        controller: TextEditingController(text: provider.recordsShowing.toString())
          ..selection = TextSelection.fromPosition(TextPosition(offset: provider.recordsShowing.toString().length)),
        keyboardType: TextInputType.number,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black),
         decoration: const InputDecoration(
           border: InputBorder.none,
           isDense: true,
           contentPadding: EdgeInsets.symmetric(vertical: 8),
         ),
         onSubmitted: (val) {
           final newVal = int.tryParse(val);
           if (newVal != null && newVal > 0) {
             provider.setRecordsShowing(newVal);
             widget.onRefresh();
           }
         },
         textAlign: TextAlign.center,
      ),
    );
  }
}
