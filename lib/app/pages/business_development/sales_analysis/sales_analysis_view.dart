import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_analysis_provider.dart';
import 'widgets/sales_analysis_filter_bar.dart';

class SalesAnalysisView extends StatefulWidget {
  const SalesAnalysisView({super.key});

  @override
  State<SalesAnalysisView> createState() => _SalesAnalysisViewState();
}

class _SalesAnalysisViewState extends State<SalesAnalysisView> {
  @override
  void initState() {
    super.initState();
    debugPrint("SalesAnalysisView: initState called. Triggering provider init in postFrameCallback.");
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesAnalysisProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<SalesAnalysisProvider>(context);

    // Using Scaffold with a Column to match DailyLogsView structure
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          // Header / Filter Bar Area - Updated to Use Custom Widget
          SalesAnalysisFilterBar(
             onRefresh: () => provider.fetchLogs(refresh: true),
          ),
          
          Expanded(
            child: _buildBody(theme, provider),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // View Toggle FAB
          FloatingActionButton.small(
            heroTag: "view_toggle_sa",
            onPressed: () => provider.toggleViewMode(!provider.isListView),
            backgroundColor: theme.colorScheme.secondaryContainer,
            child: Icon(
              provider.isListView ? Icons.grid_view_rounded : Icons.list,
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          // Add New FAB - Added as requested
          FloatingActionButton(
            heroTag: "add_sales_analysis",
            onPressed: () {
                // Placeholder action for adding new sales analysis
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Add functionality coming soon")));
            },
            backgroundColor: theme.primaryColor,
            child: const Icon(Icons.add, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, SalesAnalysisProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage.isNotEmpty) {
      return _buildErrorView(theme, provider, hasError: true);
    }

    if (provider.logs.isEmpty) {
      return _buildErrorView(theme, provider, hasError: false);
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchLogs(refresh: true),
      child: provider.isListView
          ? ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: provider.logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final item = provider.logs[index];
                return _buildListCard(theme, item);
              },
            )
          : GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.1, // Adjusted to reduce empty bottom space
              ),
              itemCount: provider.logs.length,
              itemBuilder: (context, index) {
                final item = provider.logs[index];
                return _buildGridCard(theme, item);
              },
            ),
    );
  }

