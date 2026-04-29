import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_leads_provider.dart';
import 'package:purta_i_net/app/pages/business_development/sales_leads/add_sales_lead_view.dart';

class SalesLeadsGrid extends StatelessWidget {
  const SalesLeadsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<SalesLeadsProvider>();

    if (provider.isLoading && provider.leads.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.leads.isEmpty) {
      return const Center(child: Text('No records found'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
         crossAxisCount: 2,
         childAspectRatio: 0.85, 
         crossAxisSpacing: 10,
         mainAxisSpacing: 10,
      ),
      itemCount: provider.leads.length, 
      itemBuilder: (context, index) {
        final item = provider.leads[index];
        return _buildGridCard(context, theme, item);
      },
    );
  }
  
  Widget _buildGridCard(BuildContext context, ThemeData theme, Map<String, dynamic> item) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),  // More rounded
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 4)) // Softer shadow
        ]
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                  // Company Name (Title)
                  Padding(
                    padding: const EdgeInsets.only(right: 24.0), // Space for Menu
                    child: Text(
                      item['company_name'] ?? 'Unknown Company',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87), // Larger Title
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Colors.black12),
                  const SizedBox(height: 8),
                  
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         _buildInfoRow(theme, Icons.person_outline, item['contact_person'] ?? ''),
                         _buildInfoRow(theme, Icons.phone_outlined, item['contact_number'] ?? item['contact_no'] ?? ''),
                         _buildInfoRow(theme, Icons.email_outlined, item['email_id'] ?? ''),
                         const Spacer(), // Push Updated date to bottom
                         _buildInfoRow(theme, Icons.calendar_today_outlined, item['updated_at'] ?? '', isFooter: true),
                      ],
                    ),
                  ),
               ],
            ),
          ),
          
          // Menu
          Positioned(
             top: 4,
             right: 0,
             child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert, size: 22, color: Colors.black54),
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
                itemBuilder: (context) => [
                   const PopupMenuItem(
                      value: 'view',
                      child: Text('View'),
                   )
                ],
             ),
          )
        ],
      ),
    );
  }

  Widget _buildInfoRow(ThemeData theme, IconData icon, String text, {bool isFooter = false}) {
     if (text.isEmpty) return const SizedBox.shrink();
     return Padding(
       padding: const EdgeInsets.symmetric(vertical: 3.0),
       child: Row(
         children: [
            Icon(icon, size: 16, color: isFooter ? Colors.grey[500] : theme.primaryColor.withOpacity(0.7)), // Styled Icons
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                 text,
                 style: TextStyle(
                    fontSize: isFooter ? 11 : 13, // Larger Content Font
                    color: isFooter ? Colors.grey[600] : Colors.black87,
                    fontWeight: isFooter ? FontWeight.normal : FontWeight.w400
                 ),
                 maxLines: 1,
                 overflow: TextOverflow.ellipsis,
              ),
            )
         ],
       ),
     );
  }
}
