
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../../providers/contact_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import '../../../services/intent_service.dart';

class ContactAddView extends StatefulWidget {
  final Map<String, String?>? initialData;
  const ContactAddView({super.key, this.initialData});

  @override
  State<ContactAddView> createState() => _ContactAddViewState();
}

class _ContactAddViewState extends State<ContactAddView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _syncToPhone = false;

  @override
  void initState() {
    super.initState();
    _checkPendingContact();
  }

  Future<void> _checkPendingContact() async {
    // 1. Check if data was passed directly from router
    if (widget.initialData != null) {
      final data = widget.initialData!;
      if (mounted) {
        setState(() {
          if (data['name'] != null) _nameController.text = data['name']!;
          if (data['phone'] != null) _phoneController.text = data['phone']!;
        });
        ToastHelper.showSuccess(context, 'Contact details pre-filled');
      }
      return;
    }

    // 2. Fallback: check the native side directly (if not already consumed)
    final pending = await IntentService.getPendingContact();
    if (pending != null && mounted) {
      setState(() {
        if (pending['name'] != null) _nameController.text = pending['name']!;
        if (pending['phone'] != null) _phoneController.text = pending['phone']!;
      });
      ToastHelper.showSuccess(context, 'Contact details pre-filled from phone');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();

    // 1. Sync to Phone first if requested
    if (_syncToPhone) {
      if (await FlutterContacts.requestPermission()) {
        final newContact = Contact()
          ..name.first = name
          ..phones = [Phone(phone)]
          ..emails = [Email(email)];
        await newContact.insert();
      } else {
        if (mounted) {
           ToastHelper.showError(context, 'Contact permission denied. Saving only to Purta.');
        }
      }
    }

    // 2. Save to Purta API
    final result = await context.read<ContactProvider>().createContact(
      name: name,
      phoneNo: phone,
      email: email,
    );

    if (mounted) {
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message'] ?? 'Contact Added Successfully');
        Navigator.pop(context, true); // Return true to trigger refresh
      } else {
        ToastHelper.showError(context, result['message'] ?? 'Failed to create contact');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // Mimicking DiaryAddView UI
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER (Height 44)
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
                    'Add Contact',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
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
          
          // Form Content
          Expanded(
            child: SingleChildScrollView(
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
                         // Basic email validation
                         if (!value.contains('@')) return 'Enter a valid email';
                         return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Sync to Phone Toggle
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.primaryColor.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.primaryColor.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.sync, color: theme.primaryColor, size: 20),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Save to Phone Contacts',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Text(
                                  'Also add this contact to your device',
                                  style: TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _syncToPhone,
                            activeColor: theme.primaryColor,
                            onChanged: (val) {
                              setState(() {
                                _syncToPhone = val;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: context.watch<ContactProvider>().isCreateLoading ? null : _handleCreate,
        backgroundColor: theme.primaryColor,
        child: context.watch<ContactProvider>().isCreateLoading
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
