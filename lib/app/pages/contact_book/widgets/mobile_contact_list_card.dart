import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/contact_provider.dart';
import '../contact_detail_view.dart';
import '../contact_edit_view.dart';
import '../../../core/helpers/fuctions/toast_helper.dart';

class MobileContactListCard extends StatelessWidget {
  final dynamic item;

  const MobileContactListCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
      final name = item['username']?.toString() ?? 'No Name';
      final phone = item['phone_no']?.toString() ?? '';
      final email = item['email']?.toString() ?? '';

      return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                      Row(
                          children: [
                              CircleAvatar(
                                  radius: 18, // Slightly larger
                                  backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 16)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                  child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)) // Increased font
                              ),
                              // Menu Button
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(Icons.more_vert, color: Colors.grey),
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'view', child: Text('View')),
                                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  const PopupMenuItem(value: 'remove', child: Text('Remove')),
                                ],
                                onSelected: (val) async {
                                  final provider = Provider.of<ContactProvider>(context, listen: false);
                                  final id = item['contact_id']?.toString() ?? '';

                                  if (val == 'view') {
                                     Navigator.push(
                                       context,
                                       MaterialPageRoute(builder: (_) => ContactDetailView(contactData: Map<String, dynamic>.from(item))),
                                     );
                                  } else if (val == 'edit') {
                                     final data = Map<String, dynamic>.from(item);
                                     data['contact_id'] = id; 
                                     
                                     final refresh = await Navigator.push(
                                       context,
                                       MaterialPageRoute(builder: (_) => ContactEditView(contactData: data)),
                                     );
                                     if (refresh == true) {
                                        provider.fetchContacts(refresh: true);
                                     }
                                  } else if (val == 'remove') {
                                    final bool? confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Contact'),
                                        content: const Text('Are you sure you want to remove this contact?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirm == true && id.isNotEmpty) {
                                      final result = await provider.removeContact(id);
                                      if (context.mounted) {
                                        if (result['success']) {
                                          ToastHelper.showSuccess(context, result['message']);
                                          provider.fetchContacts(refresh: true);
                                        } else {
                                          ToastHelper.showError(context, result['message']);
                                        }
                                      }
                                    }
                                  }
                                },
                              ),
                          ],
                      ),
                      // Removed Divider
                      const SizedBox(height: 8),
                      if (phone.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                  children: [
                                      const Icon(Icons.phone, size: 16, color: Colors.grey),
                                      const SizedBox(width: 8),
                                      Text(phone, style: const TextStyle(fontSize: 15)), // Increased font
                                  ],
                              ),
                          ),
                      if (email.isNotEmpty)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                  children: [
                                      const Icon(Icons.email, size: 16, color: Colors.grey),
                                      const SizedBox(width: 8),
                                      Text(email, style: const TextStyle(fontSize: 15)), // Increased font
                                  ],
                              ),
                          ),
                  ],
              ),
          ),
      );
  }
}
