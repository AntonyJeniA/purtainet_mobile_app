import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/services/sales_leads_service.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:go_router/go_router.dart';
import 'summary_bd_list_view.dart';
import 'sales_leads_view.dart';

class SummaryBdView extends StatefulWidget {
  const SummaryBdView({super.key});

  @override
  State<SummaryBdView> createState() => _SummaryBdViewState();
}

class _SummaryBdViewState extends State<SummaryBdView> {
  final SalesLeadsService _service = SalesLeadsService();
  
  // State
  bool _isLoading = false;
  List<dynamic> _leadSources = [];
  List<String> _selectedLeadCodes = [];
  Map<String, String> _leadCodeToName = {};
  
  DateTime _startDate = DateTime(2025, 4, 1);
  DateTime _endDate = DateTime(2026, 1, 10);
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd');
  
  List<Map<String, dynamic>> _matrixData = [];

  Timer? _debounce;

  // Dropdown Overlay
  final LayerLink _companyLayerLink = LayerLink();
  OverlayEntry? _companyOverlayEntry;
  final TextEditingController _companySearchController = TextEditingController();
  
  // Colors for Chart Categories
  final Map<String, Color> _categoryColors = {
    'Non Qualified': const Color(0xFFE91E63),
    'Qualified': const Color(0xFF1565C0),
    'Proposal Sent Survey': const Color(0xFF009688),
    'Proposal Sent': const Color(0xFF616161),
    'Negotiation': const Color(0xFF2E7D32),
    'Won': const Color(0xFFFFEB3B),
    'Lost': const Color(0xFF00E676),
  };
  
