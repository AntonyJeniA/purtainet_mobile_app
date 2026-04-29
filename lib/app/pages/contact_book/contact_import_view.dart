import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';
import '../../providers/contact_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';

class ContactImportView extends StatefulWidget {
  const ContactImportView({super.key});

  @override
  State<ContactImportView> createState() => _ContactImportViewState();
}

class _ContactImportViewState extends State<ContactImportView> {
  List<Contact> _contacts = [];
  List<Contact> _filteredContacts = [];
  final Set<String> _selectedIds = {};
  bool _isLoading = true;
  bool _permissionDenied = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    if (!await FlutterContacts.requestPermission(readonly: true)) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
      });
      return;
    }

    try {
      final contacts = await FlutterContacts.getContacts(
        withProperties: true, 
        withPhoto: false,
      );
      
      final validContacts = contacts.where((c) => c.phones.isNotEmpty).toList();

      setState(() {
        _contacts = validContacts;
        _filteredContacts = validContacts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ToastHelper.showError(context, 'Error fetching contacts: $e');
      }
    }
  }

  void _filterContacts(String query) {
    setState(() {
      _filteredContacts = _contacts
          .where((c) => c.displayName.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  void _toggleSelection(String? id) {
    if (id == null) return;
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<ContactProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // SELECT ALL FAB
          FloatingActionButton.small(
            heroTag: 'selectAllFAB',
            onPressed: () {
              setState(() {
                if (_selectedIds.length == _filteredContacts.length && _filteredContacts.isNotEmpty) {
                  _selectedIds.clear();
                } else {
                  for (var c in _filteredContacts) {
                    if (c.id != null) _selectedIds.add(c.id);
                  }
                }
              });
            },
            backgroundColor: Colors.white,
            child: Icon(
              _selectedIds.length == _filteredContacts.length && _filteredContacts.isNotEmpty 
                  ? Icons.check_circle 
                  : Icons.radio_button_unchecked,
              color: theme.primaryColor,
            ),
          ),
          const SizedBox(height: 12),
          // IMPORT FAB
          if (_selectedIds.isNotEmpty)
            FloatingActionButton.extended(
                heroTag: 'performImportFAB',
                onPressed: provider.isLoading ? null : () {
                  final selectedList = _contacts.where((c) => _selectedIds.contains(c.id)).toList();
                  _showConfirmDialog(selectedList);
                },
                backgroundColor: theme.primaryColor,
                label: Text('Import (${_selectedIds.length})', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                icon: provider.isLoading 
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.sync, color: Colors.white),
              ),
        ],
      ),
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER (44px) - EXACT MATCH FOR NEW TICKET PAGE
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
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
                    'Import from Phone',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),

          // SEARCH BAR
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.primaryColor.withOpacity(0.05),
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterContacts,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search by name...',
                prefixIcon: Icon(Icons.search, color: theme.primaryColor, size: 20),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.primaryColor),
                ),
              ),
            ),
          ),

          // CONTACT LIST WITH PULL TO REFRESH
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _permissionDenied
                    ? _buildPermissionDenied()
                    : _filteredContacts.isEmpty
                        ? const Center(child: Text('No contacts found'))
                        : RefreshIndicator(
                            onRefresh: _fetchContacts,
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: _filteredContacts.length,
                              itemBuilder: (context, index) {
                                final contact = _filteredContacts[index];
                                final phone = contact.phones.isNotEmpty ? contact.phones.first.number : 'No number';
                                final isSelected = _selectedIds.contains(contact.id);

                                return InkWell(
                                  onTap: () => _toggleSelection(contact.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      border: Border(bottom: BorderSide(color: Colors.grey[100]!)),
                                      color: isSelected ? theme.primaryColor.withOpacity(0.05) : Colors.transparent,
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: isSelected ? theme.primaryColor : theme.primaryColor.withOpacity(0.1),
                                          child: Text(
                                            contact.displayName.isNotEmpty ? contact.displayName[0].toUpperCase() : '?',
                                            style: TextStyle(
                                              color: isSelected ? Colors.white : theme.primaryColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                contact.displayName,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                phone,
                                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          isSelected ? Icons.check_circle : Icons.circle_outlined,
                                          color: isSelected ? theme.primaryColor : Colors.grey[300],
                                          size: 24,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionDenied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Permission Denied',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Purta needs access to your contacts to import them. Please enable this in your phone settings.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchContacts,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmDialog(List<Contact> selected) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Contacts'),
        content: Text('Are you sure you want to import ${selected.length} contacts to your Purta account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performImport(selected);
            },
            child: const Text('Yes, Import'),
          ),
        ],
      ),
    );
  }

  Future<void> _performImport(List<Contact> selected) async {
    final provider = context.read<ContactProvider>();
    
    // Prepare the JSON data for the API
    final List<Map<String, dynamic>> contactData = selected.map((c) => {
      "username": c.displayName,
      "phone_no": c.phones.isNotEmpty ? c.phones.first.number : "",
      "email": c.emails.isNotEmpty ? c.emails.first.address : "",
      "original_id": c.id
    }).toList();

    ToastHelper.showSuccess(context, 'Starting bulk import of ${selected.length} contacts...');
    
    final result = await provider.importMultipleContacts(contactData);
    
    if (mounted) {
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message']);
        Navigator.pop(context, true);
      } else {
        // Special Handling for "API Not Found" to show the USER it's a backend pending task
        if (result['message'].contains('404')) {
           _showBackendPendingDialog(selected.length);
        } else {
           ToastHelper.showError(context, result['message']);
        }
      }
    }
  }

  void _showBackendPendingDialog(int count) {
     showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.developer_mode, color: Colors.orange),
            SizedBox(width: 8),
            Text('Backend Required'),
          ],
        ),
        content: Text('Frontend is READY! We have prepared the data for $count contacts.\n\nHowever, Jenny needs to create the "bulk_import" API on the server before this can be saved to the database.\n\nPlease show this to your manager.'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context), 
            child: const Text('OK, I Understand')
          ),
        ],
      ),
    );
  }
}
