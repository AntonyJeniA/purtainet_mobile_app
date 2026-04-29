import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_leads_provider.dart';
import 'package:purta_i_net/app/pages/business_development/sales_leads/add_sales_lead_view.dart';

class SalesLeadsList extends StatelessWidget {
  const SalesLeadsList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<SalesLeadsProvider>();

    if (provider.isLoading && provider.leads.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.leads.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_late_outlined, size: 64, color: theme.disabledColor),
            const SizedBox(height: 16),
            Text('No records found', style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: provider.leads.length, 
      itemBuilder: (context, index) {
        final item = provider.leads[index];
        return _buildCard(context, theme, item);
      },
    );
  }

  Widget _buildCard(BuildContext context, ThemeData theme, Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300, width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          // Remove default gaps imposed by ListTile when using leading affinity
          listTileTheme: const ListTileThemeData(
            horizontalTitleGap: 0,
            minLeadingWidth: 0,
          ),
        ),
        child: Stack(
          children: [
            ExpansionTile(
              // TRICK: Use leading affinity and hide the leading icon.
              // This makes the 'trailing' slot effectively empty (since we pass null or it's unused),
              // removing the reserved trailing gap and allowing the title to extend fully to the right edge.
              controlAffinity: ListTileControlAffinity.leading,
              leading: const SizedBox.shrink(),

              // Left padding 4 (Minimal) to visually attach to left border
              // Right padding 0 allows text to extend fully
              tilePadding: const EdgeInsets.fromLTRB(4, 0, 0, 0), 
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              iconColor: Colors.transparent, 
              collapsedIconColor: Colors.transparent, 
              trailing: null, // Ensure strict null to avoid any default chevron logic taking space

              title: Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Row 1: Source | Company
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            item['lead_source'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 24), // Added padding to prevent overlap with Menu
                            child: Text(
                              item['company_name'] ?? '',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Row 2: Remarks | Contact
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(
                           child: Text(
                             item['remarks'] ?? '',
                             style: const TextStyle(fontSize: 12, color: Colors.black87),
                             maxLines: 1, overflow: TextOverflow.ellipsis,
                           ),
                         ),
                         const SizedBox(width: 8),
                         Padding(
                           padding: const EdgeInsets.only(right: 24), // Align with Company Name
                           child: Text(
                              item['contact_no'] ?? '',
                              style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold),
                           ),
                         ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Row 3: Email | Updated
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                         Expanded(
                           child: Text(
                             item['email_id'] ?? '',
                             style: const TextStyle(fontSize: 12, color: Colors.black87),
                             maxLines: 1, overflow: TextOverflow.ellipsis,
                           ),
                         ),
                         const SizedBox(width: 8),
                         Text(
                            item['updated_at'] ?? '',
                            style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold),
                         ),
                         // Arrow fits in the last 24px reserved space, keeping it aligned with menu column
                         const SizedBox(width: 4),
                         const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.black54),
                      ],
                    ),
                  ],
                ),
              ),
              children: [
                 const Divider(height: 1, color: Colors.black12),
                 const SizedBox(height: 12),
                 _buildDetailItem("Location", item['location']),
                 _buildDetailItem("Company Type", item['company_type']),
                 _buildDetailItem("Web Link", item['weblink']),
                 _buildDetailItem("Designation", item['designation']),
                 _buildDetailItem("Created By", item['created_by']),
                 _buildDetailItem("Created At", item['created_at']),
                 _buildDetailItem("Updated By", item['updated_by']),
              ],
            ),
            
            // Positioned Controls Column (Menu & Arrow)
            Positioned(
              top: 4,
              right: 0,
              bottom: 4,
              child: SizedBox(
                width: 28,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top: Menu
                    SizedBox(
                      height: 28,
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.more_vert, size: 20, color: Colors.black54),
                        onSelected: (value) async {
                           if (value == 'view') {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AddSalesLeadPage(viewCode: item['code'] ?? '')),
                              );
                              if (result == true && context.mounted) {
                                 Provider.of<SalesLeadsProvider>(context, listen: false).fetchLeads(refresh: true);
                              }
                           }
                        },
                        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                          const PopupMenuItem<String>(
                            value: 'view',
                            child: Text('View'),
                          ),
                        ],
                      ),
                    ),
                    // Bottom: Arrow space handled by absolute positioning below
                  ],
                ),
              ),
            ),
            
            // Explicitly Positioned Arrow removed - now integrated in title row to prevent moving down on expand
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String? value) {
     if (value == null || value.isEmpty) return const SizedBox.shrink();
     return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
              SizedBox(width: 100, child: Text("$label:", style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.bold))),
              Expanded(child: Text(value, style: const TextStyle(fontSize: 12, color: Colors.black87))),
           ],
        ),
     );
  }

  // Helper skipped as we removed _buildDetailRow usage
}