  final Map<String, int> _stageLevelMap = {
     'Non Qualified': 1,
     'Qualified': 2,
     'Proposal Sent Survey': 3,
     'Proposal Sent': 4,
     'Negotiation': 5,
     'Won': 6,
     'Lost': 7,
  };

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
  }

  @override
  void dispose() {
    _companySearchController.dispose();
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    _companyOverlayEntry?.remove();
    _companyOverlayEntry = null;
  }

  void _toggleOverlay() {
    if (_companyOverlayEntry != null) {
      _removeOverlay();
    } else {
      _companyOverlayEntry = _createOverlayEntry();
      Overlay.of(context).insert(_companyOverlayEntry!);
    }
  }

  Future<void> _fetchInitialData() async {
    setState(() => _isLoading = true);
    try {
       // 1. Fetch Lead Sources (Companies/Employees)
       final sourceResp = await _service.getSalesLeadSources();
       if (sourceResp['success'] == true && sourceResp['content']?['Data']?['list'] != null) {
          _leadSources =  sourceResp['content']['Data']['list'];
          _leadCodeToName.clear();
          _selectedLeadCodes.clear(); // Fixed: Clear to avoid duplication on refresh
          
          for (var item in _leadSources) {
             _leadCodeToName[item['acc_code']] = item['lead_name'];
             if (item['acc_code'] != null && item['acc_code'].toString().isNotEmpty) {
                 _selectedLeadCodes.add(item['acc_code'].toString());
             }
          }
       }
       
       // 2. Fetch Matrix
       await _fetchMatrixData();
       
    } catch (e) {
       debugPrint("Error fetching initial data: $e");
    } finally {
       if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMatrixData() async {
    try {
      final resp = await _service.getSalesLevelMatrix(
         startDate: _dateFormat.format(_startDate),
         endDate: "${_dateFormat.format(_endDate)}T23:59:59",
         leadCodes: _selectedLeadCodes.isEmpty ? "" : _selectedLeadCodes
      );
      
      if (resp['success'] == true && resp['content']?['Data']?['list'] != null) {
         final list = resp['content']['Data']['list'] as List;
         setState(() {
            _matrixData = List<Map<String, dynamic>>.from(list.map((e) => Map<String, dynamic>.from(e)));
         });
      } else {
         setState(() => _matrixData = []);
      }
    } catch (e) {
      debugPrint("Error fetching matrix: $e");
    }
  }

  void _onSelectDate(bool isStart) async {
     final initial = isStart ? _startDate : _endDate;
     final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
     );
     if (picked != null) {
        setState(() {
           if (isStart) _startDate = picked;
           else _endDate = picked;
        });
     }
  }

  // Helper Methods
  Map<String, int> _getStageWiseAggregates() {
     Map<String, int> result = {
        'Non Qualified': 0, 'Qualified': 0, 'Proposal Sent Survey': 0,
        'Proposal Sent': 0, 'Negotiation': 0, 'Won': 0, 'Lost': 0,
     };
     for (var item in _matrixData) {
        if (_matrixData.length == 1 && item['lead_by_name'] == 'All') {
           return _parseInts(item, result.keys.toList());
        }
        for (var key in result.keys) {
            String apiKey = _toApiKey(key);
            int val = int.tryParse(item[apiKey]?.toString() ?? "0") ?? 0;
            result[key] = (result[key] ?? 0) + val;
        }
     }
     return result;
  }
  
  Map<String, int> _parseInts(Map<String, dynamic> item, List<String> categories) {
     Map<String, int> result = {};
     for (var cat in categories) {
        String apiKey = _toApiKey(cat);
        int val = int.tryParse(item[apiKey]?.toString() ?? "0") ?? 0;
        result[cat] = val;
     }
     return result;
  }
  
  String _toApiKey(String displayKey) {
     switch (displayKey) {
        case 'Non Qualified': return 'non_qualified';
        case 'Qualified': return 'qualified';
        case 'Proposal Sent Survey': return 'proposal_Sent_survey';
        case 'Proposal Sent': return 'proposal_sent';
        case 'Negotiation': return 'negotiation';
        case 'Won': return 'won';
        case 'Lost': return 'lost';
        default: return displayKey.toLowerCase().replaceAll(' ', '_');
     }
  }

  void _onFilterChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
         setState(() => _isLoading = true);
         _fetchMatrixData().whenComplete(() {
            if (mounted) setState(() => _isLoading = false);
         });
      }
    });
  }
  


  // Overlay Builder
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
            link: _companyLayerLink,
            offset: const Offset(0, 40),
            showWhenUnlinked: false,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 250,
                constraints: const BoxConstraints(maxHeight: 350),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200), // Subtle border
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Search Header (Matching Daily Logs Style)
                    Container(
                      padding: const EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withOpacity(0.2),
                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
                      ),
                      child: TextField(
                        controller: _companySearchController,
                        onChanged: (val) => _companyOverlayEntry?.markNeedsBuild(),
                        decoration: InputDecoration(
                          hintText: 'Search Company...',
                          hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          isDense: true,
                          fillColor: Colors.white,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none), // No border on field
                          prefixIcon: const Icon(Icons.search, size: 16, color: Colors.grey),
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    
                    // List
                    Expanded(
                      child: StatefulBuilder(
                        builder: (context, setStateOverlay) {
                           // Filter Items (Exclude empty names)
                           final query = _companySearchController.text.toLowerCase();
                           final filtered = _leadSources.where((s) {
                             final name = s['lead_name']?.toString() ?? '';
                             return name.isNotEmpty && name.toLowerCase().contains(query);
                           }).toList();
                           
                           // Select All Logic
                           bool isAllSelected = filtered.isNotEmpty && filtered.every((s) => _selectedLeadCodes.contains(s['acc_code'].toString()));

                           return ListView(
                             shrinkWrap: true,
                             padding: const EdgeInsets.symmetric(vertical: 4),
                             children: [
                               if (filtered.isNotEmpty)
                                 // Select All Item
                                 InkWell(
                                   onTap: () {
                                     setState(() { // Updates Parent State
                                        if (isAllSelected) {
                                           for(var i in filtered) _selectedLeadCodes.remove(i['acc_code'].toString());
                                        } else {
                                           for(var i in filtered) {
                                              final c = i['acc_code'].toString();
                                              if (!_selectedLeadCodes.contains(c)) _selectedLeadCodes.add(c);
                                           }
                                        }
                                        _onFilterChanged();
                                     });
                                     _companyOverlayEntry?.markNeedsBuild();
                                   },
                                   child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: Row(
                                         children: [
                                            SizedBox(
                                               height: 18, width: 18,
                                               child: Checkbox(
                                                  value: isAllSelected, 
                                                  onChanged: (v) {
                                                     setState(() {
                                                        if (v == true) {
                                                           for(var i in filtered) {
                                                              final c = i['acc_code'].toString();
                                                              if (!_selectedLeadCodes.contains(c)) _selectedLeadCodes.add(c);
                                                           }
                                                        } else {
                                                           for(var i in filtered) _selectedLeadCodes.remove(i['acc_code'].toString());
                                                        }
                                                        _onFilterChanged();
                                                     });
                                                     _companyOverlayEntry?.markNeedsBuild();
                                                  },
                                                  visualDensity: VisualDensity.compact,
                                                  activeColor: theme.primaryColor,
                                                  side: BorderSide(color: Colors.grey.shade400, width: 2), // Nice border
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
                                               )
                                            ),
                                            const SizedBox(width: 10),
                                            Text(
                                               "Select All", 
                                               style: TextStyle(
                                                  fontSize: 12, 
                                                  fontWeight: FontWeight.w600,
                                                  color: theme.textTheme.bodyMedium?.color
                                               )
                                            )
                                         ],
                                      ),
                                   ),
                                 ),
                               
                               // List Items
                               ...filtered.map((item) {
                                  final code = item['acc_code'].toString();
                                  final name = item['lead_name'] ?? '';
                                  final isSel = _selectedLeadCodes.contains(code);
                                  
                                  return InkWell(
                                     onTap: () {
                                        setState(() {
                                           if (isSel) _selectedLeadCodes.remove(code);
                                           else _selectedLeadCodes.add(code);
                                           _onFilterChanged();
                                        });
                                        _companyOverlayEntry?.markNeedsBuild();
                                     },
                                     child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        child: Row(
                                           children: [
                                              SizedBox(
                                                 height: 18, width: 18,
                                                 child: Checkbox(
                                                    value: isSel,
                                                    onChanged: (v) {
                                                       setState(() {
                                                          if (v == true) _selectedLeadCodes.add(code);
                                                          else _selectedLeadCodes.remove(code);
                                                          _onFilterChanged();
                                                       });
                                                       _companyOverlayEntry?.markNeedsBuild();
                                                    },
                                                    visualDensity: VisualDensity.compact,
                                                    activeColor: theme.primaryColor,
                                                    side: BorderSide(color: Colors.grey.shade400, width: 2),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
                                                 )
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                 child: Text(
                                                    name, 
                                                    style: TextStyle(
                                                       fontSize: 12, 
                                                       color: theme.textTheme.bodyMedium?.color
                                                    )
                                                 )
                                              )
                                           ],
                                        ),
                                     ),
                                  );
                               }).toList()
                             ],
                           );
                        }
                      ),
                    )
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
    final stagesData = _getStageWiseAggregates();
    final List<_ChartData> stageChartData = stagesData.entries.map((e) => _ChartData(e.key, e.value, _categoryColors[e.key] ?? Colors.grey)).toList();

    return Scaffold(
       backgroundColor: Colors.white,
       body: Column( // Main Column
          children: [
             // Header
             Container(
                height: 44,
                width: double.infinity,
                color: theme.primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                   children: [
                      IconButton(
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                        onPressed: () => context.go('/dashboard'),
                        tooltip: 'Back',
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Sales Summary', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                      ),
                      IconButton(
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close, color: Colors.white, size: 24),
                        onPressed: () => context.go('/dashboard'),
                        tooltip: 'Close',
                      ),
                   ],
                ),
             ),
             
             Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchInitialData,
                  child: SingleChildScrollView(
                     padding: const EdgeInsets.all(16),
                     physics: const AlwaysScrollableScrollPhysics(),
                     child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           // Filters Row 1
                           Row(
                             children: [
                                Expanded(child: _buildDateFilter("Select From Date", _startDate, true, theme)),
                                const SizedBox(width: 16),
                                Expanded(child: _buildDateFilter("Select End Date", _endDate, false, theme)),
                             ],
                           ),
                           const SizedBox(height: 16),
                           
                           // Filters Row 2
                           Row(
                            children: [
                               // Companies Dropdown (Overlay)
                               CompositedTransformTarget(
                                 link: _companyLayerLink,
                                 child: InkWell(
                                   onTap: _toggleOverlay,
                                   child: Container(
                                     height: 38,
                                     padding: const EdgeInsets.symmetric(horizontal: 12),
                                     decoration: BoxDecoration(
                                        border: Border.all(color: Colors.grey.shade300),
                                        borderRadius: BorderRadius.circular(4),
                                        color: Colors.white,
                                     ),
                                     child: Row(
                                       mainAxisSize: MainAxisSize.min,
                                       children: [
                                         // User requested "not showing count". Matching DailyLogsFilter style.
                                         Text("Companies", style: TextStyle(color: theme.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
                                         const SizedBox(width: 8),
                                         Icon(Icons.expand_more_rounded, size: 16, color: theme.hintColor),
                                       ],
                                     ),
                                   ),
                                 ),
                               ),

                               const SizedBox(width: 16),
                               // Search Box
                               Expanded(
                                  child: Container(
                                     height: 38,
                                     color: Colors.yellow.shade100,
                                     child: const TextField(
                                        decoration: InputDecoration(
                                           hintText: "Search anything",
                                           border: InputBorder.none,
                                           contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10)
                                        ),
                                        style: TextStyle(fontSize: 13),
                                     ),
                                  ),
                               )
                            ],
                           ),
                           const SizedBox(height: 24),
                           
                           if (_isLoading)
                              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())),
                              
                           if (!_isLoading) ...[
                               const Center(child: Text("Opportunities - Stage Wise", style: TextStyle(fontSize: 18, color: Colors.black54))),
                               const SizedBox(height: 10),
                               _buildStageWiseChart(stageChartData),
                               const SizedBox(height: 40),
                               
                               if (_matrixData.any((e) => e['lead_by_name'] != 'All')) ...[
                                   const Center(child: Text("Opportunities - Employee Wise", style: TextStyle(fontSize: 18, color: Colors.black54))),
                                   const SizedBox(height: 10),
                                   _buildEmployeeWiseChart(_matrixData),
                               ],
                           ]
                        ],
                     ),
                  ),
                ),
             ),
          ],
       ),
    );
  }
  
  Widget _buildDateFilter(String label, DateTime date, bool isStart, ThemeData theme) {
     return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           Text(label, style: TextStyle(color: theme.primaryColor, fontSize: 13)),
           const SizedBox(height: 4),
           InkWell(
              onTap: () => _onSelectDate(isStart),
              child: Container(
                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                 decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(4)
                 ),
                 child: Row(
                    children: [
                       const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                       const SizedBox(width: 8),
                       Text(_dateFormat.format(date), style: const TextStyle(fontSize: 13))
                    ],
                 ),
              ),
           )
        ],
     );
  }

  Widget _buildStageWiseChart(List<_ChartData> data) {
      List<CartesianSeries<_ChartData, String>> seriesList = [];
      for(var item in data) {
         seriesList.add(
            ColumnSeries<_ChartData, String>(
               dataSource: [item],
               xValueMapper: (d, _) => "All", 
               yValueMapper: (d, _) => d.value,
               color: item.color,
               name: item.category,
               dataLabelSettings: const DataLabelSettings(isVisible: true),
               onPointTap: (ChartPointDetails details) async {
                   // Slight delay to allow tooltip to show
                   await Future.delayed(const Duration(milliseconds: 1000));
                   if (item.category == 'Non Qualified') {
                     if (context.mounted) context.go('/business-development/sales-leads');
                   } else {
                     int level = _stageLevelMap[item.category] ?? 0;
                     if (level > 0) {
                        if (context.mounted) {
                          Navigator.push(
                             context,
                             MaterialPageRoute(
                                builder: (_) => SummaryBdListView(
                                   stageName: item.category,
                                   level: level,
                                   startDate: _dateFormat.format(_startDate),
                                   endDate: "${_dateFormat.format(_endDate)}T12:00:00.000Z",
                                   leadCodes: _selectedLeadCodes,
                                )
                             )
                          );
                        }
                     }
                   }
               },
            )
         );
      }
     return SizedBox(
        height: 350,
        child: SfCartesianChart(
           primaryXAxis: const CategoryAxis(), 
           primaryYAxis: const NumericAxis(minimum: 0, interval: 1),
           tooltipBehavior: TooltipBehavior(enable: true),
           legend: const Legend(
              isVisible: true, position: LegendPosition.top, overflowMode: LegendItemOverflowMode.wrap,
              width: '100%', itemPadding: 4, textStyle: TextStyle(fontSize: 10), iconHeight: 10, iconWidth: 10
           ),
           series: seriesList,
        ),
     );
  }
  

  
  Widget _buildEmployeeWiseChart(List<Map<String, dynamic>> rawData) {
     final employees = rawData.where((e) => e['lead_by_name'] != 'All').toList();
     if (employees.isEmpty) return const Text("No Employee Data");
     List<String> categories = ['Non Qualified', 'Qualified', 'Proposal Sent Survey', 'Proposal Sent', 'Negotiation', 'Won', 'Lost'];
     List<CartesianSeries<Map<String, dynamic>, String>> seriesList = [];
     for (var cat in categories) {
         seriesList.add(
            StackedBarSeries<Map<String, dynamic>, String>( 
               dataSource: employees,
               xValueMapper: (item, _) => item['lead_by_name'] ?? 'Unknown',
               yValueMapper: (item, _) {
                  String apiKey = _toApiKey(cat);
                  return int.tryParse(item[apiKey]?.toString() ?? "0") ?? 0;
               },
               name: cat,
               groupName: 'Status',
               color: _categoryColors[cat],
               width: 0.9,
               dataLabelSettings: const DataLabelSettings(isVisible: false),
            )
         );
     }
     return SizedBox(
        height: 120 + (employees.length * 50).toDouble(), 
        child: SfCartesianChart(
           primaryXAxis: const CategoryAxis(isInversed: true, majorGridLines: MajorGridLines(width: 0)),
           primaryYAxis: const NumericAxis(minimum: 0, majorGridLines: MajorGridLines(width: 1, color: Colors.black12)),
           tooltipBehavior: TooltipBehavior(enable: true, header: '', canShowMarker: false),
           legend: const Legend(
              isVisible: true, position: LegendPosition.top, overflowMode: LegendItemOverflowMode.wrap,
              width: '100%', itemPadding: 4, textStyle: TextStyle(fontSize: 10), iconHeight: 10, iconWidth: 10
           ),
           zoomPanBehavior: ZoomPanBehavior(enablePinching: true, enablePanning: true),
           series: seriesList,
        ),
     );
  }
}

class _ChartData {
  final String category;
  final int value;
  final Color color;
  _ChartData(this.category, this.value, this.color);
}
