import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/additional_log_provider.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart'; // Import ToastHelper
import 'dart:async'; // For timer

class AdditionalLogPage extends StatefulWidget {
  final String logCode;

  const AdditionalLogPage({
    Key? key,
    required this.logCode,
  }) : super(key: key);

  @override
  State<AdditionalLogPage> createState() => _AdditionalLogPageState();
}

class _AdditionalLogPageState extends State<AdditionalLogPage> {
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _listSearchController = TextEditingController(); // For the list search
  final TextEditingController _menuSearchController = TextEditingController(); // For the filter menu search

  // Data Selectors
  String _selectedContractorName = '';
  String _selectedContractorCode = '';

  // Filter State matches DailyLogsFilterBar
  final LayerLink _layerLink = LayerLink(); // For Filter Menu
  final LayerLink _searchFieldLink = LayerLink(); // For Search Prefix
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;
  Timer? _searchDebounce;

  // View State
  String _currentView = 'list';
  String _filterType = 'Existing'; // Existing, Removed, All
  String _searchByField = 'Code'; // Prefix

  final Map<String, bool> _columnFilters = {
    'Select All': false,
    'Code': true,
    'Slno': true,
    'Project Contractor Name': true,
    'Project Contractor Code': true,
    'Remarks': true,
    'Created By': false,
    'Created At': false,
    'Updated By': false,
    'Updated At': false,
    'Edit': false,
  };

  final List<String> _searchFields = [
    'Code', 'Slno', 'Contractor Name', 'Contractor Code', 'Remarks'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdditionalLogProvider>().loadAdditionalLogs(widget.logCode);
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _listSearchController.dispose();
    _menuSearchController.dispose();
    _searchDebounce?.cancel();
    _removeOverlay();
    _removeSearchFieldOverlay();
    super.dispose();
  }

