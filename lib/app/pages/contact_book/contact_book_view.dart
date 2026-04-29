import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/contact_provider.dart';
import 'widgets/mobile_contact_view.dart';
import 'widgets/contact_filter_bar.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'contact_add_view.dart';
import 'contact_import_view.dart';

class ContactBookView extends StatefulWidget {
  const ContactBookView({super.key});

  @override
  State<ContactBookView> createState() => _ContactBookViewState();
}

class _ContactBookViewState extends State<ContactBookView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final provider = Provider.of<ContactProvider>(context, listen: false);
    await provider.fetchContacts(refresh: true);
  }

  bool _isSyncing = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contactProvider = Provider.of<ContactProvider>(context);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: theme.colorScheme.surface,
          appBar: isMobile
              ? null
              : AppBar(
                  title: Text('Contact Book (${contactProvider.totalCount})'),
                ),
          body: Column(
            children: [
              ContactFilterBar(
                onRefresh: _loadData,
              ),
              Expanded(
                child: contactProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : contactProvider.errorMessage.isNotEmpty
                        ? Center(child: Text('Error: ${contactProvider.errorMessage}'))
                        : MobileContactView(
                            contactList: contactProvider.contacts,
                            isListView: contactProvider.isListView,
                            onRefresh: _loadData,
                            totalCount: contactProvider.totalCount,
                            onToggleView: (val) {
                              contactProvider.toggleView(val);
                            },
                          ),
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // SYNC BUTTON - Manual Trigger
              FloatingActionButton.small(
                heroTag: 'syncBtn',
                onPressed: _isSyncing ? null : () async {
                  setState(() {
                    _isSyncing = true;
                  });

                  try {
                    const syncChannel = MethodChannel('com.mnsp.purtainetapp/sync');
                    
                    // Collect all NAMES currently visible in the contact book 
                    // This allows the native side to do a "Smart Check"
                    final contactProvider = Provider.of<ContactProvider>(context, listen: false);
                    final existingNames = contactProvider.contacts.map((e) => 
                      (e['username'] ?? e['name'] ?? '').toString()).toList();

                    final result = await syncChannel.invokeMapMethod<String, dynamic>(
                      'manualSync', 
                      {'existingNames': existingNames}
                    );
                    
                    if (mounted) {
                      setState(() {
                        _isSyncing = false;
                      });
                    }

                    if (result != null) {
                      final int successs = result['success'] ?? 0;
                      final int failed = result['failed'] ?? 0;
                      final int alreadyExists = result['alreadyExists'] ?? 0;
                      final int deletedExists = result['deletedExists'] ?? 0;
                      final List<dynamic> successNames = result['successNames'] ?? [];
                      final List<dynamic> existingNamesResult = result['existingNames'] ?? [];
                      final List<dynamic> deletedNames = result['deletedNames'] ?? [];
                      final List<dynamic> errorList = result['errorList'] ?? [];

                      // AUTO-REFRESH: Start loading data in background immediately
                      Future.delayed(const Duration(milliseconds: 500), () => _loadData());

                      // Show Premium Result Summary
                      if (mounted) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _showPremiumSummary(
                            context, 
                            successs, 
                            failed, 
                            alreadyExists, 
                            deletedExists, 
                            successNames, 
                            existingNamesResult, 
                            deletedNames,
                            errorList,
                          );
                        });
                      }
                    }
                  } catch (e) {
                    if (mounted) {
                      setState(() => _isSyncing = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Sync Error: ${e.toString()}")),
                      );
                    }
                  }
                },
                backgroundColor: _isSyncing ? Colors.grey : Colors.blue,
                foregroundColor: Colors.white,
                child: const Icon(Icons.sync_rounded, size: 22),
              ),
              const SizedBox(height: 12),
              // ... rest of FABs
              // IMPORT BUTTON - Redesigned
              FloatingActionButton.small(
                heroTag: 'importBtn',
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ContactImportView()),
                  );
                  
                  if (result == true) {
                    _loadData();
                  }
                },
                backgroundColor: Colors.white,
                foregroundColor: theme.primaryColor,
                child: const Icon(Icons.import_contacts_rounded, size: 20),
              ),
              const SizedBox(height: 12),
              // ADD NEW BUTTON
              FloatingActionButton(
                heroTag: 'addBtn',
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ContactAddView()),
                  );
                  
                  if (result == true) {
                    _loadData();
                  }
                },
                backgroundColor: theme.primaryColor,
                child: const Icon(Icons.add, color: Colors.white, size: 30),
              ),
            ],
          ),
        ),
        if (_isSyncing)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text("Syncing Phone Contacts...", style: TextStyle(fontWeight: FontWeight.bold)),
                      Text("Please wait, this may take a moment.", style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showPremiumSummary(
    BuildContext context, 
    int success, int failed, int existing, int deleted, 
    List<dynamic> newNames, List<dynamic> oldNames, List<dynamic> delNames,
    List<dynamic> errorList
  ) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(success > 0 ? Icons.check_circle_outline : Icons.sync, 
                         color: success > 0 ? Colors.green : Colors.blue, size: 28),
                    const SizedBox(width: 8),
                    const Text("Sync Summary", 
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 16),
                // Stats Grid (Compact)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.8,
                  children: [
                    _compactStat("New", success, Colors.green, Icons.add),
                    _compactStat("Trash", deleted, Colors.orange, Icons.delete_outline),
                    _compactStat("Exist", existing, Colors.grey, Icons.history),
                    _compactStat("Fail", failed, Colors.red, Icons.error_outline),
                  ],
                ),
                
                if (newNames.isNotEmpty || oldNames.isNotEmpty || delNames.isNotEmpty || errorList.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (newNames.isNotEmpty)
                            _smallSection("✅ Successfully Added:", newNames, Colors.green),
                          if (delNames.isNotEmpty)
                            _smallSection("🗑️ In Deleted List:", delNames, Colors.orange),
                          if (oldNames.isNotEmpty)
                            _smallSection("ℹ️ Existed or Duplicate:", oldNames, Colors.blueGrey),
                          
                          if (errorList.isNotEmpty) ...[
                            const Text("❌ Failed Reasons:", 
                               style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.red)),
                            const SizedBox(height: 4),
                            // Group reasons from List
                            () {
                              final Map<String, List<String>> grouped = {};
                              for (var err in errorList) {
                                final Map<dynamic, dynamic> e = err as Map<dynamic, dynamic>;
                                final String name = e['name']?.toString() ?? 'Unknown';
                                final String reason = e['reason']?.toString() ?? 'Failed';
                                grouped.putIfAbsent(reason, () => []).add(name);
                              }
                              
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: grouped.entries.map((group) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text("${group.value.length} contacts: ${group.key}", 
                                          style: TextStyle(fontSize: 10, color: Colors.red.shade700, fontStyle: FontStyle.italic, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 2),
                                        Text(group.value.join(", "), 
                                          style: const TextStyle(fontSize: 9, color: Colors.black54)),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              );
                            }(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("CLOSE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _compactStat(String label, int value, Color color, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(height: 2),
          Text(value.toString(), style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
          Text(label, style: TextStyle(fontSize: 8, color: color.withOpacity(0.8))),
        ],
      ),
    );
  }

  Widget _smallSection(String title, List<dynamic> names, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: color)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: names.map((n) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.05),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(n.toString(), style: TextStyle(fontSize: 9, color: color)),
          )).toList(),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
    );
  }

  Widget _nameTag(String name, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Text(name, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildStatBadge(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color.withOpacity(0.7)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
