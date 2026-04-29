import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/stocks_provider.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:intl/intl.dart';

class StocksPage extends StatefulWidget {
  final String logCode;

  const StocksPage({
    Key? key,
    required this.logCode,
  }) : super(key: key);

  @override
  State<StocksPage> createState() => _StocksPageState();
}

class _StocksPageState extends State<StocksPage> {
  final TextEditingController _productNameController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  final TextEditingController _openQtyController = TextEditingController();
  final TextEditingController _closingQtyController = TextEditingController();
  final TextEditingController _listSearchController = TextEditingController();
  final TextEditingController _menuSearchController = TextEditingController();

  String? _selectedProductCode;
  String? _selectedUnitCode;
  String _currentView = 'list';
  String _filterType = 'Existing';
  String _searchByField = 'Code';

  final LayerLink _layerLink = LayerLink();
  final LayerLink _searchFieldLink = LayerLink();
  OverlayEntry? _overlayEntry;
  OverlayEntry? _searchFieldOverlayEntry;

  final Map<String, bool> _columnFilters = {
    'Select All': true,
    'Code': true,
    'Slno': true,
    'Product Name': true,
    'Product Code': true,
    'Unit Name': true,
    'Open Qty': true,
    'Close Qty': true,
    'Created By': true,
    'Created At': true,
    'Updated By': true,
    'Updated At': true,
    'Edit': true,
  };

  final List<String> _searchFields = [
    'Code',
    'Slno',
    'Product Code',
    'Unit Name',
    'Open Qty',
    'Close Qty',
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
    final provider = context.read<StocksProvider>();
    provider.loadProducts();
    provider.loadUnits();
    final result = await provider.loadStockList(widget.logCode);
    if (mounted) {
      if (result['success'] == true) {
        ToastHelper.showSuccess(context, result['message'] ?? 'Stocks loaded successfully');
      } else {
        ToastHelper.showError(context, _getFriendlyErrorMessage(result['message']));
      }
    }
  }

