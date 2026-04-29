import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/sales_leads_provider.dart';
import 'widgets/sales_leads_filter_bar.dart';
import 'widgets/sales_leads_list.dart';
import 'widgets/sales_leads_grid.dart'; 
import 'add_sales_lead_view.dart';
import 'summary_bd_view.dart'; 

class SalesLeadsView extends StatelessWidget {
  const SalesLeadsView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SalesLeadsProvider()..fetchLeads(),
      child: const _SalesLeadsViewContent(),
    );
  }
}

class _SalesLeadsViewContent extends StatefulWidget {
  const _SalesLeadsViewContent();

  @override
  State<_SalesLeadsViewContent> createState() => _SalesLeadsViewContentState();
}

class _SalesLeadsViewContentState extends State<_SalesLeadsViewContent> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          // Filter Bar 
          SalesLeadsFilterBar(
            onRefresh: () => context.read<SalesLeadsProvider>().fetchLeads(refresh: true),
          ),
          
          Expanded(
            child: RefreshIndicator(
               onRefresh: () async {
                  await context.read<SalesLeadsProvider>().fetchLeads(refresh: true);
               },
               child: Consumer<SalesLeadsProvider>(
                 builder: (context, provider, child) {
                   return provider.isListView 
                       ? const SalesLeadsList()
                       : const SalesLeadsGrid(); 
                 },
               ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // View Toggle FAB
          FloatingActionButton.small(
            heroTag: "leads_view_toggle",
            onPressed: () {
               final provider = context.read<SalesLeadsProvider>();
               provider.setListView(!provider.isListView);
            },
            backgroundColor: Colors.white,
            foregroundColor: theme.primaryColor,
            child: Consumer<SalesLeadsProvider>(
              builder: (context, provider, _) {
                 return Icon(provider.isListView ? Icons.grid_view_rounded : Icons.view_list_rounded);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Add New FAB
          FloatingActionButton(
            heroTag: "leads_add_new",
            onPressed: () async {
               final result = await Navigator.push(
                 context,
                 MaterialPageRoute(builder: (_) => const AddSalesLeadPage()),
               );
               if (result == true && context.mounted) {
                  Provider.of<SalesLeadsProvider>(context, listen: false).fetchLeads(refresh: true);
               }
            },
            backgroundColor: theme.primaryColor,
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
        ],
      ),
    );
  }
}
