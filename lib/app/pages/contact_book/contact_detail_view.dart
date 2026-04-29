import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/contact_provider.dart';
import '../tickets_page/feedback_page.dart';
import '../../../utils/native_launcher.dart'; // Using internal launcher to bypass plugin issues

class ContactDetailView extends StatefulWidget {
  final Map<String, dynamic> contactData;

  const ContactDetailView({super.key, required this.contactData});

  @override
  State<ContactDetailView> createState() => _ContactDetailViewState();
}

class _ContactDetailViewState extends State<ContactDetailView> {
  Map<String, dynamic>? _fullData;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchDetails();
    });
  }

  Future<void> _fetchDetails() async {
    final id = widget.contactData['contact_id']?.toString() ?? 
               widget.contactData['id']?.toString() ?? '';
    if (id.isNotEmpty) {
      final result = await context.read<ContactProvider>().fetchContactDetails(id);
      if (mounted && result['success']) {
        setState(() {
          _fullData = result['data'];
        });
      }
    }
  }

  Future<void> _makeCall(String phone) async {
    if (phone == 'N/A' || phone.isEmpty) return;
    
    try {
      // Use internal NativeLauncher which uses manual Android Intents
      // This is more reliable than the url_launcher package on this device
      final bool success = await NativeLauncher.openUrl('tel:$phone');
      if (!success && mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open Dialer. Manual dial: $phone')),
        );
      }
    } catch (e) {
      debugPrint('Call Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _makeVideoCall(String phone) async {
    if (phone == 'N/A' || phone.isEmpty) return;

    try {
      // Clean phone number (keep only digits)
      String cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      
      // WhatsApp requires international format (e.g., 91XXXXXXXXXX)
      // If it's a 10-digit number, we assume it's an Indian number and add 91
      if (cleanPhone.length == 10) {
        cleanPhone = '91$cleanPhone';
      }
      
      final String url = 'https://wa.me/$cleanPhone';
      
      final bool success = await NativeLauncher.openUrl(url);
      if (!success && mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch WhatsApp')),
        );
      }
    } catch (e) {
      debugPrint('Video Call Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
      final theme = Theme.of(context);
      final provider = context.watch<ContactProvider>();
      
      // Use full data if available, otherwise fallback to passed data
      final data = _fullData ?? widget.contactData;
      
      final name = data['username']?.toString() ?? data['name']?.toString() ?? 'N/A';
      final phone = data['phone_no']?.toString() ?? 'N/A';
      final email = data['email']?.toString() ?? 'N/A';

      return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              // CUSTOM COMPACT HEADER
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
                        'Contact Details',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      onSelected: (value) {
                         if (value == 'feedback') {
                           Navigator.push(
                             context,
                              MaterialPageRoute(builder: (context) => const FeedbackPage()),
                           );
                         }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'feedback',
                          child: Row(
                            children: [
                              Icon(Icons.feedback_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Feedback'),
                            ],
                          ),
                        ),
                      ],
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
                child: provider.isDetailLoading && _fullData == null
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      children: [
                          Center(
                              child: CircleAvatar(
                                  radius: 50,
                                  backgroundColor: theme.primaryColor.withOpacity(0.1),
                                  child: Text(
                                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                                      style: TextStyle(fontSize: 40, color: theme.primaryColor)
                                  ),
                              ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            name,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          
                          // QUICK ACTION BUTTONS
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildActionButton(
                                icon: Icons.phone,
                                label: 'Call',
                                color: Colors.green,
                                onTap: () => _makeCall(phone),
                              ),
                              const SizedBox(width: 24),
                              _buildActionButton(
                                icon: Icons.videocam,
                                label: 'Video',
                                color: const Color(0xFF25D366), // WhatsApp Green
                                onTap: () => _makeVideoCall(phone),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 32),
                          _buildDetailItem(context, Icons.person, 'Name', name),
                          const SizedBox(height: 16),
                          _buildDetailItem(context, Icons.phone, 'Phone', phone),
                          const SizedBox(height: 16),
                          _buildDetailItem(context, Icons.email, 'Email', email),
                      ],
                  ),
                ),
              ),
            ],
          ),
      );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildDetailItem(BuildContext context, IconData icon, String label, String value) {
      return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[200]!),
          ),
          child: Row(
              children: [
                  Icon(icon, color: Theme.of(context).primaryColor),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                              const SizedBox(height: 4),
                              Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                      ),
                  ),
              ],
          ),
      );
  }
}