  String _getFriendlyErrorMessage(String? msg) {
    if (msg == null || msg.isEmpty) return 'An unexpected error occurred';
    
    final lowerMsg = msg.toLowerCase();
    if (lowerMsg.contains('error : sql') || lowerMsg.contains('is_deleted') || lowerMsg.contains('duplicate entry')) {
      return 'Server Database Error: Unable to process request. Please contact support.';
    } else if (lowerMsg.contains('invalid inputs') || lowerMsg.contains('failed to load')) {
      return 'Incorrect details provided. Please check and try again.';
    } else if (msg.contains('<br>')) {
      String cleaned = msg.replaceAll(RegExp(r'<[^>]*>|&nbsp;'), ' ').trim();
      return cleaned.length > 100 ? '${cleaned.substring(0, 97)}...' : cleaned;
    }
    
    return msg;
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _unitController.dispose();
    _openQtyController.dispose();
    _closingQtyController.dispose();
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
                                  setState(() {}); // Update main UI for column changes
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
    final provider = context.watch<StocksProvider>();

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
                const Expanded(
                  child: Text(
                    'Stock Updates',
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
            child: provider.isLoading && provider.stockList.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- INPUT FORM ---
                        _buildLabel('Product Name *'),
                        _buildSearchableField(
                          value: _productNameController.text.isEmpty 
                              ? 'Search and Select Product Name' 
                              : _productNameController.text,
                          isPlaceholder: _productNameController.text.isEmpty,
                          onTap: () => _showProductSearchDialog(provider),
                          theme: theme,
                          icon: Icons.info_outline,
                        ),
                        const SizedBox(height: 16),
                        
                        _buildLabel('Unit *'),
                        _buildSearchableField(
                          value: _unitController.text.isEmpty 
                              ? 'Select Unit' 
                              : _unitController.text,
                          isPlaceholder: _unitController.text.isEmpty,
                          onTap: () => _showUnitSearchDialog(),
                          theme: theme,
                          icon: Icons.info_outline,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('Open Quantity'),
                        _buildTextField(
                          controller: _openQtyController,
                          hint: 'Enter Opening Qty',
                          theme: theme,
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 16),

                        _buildLabel('Closing Quantity'),
                        _buildTextField(
                          controller: _closingQtyController,
                          hint: 'Enter Closing Qty',
                          theme: theme,
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(height: 24),
                        
                        // --- LIST CONTENT ---
                        const Text('Stock Update Details:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        provider.stockList.isEmpty 
                            ? Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: const Text(
                                  "No records found", 
                                  style: TextStyle(color: Colors.grey, fontSize: 13)
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: provider.stockList.length,
                                itemBuilder: (context, index) {
                                  final item = provider.stockList[index];
                                  return _buildStockCard(item, theme);
                                },
                              ),
                        
                        const SizedBox(height: 20), 
                      ],
                    ),
                  ),
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onSave,
        backgroundColor: theme.primaryColor,
        child: provider.isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.save, color: Colors.white),
      ),
    );
  }

  // --- HELPER WIDGETS ---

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
    required IconData icon,
    bool isPlaceholder = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          color: Colors.white,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              color: theme.primaryColor,
              alignment: Alignment.center,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        value, 
                        style: TextStyle(
                          color: isPlaceholder ? Colors.grey : Colors.black87, 
                          fontSize: 13
                        ),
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
    required IconData icon,
  }) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            color: theme.primaryColor,
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockCard(Map<String, dynamic> item, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item['product_name'] ?? 'Unknown Product',
                    style: const TextStyle(fontSize: 14, color: Colors.black, fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, color: Colors.black),
                  onSelected: (val) {
                    if (val == 'view') {
                      _fillFields(item);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'view', child: Text('View')),
                  ],
                ),
              ],
            ),
          ),
          // Details
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unit: ${item['unit_name'] ?? 'N/A'}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Open Qty: ${item['opening_qty'] ?? '0'}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    Text(
                      'Closing Qty: ${item['closing_qty'] ?? '0'}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _fillFields(Map<String, dynamic> item) {
    setState(() {
      _selectedProductCode = item['product_code'];
      _selectedUnitCode = item['unit_type_code'];
      _productNameController.text = item['product_name'] ?? '';
      _unitController.text = item['unit_name'] ?? '';
      _openQtyController.text = item['opening_qty']?.toString() ?? '';
      _closingQtyController.text = item['closing_qty']?.toString() ?? '';
    });
  }

  void _onSave() async {
    if (_selectedProductCode == null) {
      ToastHelper.showError(context, 'Please select a product');
      return;
    }
    if (_selectedUnitCode == null) {
      ToastHelper.showError(context, 'Please select a unit');
      return;
    }

    final provider = context.read<StocksProvider>();
    final result = await provider.saveStock(
      dailyLogCode: widget.logCode,
      productCode: _selectedProductCode!,
      unitTypeCode: _selectedUnitCode!,
      openQty: _openQtyController.text,
      closingQty: _closingQtyController.text,
    );

    if (mounted) {
      if (result['success'] == true) {
        ToastHelper.showSuccess(context, result['message'] ?? 'Stock updated successfully');
        // Reset form
        setState(() {
          _selectedProductCode = null;
          _selectedUnitCode = null;
          _productNameController.clear();
          _unitController.clear();
          _openQtyController.clear();
          _closingQtyController.clear();
        });
        provider.loadStockList(widget.logCode);
      } else {
        ToastHelper.showError(context, _getFriendlyErrorMessage(result['message']));
      }
    }
  }

  void _showProductSearchDialog(StocksProvider provider) {
    showDialog(
      context: context,
      builder: (context) => _SearchableSelectionDialog(
        items: provider.products,
        labelKey: 'product_name',
        title: 'Select Product',
      ),
    ).then((result) {
      if (result != null && result is Map) {
        setState(() {
          _productNameController.text = result['product_name'] ?? '';
          _selectedProductCode = result['code'] ?? '';
        });
      }
    });
  }

  void _showUnitSearchDialog() {
    final provider = context.read<StocksProvider>();
    showDialog(
      context: context,
      builder: (context) => _SearchableSelectionDialog(
        items: provider.units,
        labelKey: 'short_name',
        title: 'Select Unit',
      ),
    ).then((result) {
      if (result != null && result is Map) {
        setState(() {
          _unitController.text = result['short_name'] ?? '';
          _selectedUnitCode = result['code'] ?? '';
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
              Expanded(
                child: Text(label, style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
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
        decoration: BoxDecoration(color: isSelected ? theme.primaryColor : Colors.transparent, borderRadius: BorderRadius.circular(4)),
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(label, style: TextStyle(fontSize: 12, color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}

// --- CUSTOM SEARCH DIALOG ---
class _SearchableSelectionDialog extends StatefulWidget {
  final List<dynamic> items;
  final String labelKey;
  final String title;

  const _SearchableSelectionDialog({
    Key? key,
    required this.items,
    required this.labelKey,
    required this.title,
  }) : super(key: key);

  @override
  State<_SearchableSelectionDialog> createState() => _SearchableSelectionDialogState();
}

class _SearchableSelectionDialogState extends State<_SearchableSelectionDialog> {
  late List<dynamic> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Filter out items with empty labels to avoid extra whitespace
    _filteredItems = widget.items.where((item) {
      final label = (item[widget.labelKey] ?? '').toString().trim();
      return label.isNotEmpty;
    }).toList();
    _sortItems();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _sortItems() {
    _filteredItems.sort((a, b) {
       final labelA = (a[widget.labelKey] ?? '').toString().toLowerCase();
       final labelB = (b[widget.labelKey] ?? '').toString().toLowerCase();
       return labelA.compareTo(labelB);
    });
  }

  void _filterItems(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final label = (item[widget.labelKey] ?? '').toString().toLowerCase();
          return label.contains(query.toLowerCase());
        }).toList();
      }
      _sortItems();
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
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            decoration: BoxDecoration(
              color: theme.primaryColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: _filterItems,
                  decoration: InputDecoration(
                    hintText: 'Search here...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                    fillColor: Colors.white,
                    filled: true,
                    isDense: true,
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
          
          // List
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: _filteredItems.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Text('No items found', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _filteredItems.length,
                      separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                      itemBuilder: (context, index) {
                        final item = _filteredItems[index];
                        final label = item[widget.labelKey] ?? 'N/A';
                        return ListTile(
                          title: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                          onTap: () => Navigator.pop(context, item),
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
}
