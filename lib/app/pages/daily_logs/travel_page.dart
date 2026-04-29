import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/travel_provider.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'vehicles_page.dart';
import 'travel_rates_page.dart';

class TravelPage extends StatefulWidget {
  final String logCode;

  const TravelPage({
    Key? key,
    required this.logCode,
  }) : super(key: key);

  @override
  State<TravelPage> createState() => _TravelPageState();
}

class _TravelPageState extends State<TravelPage> {
  final TextEditingController _vehicleTypeController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();
  final TextEditingController _claimedDistanceController = TextEditingController();
  final TextEditingController _approvedDistanceController = TextEditingController();
  final TextEditingController _listSearchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();

  String? _selectedVehicleCode;
  String _currentView = 'list';
  String _filterType = 'Existing';
  String _searchByField = 'Slno';

  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Code': true,
    'Slno': true,
    'Vehicle Types Code': true,
    'Purpose': true,
    'Claimed Distance In Km': true,
    'Approved Distance In Km': true,
    'Travel Rate': true,
    'Amount': true,
    'Created By': true,
    'Created At': true,
    'Updated By': true,
    'Updated At': true,
    'Edit': true,
  };

  final List<String> _searchFields = [
    'Slno',
    'Code',
    'Vehicle Types Code',
    'Purpose',
    'Claimed Distance In Km',
    'Approved Distance In Km',
    'Travel Rate',
    'Amount',
    'Created By',
    'Created At',
    'Edit',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final provider = context.read<TravelProvider>();
    provider.loadVehicleTypes();
    final result = await provider.loadTravelList(widget.logCode);
    if (mounted) {
      if (result['success'] == false) {
        ToastHelper.showError(context, _getFriendlyErrorMessage(result['message']));
      }
    }
  }

  String _getFriendlyErrorMessage(String? msg) {
    if (msg == null || msg.isEmpty) return 'An unexpected error occurred';
    final lowerMsg = msg.toLowerCase();
    if (lowerMsg.contains('error : sql') || lowerMsg.contains('duplicate entry')) {
      return 'Server Database Error. Please contact support.';
    } else if (lowerMsg.contains('unable to getlists')) {
       return 'No records found for this log.';
    }
    return msg;
  }

  @override
  void dispose() {
    _vehicleTypeController.dispose();
    _purposeController.dispose();
    _claimedDistanceController.dispose();
    _approvedDistanceController.dispose();
    _listSearchController.dispose();
    _menuSearchController.dispose();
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
                                  setState(() {});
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
    final provider = context.watch<TravelProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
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
                Expanded(
                  child: Text(
                    'Travelling Details',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'feedback') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FeedbackPage()),
                      );
                    }
                  },
                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'feedback',
                      child: Text('Feedback'),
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

          // 2. FILTERS & SEARCH
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                Row(
                  children: [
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
                    Expanded(
                      child: _buildBaseDropdown(
                        theme: theme,
                        label: _filterType,
                        onSelected: (val) => setState(() => _filterType = val),
                        items: ['Existing', 'Removed', 'All'].map((e) => _buildPopupItem(theme, e, e, _filterType == e)).toList(),
                      ),
                    ),
                    const SizedBox(width: 8),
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
            child: provider.isLoading && provider.travelList.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- INPUT FORM ---
                          Container(
                             padding: const EdgeInsets.all(12),
                             decoration: BoxDecoration(
                               color: Colors.white,
                               border: Border.all(color: Colors.grey.shade300),
                               borderRadius: BorderRadius.circular(4),
                             ),
                             child: Column(
                               crossAxisAlignment: CrossAxisAlignment.start,
                               children: [
                                 _buildLabel('Vehicle Type *'),
                                 _buildSearchableField(
                                   value: _vehicleTypeController.text.isEmpty ? 'Select Vehicle Type' : _vehicleTypeController.text,
                                   isPlaceholder: _vehicleTypeController.text.isEmpty,
                                   onTap: () => _showVehicleSearchDialog(provider),
                                   theme: theme,
                                 ),
                                 const SizedBox(height: 16),
                                 _buildLabel('Purpose'),
                               _buildTextField(
                                 controller: _purposeController,
                                 hint: 'Enter purpose',
                                 theme: theme,
                                 maxLines: 3,
                                 showIcon: false,
                               ),
                                 const SizedBox(height: 16),
                                 _buildLabel('Claimed Distance ( kms )'),
                                 _buildTextField(
                                   controller: _claimedDistanceController,
                                   hint: 'Enter Claimed Distance',
                                   theme: theme,
                                 ),
                                 const SizedBox(height: 16),
                                 _buildLabel('Approved Distance ( kms )'),
                                 _buildTextField(
                                   controller: _approvedDistanceController,
                                   hint: 'Enter Approved Distance',
                                   theme: theme,
                                 ),
                               ],
                             ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // --- LIST CONTENT ---
                          const Text('Travelling Details:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          provider.travelList.isEmpty 
                              ? Container(
                                  height: 100,
                                  alignment: Alignment.center,
                                  child: const Text("No records found", style: TextStyle(color: Colors.grey, fontSize: 13)),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: provider.travelList.length,
                                  itemBuilder: (context, index) {
                                    final item = provider.travelList[index];
                                    return _buildTravelCard(item, theme);
                                  },
                                ),
                          const SizedBox(height: 60), 
                        ],
                      ),
                    ),
                  ),
                ),
          ),
        ],
      ),
      /*floatingActionButton: FloatingActionButton(
        onPressed: _onSave,
        backgroundColor: theme.primaryColor,
        child: provider.isLoading
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.save, color: Colors.white),
      ),*/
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
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchableField({
    required String value, 
    required VoidCallback onTap,
    required ThemeData theme,
    bool isPlaceholder = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value, 
                        style: TextStyle(color: isPlaceholder ? Colors.grey : Colors.black87, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required ThemeData theme,
    int maxLines = 1,
    bool showIcon = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showIcon)
            Container(
              width: 44,
              height: maxLines > 1 ? null : 44,
              constraints: maxLines > 1 ? const BoxConstraints(minHeight: 80) : null,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTravelCard(Map<String, dynamic> item, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item['vehicle_type_name'] ?? 'Unknown Vehicle',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'view') _fillFields(item);
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'view', child: Text('View')),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCardRow('Purpose:', item['purpose'] ?? 'N/A'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: _buildCardRow('Claimed:', '${item['claimed_distance'] ?? '0'} kms')),
                    Expanded(child: _buildCardRow('Approved:', '${item['approved_distance'] ?? '0'} kms')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.bold)),
        const SizedBox(width: 4),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 12, color: Colors.black87), overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  void _fillFields(Map<String, dynamic> item) {
    setState(() {
      _selectedVehicleCode = item['vehicle_type_code'];
      _vehicleTypeController.text = item['vehicle_type_name'] ?? '';
      _purposeController.text = item['purpose'] ?? '';
      _claimedDistanceController.text = item['claimed_distance']?.toString() ?? '';
      _approvedDistanceController.text = item['approved_distance']?.toString() ?? '';
    });
  }

  void _onSave() async {
    if (_selectedVehicleCode == null) {
      ToastHelper.showError(context, 'Please select a vehicle type');
      return;
    }
    final provider = context.read<TravelProvider>();
    final result = await provider.saveTravel(
      dailyLogCode: widget.logCode,
      vehicleTypeCode: _selectedVehicleCode!,
      purpose: _purposeController.text,
      claimedDistance: _claimedDistanceController.text,
      approvedDistance: _approvedDistanceController.text,
    );
    if (mounted) {
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message']);
        _clearForm();
        provider.loadTravelList(widget.logCode);
      } else {
        ToastHelper.showError(context, result['message']);
      }
    }
  }

  void _clearForm() {
    setState(() {
      _selectedVehicleCode = null;
      _vehicleTypeController.clear();
      _purposeController.clear();
      _claimedDistanceController.clear();
      _approvedDistanceController.clear();
    });
  }

  void _showVehicleSearchDialog(TravelProvider provider) {
    showDialog(
      context: context,
      builder: (context) => _SearchableSelectionDialog(
        items: provider.vehicleTypes,
        labelKey: 'name',
        title: 'Select Vehicle Type',
      ),
    ).then((result) {
      if (result != null && result is Map) {
        setState(() {
          _vehicleTypeController.text = result['name'] ?? '';
          _selectedVehicleCode = result['code'] ?? '';
        });
      }
    });
  }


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
              Expanded(child: Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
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
        decoration: BoxDecoration(color: isSelected ? theme.primaryColor : Colors.transparent, borderRadius: BorderRadius.circular(4)),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}

