
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/contact_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import '../tickets_page/feedback_page.dart';

class ContactEditView extends StatefulWidget {
  final Map<String, dynamic> contactData;

  const ContactEditView({super.key, required this.contactData});

  @override
  State<ContactEditView> createState() => _ContactEditViewState();
}

class _ContactEditViewState extends State<ContactEditView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  bool _isInitialLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.contactData['username']?.toString() ?? widget.contactData['name']?.toString() ?? '');
    _phoneController = TextEditingController(text: widget.contactData['phone_no']?.toString() ?? '');
    _emailController = TextEditingController(text: widget.contactData['email']?.toString() ?? '');
    
    _fetchFullDetails();
  }

  Future<void> _fetchFullDetails() async {
    final id = widget.contactData['contact_id']?.toString() ?? 
               widget.contactData['id']?.toString() ?? '';
    if (id.isEmpty) return;

    setState(() => _isInitialLoading = true);
    
    final result = await context.read<ContactProvider>().fetchContactDetails(id);
    
    if (mounted) {
      setState(() => _isInitialLoading = false);
      if (result['success']) {
        final data = result['data'];
        _nameController.text = data['username']?.toString() ?? data['name']?.toString() ?? _nameController.text;
        _phoneController.text = data['phone_no']?.toString() ?? _phoneController.text;
        _emailController.text = data['email']?.toString() ?? _emailController.text;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    
    // We need contact_id. The list item usually calls it 'id' or 'contact_id'.
    // The getbyid payload uses 'contact_id'.
    final contactId = widget.contactData['contact_id']?.toString() ?? widget.contactData['id']?.toString() ?? '';

    if (contactId.isEmpty) {
        ToastHelper.showError(context, 'Invalid Contact ID');
        return;
    }

    final result = await context.read<ContactProvider>().updateContact(
      contactId: contactId,
      username: name,
      phoneNo: phone,
      email: email,
    );

    if (mounted) {
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message'] ?? 'Contact Updated Successfully');
        Navigator.pop(context, true); // Return true to trigger refresh
      } else {
        ToastHelper.showError(context, result['message'] ?? 'Failed to update contact');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER (Matches Diary/Contact Add View)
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
                    'Edit Contact',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                // 3-Dot Menu with Feedback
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
          
          // Form Content
          Expanded(
            child: _isInitialLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name Field
                    _buildLabel('Name'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      decoration: _buildInputDecoration(theme, 'Name', Icons.person_outline),
                      validator: (value) {
                         if (value == null || value.isEmpty) return 'Name is required';
                         return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Phone Field
                    _buildLabel('Phone No'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _buildInputDecoration(theme, 'Phone No', Icons.phone_outlined),
                      validator: (value) {
                         if (value == null || value.isEmpty) return 'Phone Number is required';
                         return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Email Field
                    _buildLabel('Email'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _buildInputDecoration(theme, 'Email', Icons.email_outlined),
                      validator: (value) {
                         if (value == null || value.isEmpty) return 'Email is required';
                         if (!value.contains('@')) return 'Enter a valid email';
                         return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: context.watch<ContactProvider>().isUpdateLoading ? null : _handleUpdate,
        backgroundColor: theme.primaryColor,
        child: context.watch<ContactProvider>().isUpdateLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check, color: Colors.white),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 14,
        color: Colors.black87,
      ),
    );
  }

  InputDecoration _buildInputDecoration(ThemeData theme, String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[400]),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      prefixIcon: Container(
        margin: const EdgeInsets.only(right: 8),
        width: 40,
        decoration: BoxDecoration(
          color: theme.primaryColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 48),
    );
  }
}
