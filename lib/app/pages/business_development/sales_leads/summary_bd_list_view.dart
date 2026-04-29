import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/sales_leads_service.dart';

class SummaryBdListView extends StatefulWidget {
  final String stageName;
  final int level;
  final String startDate;
  final String endDate;
  final dynamic leadCodes;

  const SummaryBdListView({
    super.key,
    required this.stageName,
    required this.level,
    required this.startDate,
    required this.endDate,
    this.leadCodes,
  });

  @override
  State<SummaryBdListView> createState() => _SummaryBdListViewState();
}

class _SummaryBdListViewState extends State<SummaryBdListView> {
  final SalesLeadsService _service = SalesLeadsService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _listData = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final resp = await _service.getSalesLevelOneMatrix(
        startDate: widget.startDate,
        endDate: widget.endDate,
        level: widget.level,
        leadCodes: widget.leadCodes,
      );

      if (resp['success'] == true && resp['content']?['Data']?['list'] != null) {
        final list = resp['content']['Data']['list'] as List;
        if (mounted) {
          setState(() {
            _listData = List<Map<String, dynamic>>.from(list.map((e) => Map<String, dynamic>.from(e)));
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching drilldown data: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
           // Header matching Sales Summary (44px height)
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
                       onPressed: () => Navigator.pop(context),
                       tooltip: 'Back',
                     ),
                     const SizedBox(width: 8),
                     Expanded(
                       child: Text('${widget.stageName} List', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                     ),
                     IconButton(
                       padding: const EdgeInsets.all(8),
                       constraints: const BoxConstraints(),
                       icon: const Icon(Icons.close, color: Colors.white, size: 24),
                       onPressed: () => Navigator.pop(context),
                       tooltip: 'Close',
                     ),
                 ],
              ),
           ),
           
           Expanded(
              child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _listData.isEmpty
                    ? const Center(child: Text("No records found"))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _listData.length,
                        itemBuilder: (context, index) {
                          final item = _listData[index];
                          return _buildCard(item);
                        },
                      ),
           ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    // Wireframe: Top-Left: Billing, Bottom-Left: Delivery, Top-Right: Cost, Bottom-Right: Code
    // No labels ("Cost:", "Code:")
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, 2),
            blurRadius: 4,
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           // Left Side: Billing & Delivery
           Expanded(
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                  // Billing Address
                  Text(
                    item['led_project_det'] ?? '-',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Delivery Address
                  if (item['del_project_det'] != null)
                     Text(
                       item['del_project_det'] ?? '',
                       style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                     ),
               ],
             ),
           ),
           const SizedBox(width: 12),
           
           // Right Side: Cost & Code
           Column(
             crossAxisAlignment: CrossAxisAlignment.end,
             children: [
                // Cost (Top Right)
                Text(
                   item['expected_cost'] ?? '0',
                   style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
                ),
                const SizedBox(height: 6),
                // Code (Bottom Right)
                Text(
                  item['code'] ?? '-',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
             ],
           )
        ],
      ),
    );
  }
}
