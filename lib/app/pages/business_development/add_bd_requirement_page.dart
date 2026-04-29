import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/add_bd_requirement_provider.dart';

class AddBdRequirementPage extends StatelessWidget {
  const AddBdRequirementPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AddBdRequirementProvider(),
      child: const _AddBdRequirementContent(),
    );
  }
}

class _AddBdRequirementContent extends StatelessWidget {
  const _AddBdRequirementContent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<AddBdRequirementProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 0),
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
                    'Archives [Connecting Project Details]',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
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
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    // IT Project Checkbox
                    Row(
                      children: [
                        Text("IT Project", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                        Checkbox(
                          value: provider.isITProject,
                          onChanged: provider.setITProject,
                          activeColor: const Color(0xFF512B58),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),

                    // Billing Address Search
                    _buildAddressSearchField(
                      context,
                      label: "Billing details *",
                      hint: "Search Billing Address",
                      provider: provider,
                      isBilling: true,
                    ),

                    const SizedBox(height: 12),

                    // Delivery Address Search
                    _buildAddressSearchField(
                      context,
                      label: "Delivery address *",
                      hint: "Search Delivery Address",
                      provider: provider,
                      isBilling: false,
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Name Field
                    TextField(
                       controller: provider.nameController,
                       decoration: const InputDecoration(
                          labelText: "Project Name *",
                          border: OutlineInputBorder(),
                          isDense: true,
                       ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Short Name
                    TextField(
                       controller: provider.shortNameController,
                       decoration: const InputDecoration(
                          labelText: "Project Short Name (3-12 chars) *",
                          border: OutlineInputBorder(),
                          isDense: true,
                       ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // About
                    TextField(
                       controller: provider.aboutController,
                       maxLines: 3,
                       decoration: const InputDecoration(
                          labelText: "About Project *",
                          border: OutlineInputBorder(),
                          isDense: true,
                       ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      floatingActionButton: FloatingActionButton(
         backgroundColor: theme.primaryColor,
         onPressed: provider.isCreating 
            ? null 
            : () async {
                 final success = await provider.createRequirement();
                 if (success && context.mounted) {
                    Navigator.pop(context, true);
                 }
              },
         child: provider.isCreating 
            ? const CircularProgressIndicator(color: Colors.white) 
            : const Icon(Icons.check, color: Colors.white),
      ),
    );
  }



// ... actual update below ...
  Widget _buildAddressSearchField(
    BuildContext context, {
    required String label,
    required String hint,
    required AddBdRequirementProvider provider,
    required bool isBilling,
  }) {
    final results = isBilling ? provider.billingSearchResults : provider.deliverySearchResults;
    final controller = isBilling ? provider.billingSearchController : provider.deliverySearchController;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(0),
          child: Column(
             children: [
                TextField(
                   controller: controller,
                   decoration: InputDecoration(
                      hintText: hint,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: const OutlineInputBorder(),
                      suffixIcon: const Icon(Icons.search, color: Colors.grey),
                   ),
                   onChanged: (val) {
                      isBilling ? provider.searchBilling(val) : provider.searchDelivery(val);
                   },
                ),
                if (results.isNotEmpty)
                  Container(
                     constraints: const BoxConstraints(maxHeight: 200),
                     margin: const EdgeInsets.only(top: 0), 
                     decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        color: Colors.white,
                     ),
                     child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           // Header like Search Bar
                           Container(
                              width: double.infinity,
                              color: theme.primaryColor,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: const Text("Suggestions", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                           ),
                           Flexible(
                             child: ListView.builder(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                itemCount: results.length,
                                itemBuilder: (ctx, i) {
                                   final item = results[i];
                                   return Container(
                                      decoration: BoxDecoration(
                                         color: Colors.white,
                                         border: Border(bottom: BorderSide(color: Colors.grey.shade300, width: 0.5)),
                                      ),
                                      child: ListTile(
                                         dense: true,
                                         visualDensity: const VisualDensity(horizontal: 0, vertical: -4),
                                         title: Text(
                                            provider.getDisplayString(item), 
                                            style: const TextStyle(fontSize: 13, color: Colors.black87)
                                         ),
                                         onTap: () => isBilling ? provider.selectBillingAddress(item) : provider.selectDeliveryAddress(item),
                                      ),
                                   );
                                }
                             ),
                           ),
                        ],
                     ),
                  )
             ],
          ),
        )
      ],
    );
  }
}
