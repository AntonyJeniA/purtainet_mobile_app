import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/contact_provider.dart';
import '../contact_detail_view.dart';
import '../contact_edit_view.dart';
import '../../../core/helpers/fuctions/toast_helper.dart';

class MobileContactGridItem extends StatelessWidget {
  final dynamic item;

  const MobileContactGridItem({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
      final name = item['username']?.toString() ?? 'No Name';
      final phone = item['phone_no']?.toString() ?? '';
      final email = item['email']?.toString() ?? '';

      return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Stack(
            children: [
               Center( // Re-wrap in Center
                 child: Container(
                   width: double.infinity, // Ensure full width for centering
                   padding: const EdgeInsets.all(12),
                   child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center, // Horizontal styling
                      mainAxisSize: MainAxisSize.min, 
                      children: [
                          CircleAvatar(
                              radius: 22, 
                              backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                              child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 18)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            name, 
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            maxLines: 1, 
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          if (phone.isNotEmpty) Text(phone, style: const TextStyle(fontSize: 13, color: Colors.grey), textAlign: TextAlign.center),
                          if (email.isNotEmpty) Text(email, style: const TextStyle(fontSize: 12, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                      ],
                   ),
                 ),
               ),
              Positioned(
                 left: 0, // Moved to left
                 top: 0,
                 child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: const Icon(Icons.more_vert, color: Colors.grey, size: 20),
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
              )
            ],
          ),
      );
  }
}
