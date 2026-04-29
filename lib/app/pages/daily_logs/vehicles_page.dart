import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/vehicles_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import '../tickets_page/feedback_page.dart';

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({Key? key}) : super(key: key);

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  final TextEditingController _vehicleNameController = TextEditingController();
  final TextEditingController _vehicleLogoController = TextEditingController();
  final TextEditingController _listSearchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();

  String _currentView = 'list';
  String _filterType = 'Existing';
  String _searchByField = 'Code';
  String? _selectedVehicleInfo;
  String? _selectedCode;

  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Code': true,
    'Slno': true,
    'Name': true,
    'Vehicle Logo': true,
    'Created By': true,
    'Created At': true,
    'Updated By': true,
    'Updated At': true,
    'Edit': true,
  };

  final List<String> _searchFields = [
    'Code',
    'Slno',
    'Name',
    'Vehicle Logo',
    'Created By',
    'Created At',
    'Updated By',
    'Updated At',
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
    final provider = context.read<VehiclesProvider>();
    final result = await provider.loadVehicles(
      isDeleted: _filterType == 'Existing' ? "0" : (_filterType == 'Removed' ? "1" : ""),
      keyword: _listSearchController.text,
      column: _searchByField.toLowerCase().replaceAll(' ', '_'),
    );
    if (mounted) {
      if (result['success'] == false) {
        ToastHelper.showError(context, result['message'] ?? 'Failed to load vehicles');
      }
    }
  }

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _vehicleLogoController.dispose();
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
    final provider = context.watch<VehiclesProvider>();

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
                    _selectedVehicleInfo != null 
                        ? 'Vehicles List   $_selectedVehicleInfo'
                        : 'Vehicles List',
                    style: const TextStyle(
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
                        onSelected: (val) {
                          setState(() => _filterType = val);
                          _loadData();
                        },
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
                          onSubmitted: (val) => _loadData(),
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            hintText: 'Search here...',
                            hintStyle: TextStyle(fontSize: 11, color: theme.hintColor),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            suffixIcon: InkWell(
                              onTap: _loadData,
                              child: Icon(Icons.search_rounded, color: theme.primaryColor, size: 18),
                            ),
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
            child: provider.isLoading && provider.vehicles.isEmpty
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
                                 const SizedBox(height: 16),
                                 _buildLabel('Vehicle Name *'),
                                 _buildTextField(
                                   controller: _vehicleNameController,
                                   hint: 'Enter vehicle Name',
                                   theme: theme,
                                 ),
                                 const SizedBox(height: 16),
                                 _buildLabel('Vehicle Logo *'),
                                 _buildTextField(
                                   controller: _vehicleLogoController,
                                   hint: 'Enter vehicle Name', // Matching image typo/placeholder
                                   theme: theme,
                                 ),
                                 const SizedBox(height: 12),
                                 // The image doesn't show a save button, but usually there is one. 
                                 // User said "remove save FAB" on travel page, maybe here too?
                                 // But how to save? In screenshot there is no save button in form.
                                 // Maybe it's auto-save or there's a button I can't see.
                                 // I'll add a simple TextButton if needed but for now I'll follow screenshot.
                               ],
                             ),
                          ),
                          
                          const SizedBox(height: 24),
                          
                          // --- LIST CONTENT ---
                          Row(
                            children: [
                              const Text('Vehicles List', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              const Spacer(),
                              Text('${provider.vehicles.length}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _currentView == 'list'
                              ? ListView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: provider.vehicles.length,
                                  itemBuilder: (context, index) {
                                    final item = provider.vehicles[index];
                                    return _buildVehicleCard(item, theme);
                                  },
                                )
                              : GridView.builder(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    mainAxisExtent: 170, // Increased to fit all details
                                  ),
                                  itemCount: provider.vehicles.length,
                                  itemBuilder: (context, index) {
                                    final item = provider.vehicles[index];
                                    return _buildVehicleCard(item, theme, isGrid: true);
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
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: RichText(
        text: TextSpan(
          text: text.replaceAll('*', ''),
          style: const TextStyle(color: Colors.black87, fontSize: 12),
          children: [
            if (text.contains('*'))
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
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
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        prefixIcon: Container(
          width: 32,
          height: 40,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: theme.primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: const Icon(Icons.info_outline, color: Colors.white, size: 16),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 40),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(4),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: theme.primaryColor),
          borderRadius: BorderRadius.circular(4),
        ),
        border: OutlineInputBorder(
          borderSide: BorderSide(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _buildVehicleCard(Map<String, dynamic> item, ThemeData theme, {bool isGrid = false}) {
    if (isGrid) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _selectedCode == item['code'] ? Colors.purple.withOpacity(0.1) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedCode == item['code'] ? theme.primaryColor.withOpacity(0.5) : Colors.grey.shade200,
            width: _selectedCode == item['code'] ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item['name'] ?? 'N/A',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) => _viewVehicleDetails(item['code']),
                  icon: Icon(Icons.more_vert, color: Colors.grey.shade400, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'view', child: Text('View')),
                  ],
                ),
              ],
            ),
            if (item['vehicle_logo'] != null && item['vehicle_logo'].toString().isNotEmpty && item['vehicle_logo'].toString().toLowerCase() != "null")
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  item['vehicle_logo'].toString(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: theme.primaryColor,
                    decoration: TextDecoration.underline,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (item['created_by'] != null && item['created_by'] != 'N/A')
              Text(
                item['created_by'],
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            const Spacer(),
            if (item['created_at'] != null && item['created_at'] != 'N/A')
              Text(
                'C: ${item['created_at']}',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
              ),
            if (item['updated_at'] != null && item['updated_at'] != item['created_at'] && item['updated_at'] != 'N/A')
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'U: ${item['updated_at']}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _selectedCode == item['code'] ? Colors.purple.withOpacity(0.1) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _selectedCode == item['code'] ? theme.primaryColor.withOpacity(0.5) : Colors.grey.shade200,
          width: _selectedCode == item['code'] ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? 'N/A',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                if (item['created_by'] != null && item['created_by'] != 'N/A')
                  Text(
                    item['created_by'],
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item['vehicle_logo'] != null && item['vehicle_logo'].toString().isNotEmpty && item['vehicle_logo'].toString().toLowerCase() != "null")
                    Text(
                      item['vehicle_logo'].toString(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: theme.primaryColor,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'view') {
                        _viewVehicleDetails(item['code']);
                      }
                    },
                    icon: Icon(Icons.more_vert, color: Colors.grey.shade400, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Text('View'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (item['created_at'] != null && item['created_at'] != 'N/A')
                Text(
                  item['created_at'],
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (item['updated_at'] != null && item['updated_at'] != item['created_at'] && item['updated_at'] != 'N/A')
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    item['updated_at'],
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _viewVehicleDetails(String code) async {
    final provider = context.read<VehiclesProvider>();
    final result = await provider.loadVehicleDetails(code);
    if (result['success']) {
      final data = result['data'];
      setState(() {
        _selectedCode = code;
        _vehicleNameController.text = data['name'] ?? '';
        _vehicleLogoController.text = data['vehicle_logo']?.toString() ?? '';
        
        final createdBy = data['created_by'] ?? 'N/A';
        final createdAt = data['created_at'] ?? 'N/A';
        _selectedVehicleInfo = 'Created By : $createdBy - $createdAt';
      });
    } else {
      if (mounted) {
        ToastHelper.showError(context, result['message'] ?? 'Failed to load details');
      }
    }
  }

  Widget _buildCardRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 11, color: Colors.black87), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildNavMenuItem(String title, String value, bool isSelected) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(
            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 18,
            color: isSelected ? const Color(0xFF4B2E58) : Colors.grey,
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? const Color(0xFF4B2E58) : Colors.black87,
            ),
          ),
        ],
      ),
    );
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
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: theme.colorScheme.outline.withOpacity(0.3)),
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
              Expanded(child: Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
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
