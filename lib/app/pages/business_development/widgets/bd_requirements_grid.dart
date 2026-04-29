import 'package:flutter/material.dart';
import '../bd_requirement_full_view_page.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/bd_requirements_provider.dart';

class BdRequirementsGrid extends StatelessWidget {
  const BdRequirementsGrid({super.key});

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
            ElevatedButton(
              onPressed: () => provider.fetchRequirements(refresh: true),
              child: const Text('Reload'),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 160, 
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: provider.requirements.length, 
      itemBuilder: (context, index) {
        final item = provider.requirements[index];
        return _buildGridCard(context, theme, item);
      },
    );
  }

  Widget _buildGridCard(BuildContext context, ThemeData theme, Map<String, dynamic> item) {
    const countBgColor = Color(0xFF2C1B4E);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15), 
        border: Border.all(color: Colors.black54, width: 1.2), // Standard Black54 Border
        boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           // Header Row: Count Badge (Top Right)
           Row(
             mainAxisAlignment: MainAxisAlignment.spaceBetween,
             children: [
               Expanded(
                 child: Text(
                    item['p_key'] ?? item['code'] ?? '',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                 ),
               ),
               Row(
                 mainAxisSize: MainAxisSize.min,
                 children: [
                    // + Button
                    InkWell(
                      onTap: () {},
                      child: Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.add, color: Colors.teal, size: 16),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () {
                         Navigator.push(
                           context,
                           MaterialPageRoute(builder: (_) => BdRequirementFullViewPage(projectData: item)),
                         );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        width: 24, height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: countBgColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                           item['req_count'] ?? '0',
                           style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                    ),
                 ],
               ),
             ],
           ),
           
           const SizedBox(height: 8),
           
           // Project Name
           Expanded(
             child: Text(
               item['name'] ?? 'Project Name', 
               style: theme.textTheme.titleMedium?.copyWith(
                   fontWeight: FontWeight.bold,
                   fontSize: 14,
                   color: Colors.black87,
               ),
               maxLines: 3,
               overflow: TextOverflow.ellipsis,
             ),
           ),
           
           const SizedBox(height: 8),

           // Date
           Text(
             item['updated_on'] ?? '',
             style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
           ),
        ],
      ),
    );
  }
}