  Widget _buildListCard(ThemeData theme, dynamic item) {
      final colorHex = item['color'] ?? '#FFFFFF';
      final cardColor = _parseColor(colorHex);
      
      return Card(
        color: cardColor.withOpacity(0.15),
        elevation: 0,
        shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: cardColor.withOpacity(0.3)),
        ),
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: () => _showDetailView(context, item, cardColor),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           Text(
                            item['ledger_address_name'] ?? 'Unknown Name',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item['ledger_contact_name'] ?? '',
                             style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
                          ),
                        ],
                      ),
                    ),
                    // Status Badge
                    Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: cardColor.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(6)
                        ),
                        child: Text(
                            item['status'] ?? '',
                             style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                    ),
                    const SizedBox(width: 4),
                    // 3-Dot Menu
                    _buildCardMenu(theme, item),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                     _buildInfoTag(theme, "Cost", item['expected_cost']),
                     const SizedBox(width: 8),
                     _buildInfoTag(theme, "Dur.", "${item['expected_duration_signing']} days"),
                     const Spacer(),
                     Icon(Icons.calendar_today, size: 12, color: theme.disabledColor),
                     const SizedBox(width: 4),
                     Text(
                         item['created_at'] ?? '',
                         style: TextStyle(fontSize: 10, color: theme.disabledColor),
                     ),
                  ],
                ),
                const SizedBox(height: 8),
                 Text(
                   item['conversation'] ?? '',
                   style: theme.textTheme.bodySmall,
                   maxLines: 2,
                   overflow: TextOverflow.ellipsis,
                 ),
                 // Bottom Right Expand Button
                 Align(
                   alignment: Alignment.bottomRight,
                   child: Material(
                     color: Colors.transparent,
                     child: InkWell(
                       onTap: () => _showDetailView(context, item, cardColor),
                       borderRadius: BorderRadius.circular(20),
                       child: Padding(
                         padding: const EdgeInsets.all(4.0),
                         child: Icon(Icons.fullscreen, color: theme.primaryColor, size: 20),
                       ),
                     ),
                   ),
                 )
              ],
            ),
          ),
        ),
      );
  }

  Widget _buildGridCard(ThemeData theme, dynamic item) {
      final colorHex = item['color'] ?? '#FFFFFF';
      final cardColor = _parseColor(colorHex);

      return Card(
         color: cardColor.withOpacity(0.15),
         elevation: 0,
         shape: RoundedRectangleBorder(
               borderRadius: BorderRadius.circular(12),
               side: BorderSide(color: cardColor.withOpacity(0.3)),
         ),
         margin: EdgeInsets.zero,
         child: InkWell(
           onTap: () => _showDetailView(context, item, cardColor),
           borderRadius: BorderRadius.circular(12),
           child: Padding(
             padding: const EdgeInsets.all(10.0),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end, // Align status to right since code is removed
                    children: [
                        // Removed Code Container as requested
                        
                        Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                                color: cardColor.withOpacity(0.8),
                                borderRadius: BorderRadius.circular(4)
                            ),
                            child: Text(
                                item['status'] ?? '',
                                 style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold),
                                 maxLines: 1,
                                 overflow: TextOverflow.ellipsis,
                            ),
                        ),
                         const SizedBox(width: 2),
                        // 3-Dot Menu (Compact)
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: _buildCardMenu(theme, item, iconSize: 16),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item['ledger_address_name'] ?? 'Unknown',
                    style: theme.textTheme.titleSmall?.copyWith(fontSize: 13, fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                   const SizedBox(height: 2),
                  Text(
                    item['ledger_contact_name'] ?? '',
                    style: TextStyle(fontSize: 11, color: theme.hintColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  // Info Row - Compact
                  Row(
                    children: [
                      Text("Cost: ${item['expected_cost']}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 8),
                      Text("Days: ${item['expected_duration_signing']}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  
                  // Removed Spacer to compact layout
                  const SizedBox(height: 6),
                  
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          item['conversation'] ?? '',
                          style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic),
                          maxLines: 2, // Allow 2 lines for conversation
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                       const SizedBox(width: 4),
                       // Expand Icon
                       InkWell(
                         onTap: () => _showDetailView(context, item, cardColor),
                         child: Icon(Icons.fullscreen, color: theme.primaryColor, size: 18),
                       ),
                    ],
                  )
               ],
             ),
           ),
         ),
      );
  }

  Widget _buildCardMenu(ThemeData theme, dynamic item, {double iconSize = 20}) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      icon: Icon(Icons.more_vert, size: iconSize, color: theme.hintColor),
      onSelected: (value) {
        if (value == 'view') {
           // Handle View
             _showDetailView(context, item, theme.primaryColor);
        } else if (value == 'address') {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Address Contacts coming soon")));
        } else if (value == 'tag') {
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tag Users coming soon")));
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'view',
          child: Row(
            children: [
              Icon(Icons.visibility, size: 18, color: theme.primaryColor),
              const SizedBox(width: 8),
              const Text('View', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'address',
          child: Row(
            children: [
              Icon(Icons.contact_mail, size: 18, color: theme.primaryColor),
              const SizedBox(width: 8),
              const Text('Address Contacts', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'tag',
          child: Row(
            children: [
              Icon(Icons.person_add_alt_1, size: 18, color: theme.primaryColor),
              const SizedBox(width: 8),
              const Text('Tag Users', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  void _showDetailView(BuildContext context, dynamic item, Color cardColor) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                 // Handle
                 Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                
                // Header: Name & Status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item['ledger_address_name'] ?? 'Details',
                         style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                         maxLines: 2,
                         overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(6)
                        ),
                        child: Text(
                            item['status'] ?? '',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                
                // Content Grid with strict alignment
                _buildAlignedRow("Code", item['code']),
                _buildAlignedRow("Status", item['status']),
                _buildAlignedRow("Worktype", item['major_worktype']),
                _buildAlignedRow("Lead Src", item['lead_source_name']),
                _buildAlignedRow("Auth", item['auth_level']),
                _buildAlignedRow("Tagged", item['is_tagged'].toString()),
                _buildAlignedRow("Ledger Code", item['ledger_address_code']),
                _buildAlignedRow("Contact", item['ledger_contact_name']),
                _buildAlignedRow("Delivery", item['delivery_address_name']),
                _buildAlignedRow("Duration", "${item['expected_duration_signing']} Days"),
                _buildAlignedRow("Cost", "${item['expected_cost']}"),
                _buildAlignedRow("Conversation", item['conversation']),
                _buildAlignedRow("Created By", item['created_by']),
                _buildAlignedRow("Created At", item['created_at']),
                _buildAlignedRow("Updated By", item['updated_by']),
                _buildAlignedRow("Updated At", item['updated_at']),

                 const SizedBox(height: 10),
              ],
            ),
        ),
      );
  }

  // Helper for strictly aligned rows "Label : Value"
  Widget _buildAlignedRow(String label, String? value) {
    if (value == null || value.isEmpty || value == 'null') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100, // Fixed width for alignment
            child: Text(
              label, 
              style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)
            ),
          ),
          const Text(": ", style: TextStyle(color: Colors.grey, fontSize: 12)),
          Expanded(
            child: Text(
              value, 
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold), 
              maxLines: 5, // Allow more lines for conversation
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildInfoTag(ThemeData theme, String label, String value) {
      return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                  Text("$label: ", style: TextStyle(fontSize: 10, color: theme.hintColor)),
                  Text(value, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
              ],
          ),
      );
  }

  Color _parseColor(String colorString) {
    try {
      if (colorString.startsWith("#")) {
        return Color(int.parse(colorString.replaceFirst("#", "0xFF")));
      }
    } catch (_) {}
    return Colors.grey;
  }


  Widget _buildErrorView(ThemeData theme, SalesAnalysisProvider provider, {required bool hasError}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasError ? Icons.error_outline : Icons.info_outline,
              size: 64,
              color: hasError ? Colors.red : theme.disabledColor,
            ),
            const SizedBox(height: 16),
            Text(
              hasError ? 'Error Loading Data' : 'No records found',
              style: theme.textTheme.titleMedium?.copyWith(
                color: hasError ? Colors.red : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasError ? provider.errorMessage : 'No sales analysis data found.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            // Hide retry button if it's just 'No records found' (neutral state)
            if (hasError) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => provider.fetchLogs(refresh: true),
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