  // --- OVERLAY LOGIC ---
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
                        onChanged: (val) => _overlayEntry?.markNeedsBuild(),
                        decoration: InputDecoration(
                          hintText: 'Search here...',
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
                                title: Text(key, style: const TextStyle(fontSize: 11)),
                                value: _columnFilters[key],
                                onChanged: (val) {
                                  setOverlayState(() {
                                    if (key == 'Select All') {
                                      _columnFilters.forEach((k, v) => _columnFilters[k] = val!);
                                    } else {
                                      _columnFilters[key] = val!;
                                      _columnFilters['Select All'] = _columnFilters.entries
                                          .where((e) => e.key != 'Select All')
                                          .every((e) => e.value);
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

  OverlayEntry _createSearchFieldOverlayEntry() {
    final theme = Theme.of(context);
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
                width: 150,
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: _searchFields.map((e) {
                    final isSelected = _searchByField == e;
                    return InkWell(
                      onTap: () {
                        setState(() => _searchByField = e);
                        _removeSearchFieldOverlay();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        color: isSelected ? theme.primaryColor : Colors.transparent,
                        child: Text(
                          e,
                          style: TextStyle(
                            fontSize: 11,
                            color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                          ),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AdditionalLogProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          if (_selectedContractorCode.isEmpty) {
            ToastHelper.showError(context, 'Please select a contractor');
            return;
          }
          if (_remarksController.text.isEmpty) {
            ToastHelper.showError(context, 'Please enter remarks');
            return;
          }

          final errorMsg = await provider.saveAdditionalLog(
            contractorName: _selectedContractorName,
            contractorCode: _selectedContractorCode,
            remarks: _remarksController.text,
            dailyLogCode: widget.logCode,
          );

          if (!mounted) return;

          if (errorMsg == null) {
            ToastHelper.showSuccess(context, 'Saved successfully');
            setState(() {
              _selectedContractorName = '';
              _selectedContractorCode = '';
              _remarksController.clear();
            });
          } else {
            ToastHelper.showError(context, errorMsg);
          }
        },
        backgroundColor: theme.primaryColor,
        child: const Icon(Icons.save, color: Colors.white),
      ),
      body: Column(
        children: [
          // 1. HEADER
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
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Dailylog Additional Details',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
                    tooltip: 'Options',
                    onSelected: (value) {
                      if (value == 'feedback') {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const FeedbackPage()));
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'feedback', child: Row(children: [Icon(Icons.feedback_outlined, size: 18), SizedBox(width: 8), Text('Feedback')])),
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

          // 2. FILTERS & SEARCH
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                // Line 1: Filter Icon - Existing Dropdown - List/Grid Toggle
                Row(
                  children: [
                    // Filter Icon (Menu)
                    CompositedTransformTarget(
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
                    ),
                    
                    const SizedBox(width: 8),
                    
                    // Existing/Removed Dropdown
                    Expanded(
                      child: _buildBaseDropdown(
                        theme: theme,
                        label: _filterType,
                        onSelected: (val) => setState(() => _filterType = val),
                        items: ['Existing', 'Removed', 'All'].map((e) => _buildPopupItem(theme, e, e, _filterType == e)).toList(),
                      ),
                    ),
                    
                    const SizedBox(width: 8),
                    
                    // View Toggle (List/Grid)
                    Container(
                       height: 36,
                       padding: const EdgeInsets.all(4),
                       decoration: BoxDecoration(
                         color: theme.colorScheme.primaryContainer.withOpacity(0.2),
                         borderRadius: BorderRadius.circular(4),
                         border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
                       ),
                       child: Row(
                         children: [
                           InkWell(
                             onTap: () => setState(() => _currentView = 'list'),
                             child: Container(
                               padding: const EdgeInsets.symmetric(horizontal: 10),
                               decoration: BoxDecoration(
                                 color: _currentView == 'list' ? theme.primaryColor : Colors.transparent,
                                 borderRadius: BorderRadius.circular(4),
                               ),
                               alignment: Alignment.center,
                               child: Icon(Icons.list, size: 18, color: _currentView == 'list' ? Colors.white : theme.hintColor),
                             ),
                           ),
                           const SizedBox(width: 4),
                           InkWell(
                             onTap: () => setState(() => _currentView = 'grid'),
                             child: Container(
                               padding: const EdgeInsets.symmetric(horizontal: 10),
                               decoration: BoxDecoration(
                                 color: _currentView == 'grid' ? theme.primaryColor : Colors.transparent,
                                 borderRadius: BorderRadius.circular(4),
                               ),
                               alignment: Alignment.center,
                               child: Icon(Icons.grid_view, size: 18, color: _currentView == 'grid' ? Colors.white : theme.hintColor),
                             ),
                           ),
                         ],
                       ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 10),

                // Line 2: Search Bar (Prefix + Input Merged)
                Container(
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
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _searchByField,
                                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                                Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: theme.hintColor),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(width: 1, color: theme.colorScheme.outline.withOpacity(0.2), indent: 8, endIndent: 8),
                      Expanded(
                        child: TextField(
                          controller: _listSearchController,
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Search actions...',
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
                ),
              ],
            ),
          ),
          
          Expanded(
            child: provider.isLoading && provider.additionalLogs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- INPUT FORM (No Divider) ---
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Contractor Details *'),
                              _buildSearchableField(
                                value: _selectedContractorName.isEmpty 
                                    ? 'Search and Select Contractor' 
                                    : _selectedContractorName,
                                isPlaceholder: _selectedContractorName.isEmpty,
                                onTap: () => _showContractorSearchDialog(context.read<AdditionalLogProvider>()),
                                theme: theme,
                              ),
                              
                              const SizedBox(height: 16),
                              
                              _buildLabel('Remarks *'),
                              _buildTextArea(theme),
                            ],
                          ),

                        const SizedBox(height: 24),
                        
                        // --- LIST CONTENT ---
                        provider.additionalLogs.isEmpty 
                            ? Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: Text(
                                  provider.errorMessage.isNotEmpty ? provider.errorMessage : "No records found", 
                                  style: const TextStyle(color: Colors.grey)
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: provider.additionalLogs.length,
                                separatorBuilder: (ctx, i) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = provider.additionalLogs[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(item['name'] ?? item['Name'] ?? 'Unknown Contractor', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                                    subtitle: Text(item['remarks'] ?? item['Remarks'] ?? 'No remarks', style: const TextStyle(fontSize: 12)),
                                    trailing: Text(item['date'] ?? '', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                  );
                                },
                              ),
                        
                        const SizedBox(height: 60), 
                      ],
                    ),
                  ),
                ),
          ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---
  
  Widget _buildBaseDropdown({
    required ThemeData theme,
    required String label,
    required Function(String) onSelected,
    required List<PopupMenuEntry<String>> items,
  }) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
      ),
      child: PopupMenuButton<String>(
        onSelected: onSelected,
        offset: const Offset(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.expand_more_rounded, size: 14, color: theme.hintColor),
            ],
          ),
        ),
        itemBuilder: (context) => items,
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

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          text: text.replaceAll('*', ''),
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          children: [
            if (text.contains('*'))
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchableField({
    required String value, 
    required bool isPlaceholder,
    required VoidCallback onTap,
    required ThemeData theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        child: Row(
          children: [
            // Left Icon Box
            Container(
              width: 40,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
            ),
            // Center Text Area
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.white,
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  value,
                  style: TextStyle(
                    color: isPlaceholder ? Colors.grey : Colors.black87, 
                    fontSize: 13
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
            // Right Search Box
            Container(
              width: 40,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.search, color: Colors.white, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextArea(ThemeData theme) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: _remarksController,
        maxLines: 4,
        decoration: const InputDecoration(
          border: InputBorder.none,
          hintText: 'Enter Remarks',
          hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
          contentPadding: EdgeInsets.all(12),
        ),
        style: const TextStyle(fontSize: 13, color: Colors.black87),
      ),
    );
  }

  void _showContractorSearchDialog(AdditionalLogProvider provider) {
    showDialog(
      context: context,
      builder: (context) => ChangeNotifierProvider.value(
        value: provider,
        child: const _ContractorSearchDialog(),
      ),
    ).then((result) {
      if (result != null && result is Map) {
        setState(() {
          _selectedContractorName = result['Name'] ?? result['MaintenanceName'] ?? '';
          _selectedContractorCode = result['code'] ?? '';
        });
      }
    });
  }
}

// Separate Search Dialog Widget
class _ContractorSearchDialog extends StatefulWidget {
  const _ContractorSearchDialog({Key? key}) : super(key: key);

  @override
  State<_ContractorSearchDialog> createState() => _ContractorSearchDialogState();
}

class _ContractorSearchDialogState extends State<_ContractorSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query, AdditionalLogProvider provider) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      provider.searchContractors(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdditionalLogProvider>();
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () {
                       provider.clearSearchResults();
                       Navigator.pop(context);
                    },
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (v) => _onSearchChanged(v, provider),
                  decoration: InputDecoration(
                    hintText: 'Search Contractor...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    fillColor: Colors.white,
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20, color: Colors.grey),
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: provider.isSearchingContractors
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    )
                  : provider.searchResults.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            startSearch(provider), 
                            style: const TextStyle(color: Colors.grey, fontSize: 13)
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: provider.searchResults.length,
                          separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                          itemBuilder: (context, index) {
                            final item = provider.searchResults[index];
                            return ListTile(
                              title: Text(item['MaintenanceName'] ?? item['Name'] ?? 'N/A', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              subtitle: Text(item['address'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                              onTap: () {
                                 Navigator.pop(context, item);
                                 provider.clearSearchResults();
                              },
                              dense: true,
                              visualDensity: VisualDensity.compact,
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  String startSearch(AdditionalLogProvider provider) {
     if (provider.searchResults.isEmpty && _searchController.text.length > 2) {
       return "No results found";
     }
     return "Start typing to search...";
  }
}
