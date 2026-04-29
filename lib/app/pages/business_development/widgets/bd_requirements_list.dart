import 'package:flutter/material.dart';
import '../bd_requirement_full_view_page.dart';
import 'package:purta_i_net/app/pages/business_development/project_requirements_page.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/bd_requirements_provider.dart';

class BdRequirementsList extends StatelessWidget {
  const BdRequirementsList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<BdRequirementsProvider>();

    if (provider.isLoading && provider.requirements.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.requirements.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_late_outlined, size: 64, color: theme.disabledColor),
            const SizedBox(height: 16),
            Text('No requirements found', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => provider.fetchRequirements(refresh: true),
              child: const Text('Reload'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: provider.requirements.length, 
      itemBuilder: (context, index) {
        final item = provider.requirements[index];
        return _buildCard(context, theme, item);
      },
    );
  }

  Widget _buildCard(BuildContext context, ThemeData theme, Map<String, dynamic> item) {
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15), 
        border: Border.all(color: Colors.black54, width: 1.2),
        boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: Stack(
          children: [
            ExpansionTile(
              tilePadding: const EdgeInsets.fromLTRB(12, 8, 48, 0), // Right padding reserves space for controls
              childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              trailing: const SizedBox.shrink(),
              title: Column(
                   crossAxisAlignment: CrossAxisAlignment.start,
                   children: [
                      // Project Name
                      Text(
                        item['name'] ?? 'Project Name', 
                        style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Meta Row (Key | Date)
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (item['p_key'] != null || item['code'] != null)
                             Text(
                               item['p_key'] ?? item['code'] ?? '',
                               style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                             ),
                          
                          if ((item['p_key'] != null || item['code'] != null) && item['updated_on'] != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Text("|", style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                            ),

                          if (item['updated_on'] != null)
                             Text(
                               item['updated_on'],
                               style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                             ),
                        ],
                      )
                   ],
                 ),
              
              children: [
                 const Divider(height: 1, color: Colors.black12),
                 const SizedBox(height: 12),
                 _buildDetailRow("Billing Address", item['billing_name']),
                 _buildDetailRow("Delivery Address", item['delivery_name']),
                 _buildDetailRow("Description", item['details']),
                 _buildDetailRow("Added By", item['added_by']), 
                 _buildDetailRow("Completed", item['completed']), 
                 const SizedBox(height: 12),
              ],
            ),

            // Top Right Controls (Absolute Position)
            Positioned(
              top: 8,
              right: 4, // 4px from right edge
              child: Column(
                 crossAxisAlignment: CrossAxisAlignment.end,
                 children: [
                   // Top Right Expand Icon
                   const IgnorePointer(
                     child: Icon(Icons.keyboard_arrow_down, color: Colors.black87, size: 24)
                   ),
                   
                   const SizedBox(height: 2),

                   // Actions
                   Row(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                        // + Button
                        InkWell(
                          onTap: () {
                             Navigator.push(context, MaterialPageRoute(builder: (_) => ProjectRequirementsPage(projectData: item)));
                          },
                          child: Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.primaryColor),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(Icons.add, color: theme.primaryColor, size: 16),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Count
                        InkWell(
                          onTap: () {
                             Navigator.push(
                               context,
                               MaterialPageRoute(builder: (_) => BdRequirementFullViewPage(projectData: item)),
                             );
                          },
                          child: Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                              color: theme.primaryColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                               item['req_count'] ?? '0',
                               style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ),
                     ],
                   )
                 ],
               ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    // Show row even if value is null, just show empty string
    final displayValue = value ?? ""; 
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              "$label:",
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              displayValue,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
