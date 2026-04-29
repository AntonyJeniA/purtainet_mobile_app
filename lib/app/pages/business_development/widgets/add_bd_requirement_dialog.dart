import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/add_bd_requirement_provider.dart';

class AddBdRequirementDialog extends StatelessWidget {
  const AddBdRequirementDialog({super.key});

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

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)), // Square corners
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        width: 600, // Fixed width for desktop feel
        // height: 600, // Let it wrap content
        color: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(0xFF512B58), // Deep Purple
              child: Row(
                children: [
                  const Icon(Icons.help_outline, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Archives [Connecting Project Details]',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  InkWell(onTap: () {}, child: const Icon(Icons.check_box_outline_blank, color: Colors.white, size: 20)),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // IT Project Checkbox
                    Row(
                      children: [
                        Text("IT Project", style: _labelStyle()),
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
                      color: const Color(0xFFFFF9C4), // Yellow
                      provider: provider,
                      isBilling: true,
                    ),

                    const SizedBox(height: 12),

                    // Delivery Address Search
                    _buildAddressSearchField(
                      context,
                      label: "Delivery Address *",
                      hint: "Search Delivery Address",
                      color: Colors.white,
                      provider: provider,
                      isBilling: false,
                    ),

                    const SizedBox(height: 12),

                    // Project Name
                    Text("Project Name *", style: _labelStyle()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: provider.nameController,
                      decoration: _inputDecoration("Enter Project Name"),
                    ),

                    const SizedBox(height: 12),

                    // Short Name
                    Text("Project Short Name (between 3 to 12 Character ) *", style: _labelStyle()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: provider.shortNameController,
                      decoration: _inputDecoration("Enter Project Short Name Key"),
                    ),

                    const SizedBox(height: 12),

                    // About Project
                    Text("About project *", style: _labelStyle()),
                    const SizedBox(height: 6),
                    TextField(
                      controller: provider.aboutController,
                      maxLines: 4,
                      decoration: _inputDecoration("Enter About project"),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Buttons
            Container(
              padding: const EdgeInsets.all(16),
              color: const Color(0xFF512B58),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      // Handle Create
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    child: const Text("Create"),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    child: const Text("Close"),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildAddressSearchField(
      BuildContext context, {
      required String label,
      required String hint,
      required Color color,
      required AddBdRequirementProvider provider,
      required bool isBilling,
  }) {
    final selected = isBilling ? provider.selectedBillingAddress : provider.selectedDeliveryAddress;
    final results = isBilling ? provider.billingSearchResults : provider.deliverySearchResults;
    final isSearching = isBilling ? provider.isSearchingBilling : provider.isSearchingDelivery;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle()),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
             return Column(
               children: [
                 Row(
                   children: [
                     Expanded(
                       child: Container(
                         height: 36, // Compact height
                         decoration: BoxDecoration(
                           color: color,
                           border: Border.all(color: Colors.grey.shade400),
                           borderRadius: const BorderRadius.horizontal(left: Radius.circular(2)),
                         ),
                         alignment: Alignment.centerLeft,
                         padding: const EdgeInsets.symmetric(horizontal: 10),
                         child: selected != null
                             ? Row(
                                 children: [
                                   Expanded(child: Text(selected['Name'] ?? selected['MaintenanceName'] ?? '', overflow: TextOverflow.ellipsis)),
                                   InkWell(
                                     onTap: () => isBilling ? provider.clearBillingSelection() : provider.clearDeliverySelection(),
                                     child: const Icon(Icons.close, size: 16),
                                   )
                                 ],
                               )
                             : TextField(
                                 decoration: InputDecoration(
                                   hintText: hint,
                                   hintStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                   border: InputBorder.none,
                                   contentPadding: const EdgeInsets.only(bottom: 12),
                                 ),
                                 onChanged: (val) {
                                   if (isBilling) {
                                     provider.searchBilling(val);
                                   } else {
                                     provider.searchDelivery(val);
                                   }
                                 },
                               ),
                       ),
                     ),
                     // Search Button
                     Container(
                       height: 36,
                       width: 40,
                       decoration: const BoxDecoration(
                         color: Color(0xFF512B58),
                         borderRadius: BorderRadius.horizontal(right: Radius.circular(2)),
                       ),
                       child: const Icon(Icons.search, color: Colors.white, size: 20),
                     ),
                   ],
                 ),
                 
                 // Dropdown Results
                 if ((results.isNotEmpty || isSearching) && selected == null)
                   Container(
                     constraints: const BoxConstraints(maxHeight: 200),
                     margin: const EdgeInsets.only(top: 2),
                     decoration: BoxDecoration(
                       border: Border.all(color: Colors.grey.shade300),
                       color: Colors.white,
                       boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                     ),
                     child: isSearching 
                         ? const LinearProgressIndicator() 
                         : ListView.builder(
                             shrinkWrap: true,
                             itemCount: results.length,
                             itemBuilder: (context, index) {
                               final item = results[index];
                               return ListTile(
                                 dense: true,
                                 title: Text(item['Name'] ?? item['MaintenanceName'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                 subtitle: Text(item['address'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                                 onTap: () {
                                    if (isBilling) {
                                      provider.selectBillingAddress(item);
                                    } else {
                                      provider.selectDeliveryAddress(item);
                                    }
                                 },
                               );
                             },
                           ),
                   )
               ],
             );
          },
        )
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      isDense: true,
      border: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(2),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(2),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF512B58)),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  TextStyle _labelStyle() {
    return const TextStyle(
      color: Color(0xFF512B58), // Deep purple for labels
      fontWeight: FontWeight.bold,
      fontSize: 13,
    );
  }
}