class _SearchableSelectionDialog extends StatefulWidget {
  final List<dynamic> items;
  final String labelKey;
  final String title;

  const _SearchableSelectionDialog({Key? key, required this.items, required this.labelKey, required this.title}) : super(key: key);

  @override
  State<_SearchableSelectionDialog> createState() => _SearchableSelectionDialogState();
}

class _SearchableSelectionDialogState extends State<_SearchableSelectionDialog> {
  late List<dynamic> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredItems = List.from(widget.items);
  }

  void _filterItems(String query) {
    setState(() {
      _filteredItems = widget.items.where((item) {
        final label = (item[widget.labelKey] ?? '').toString().toLowerCase();
        return label.contains(query.toLowerCase());
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
       child: Column(
         mainAxisSize: MainAxisSize.min,
         children: [
           Container(
             padding: const EdgeInsets.all(16),
             decoration: BoxDecoration(color: theme.primaryColor, borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8))),
             child: Column(
               children: [
                 Row(
                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                   children: [
                     Text(widget.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                     IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white, size: 20)),
                   ],
                 ),
                 const SizedBox(height: 12),
                 TextField(
                   controller: _searchController,
                   onChanged: _filterItems,
                   decoration: InputDecoration(
                     hintText: 'Search here...',
                     fillColor: Colors.white,
                     filled: true,
                     prefixIcon: const Icon(Icons.search),
                     border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none),
                     isDense: true,
                   ),
                 ),
               ],
             ),
           ),
           Flexible(
             child: Container(
               constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
               child: ListView.builder(
                 shrinkWrap: true,
                 itemCount: _filteredItems.length,
                 itemBuilder: (context, index) {
                   final item = _filteredItems[index];
                   return ListTile(
                     title: Text(item[widget.labelKey] ?? '', style: const TextStyle(fontSize: 14)),
                     onTap: () => Navigator.pop(context, item),
                   );
                 },
               ),
             ),
           ),
         ],
       ),
    );
  }
}
