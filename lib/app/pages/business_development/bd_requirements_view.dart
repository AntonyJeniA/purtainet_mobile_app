import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/bd_requirements_provider.dart';
import 'widgets/bd_requirements_filter_bar.dart';
import 'widgets/bd_requirements_list.dart';
import 'widgets/bd_requirements_grid.dart'; 
import 'add_bd_requirement_page.dart'; 

class BdRequirementsView extends StatefulWidget {
  const BdRequirementsView({super.key});

  @override
  State<BdRequirementsView> createState() => _BdRequirementsViewState();
}

class _BdRequirementsViewState extends State<BdRequirementsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BdRequirementsProvider>().fetchRequirements(refresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          // Filter Bar 
          BdRequirementsFilterBar(
            onRefresh: () => context.read<BdRequirementsProvider>().fetchRequirements(refresh: true),
          ),
          
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                 await context.read<BdRequirementsProvider>().fetchRequirements(refresh: true);
              },
              child: Consumer<BdRequirementsProvider>(
                builder: (context, provider, child) {
                  return provider.isListView 
                      ? const BdRequirementsList()
                      : const BdRequirementsGrid(); 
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
            heroTag: "req_view_toggle",
            onPressed: () {
               final provider = context.read<BdRequirementsProvider>();
               provider.setListView(!provider.isListView);
            },
            backgroundColor: Colors.white,
            foregroundColor: theme.primaryColor,
            child: Consumer<BdRequirementsProvider>(
              builder: (context, provider, _) {
                 return Icon(provider.isListView ? Icons.grid_view_rounded : Icons.view_list_rounded);
              },
            ),
          ),
          const SizedBox(height: 12),
          // Add New FAB
          FloatingActionButton(
            heroTag: "req_add_new",
            onPressed: () async {
               final result = await Navigator.push(
                 context, 
                 MaterialPageRoute(builder: (_) => const AddBdRequirementPage()),
               );
               
               if (result == true && context.mounted) {
                 context.read<BdRequirementsProvider>().fetchRequirements(refresh: true);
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
