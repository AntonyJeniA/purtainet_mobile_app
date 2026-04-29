import 'dart:async';
import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';

class SendMailPage extends StatefulWidget {
  final String ticketId;
  final String ticketCode;
  final String companyName;
  final String addressCode;

  const SendMailPage({
    super.key,
    required this.ticketId,
    required this.ticketCode,
    required this.companyName,
    required this.addressCode,
  });

  @override
  State<SendMailPage> createState() => _SendMailPageState();
}

class _SendMailPageState extends State<SendMailPage> {
  final TicketService _ticketService = TicketService();

  bool _isLoading = true;
  String? _errorMessage;

  // Form controllers
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // Data lists
  List<Map<String, dynamic>> _contacts = [];
  List<Map<String, dynamic>> _userMails = [];

  // Selected emails
  List<String> _toEmails = [];
  List<String> _ccEmails = [];
  List<String> _bccEmails = [];

  String? _selectedFromMail;
  String _selectedMailType = 'Mailer';
  String _selectedTopDropdown = 'Email'; // New top dropdown

  final List<String> _mailTypes = ['Plain', 'Html', 'Mailer'];
  final List<String> _topDropdownOptions = [
    'Email'
  ]; // Will add more options later

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Call 3 APIs in parallel as per your requirements
      final results = await Future.wait([
        _ticketService.getTaskGallery(widget.ticketId), // API 1
        _ticketService.getContactsByAddressCode(widget.addressCode), // API 2
        _ticketService.getUserMails(), // API 3
      ]);

      final contactsResult = results[1];
      final mailsResult = results[2];

      if (contactsResult['success'] == true) {
        _contacts =
            List<Map<String, dynamic>>.from(contactsResult['contacts'] ?? []);
      }

      // Debug: Print the full response
      debugPrint('📧 User Mails API Response: $mailsResult');

      if (mailsResult['success'] == true) {
        // Handle user mails - UAT API returns array of emails directly
        final mailData = mailsResult['content'];
        debugPrint('📧 Mail Data: $mailData');

        if (mailData != null && mailData['Result'] == true) {
          final emailList = List<String>.from(mailData['Data'] ?? []);
          debugPrint('📧 Email List: $emailList');

          if (emailList.isNotEmpty) {
            _userMails = emailList
                .map((email) => {
                      'mail': email,
                      'name': email.split('@')[0], // Use part before @ as name
                    })
                .toList();
            debugPrint('✅ Loaded ${_userMails.length} user mails from API');
          } else {
            debugPrint('⚠️ Email list is empty, using defaults');
            _userMails = [
              {'mail': 'noreply@purtainet.com', 'name': 'No Reply'},
              {'mail': 'support@purtainet.com', 'name': 'Support'},
            ];
          }
        } else {
          debugPrint('⚠️ Mail data Result is false or null, using defaults');
          // If no mails found, add default mail options
          _userMails = [
            {'mail': 'noreply@purtainet.com', 'name': 'No Reply'},
            {'mail': 'support@purtainet.com', 'name': 'Support'},
          ];
        }
      } else {
        debugPrint('❌ User mails API failed, using defaults');
        // Default mail options if API fails
        _userMails = [
          {'mail': 'noreply@purtainet.com', 'name': 'No Reply'},
          {'mail': 'support@purtainet.com', 'name': 'Support'},
        ];
      }

      // Don't set default from mail - let user select
      // _selectedFromMail will remain null until user selects

      // Set default subject
      _subjectController.text =
          'Tickets and attendance module ( Ticket No : ${widget.ticketId} )';

      setState(() {
        _isLoading = false;
      });

      // Show a message if using default emails
      if (_userMails.length == 2 &&
          _userMails[0]['mail'] == 'noreply@purtainet.com') {
        debugPrint(
            '⚠️ WARNING: Using default emails. Check API response in logs.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('Using default emails. Check if you are logged in.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error in _loadInitialData: $e');
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _showEmailSelectionDialog(String type) async {
    final selectedEmails = await showDialog<List<String>>(
      context: context,
      builder: (context) => _EmailSelectionDialog(
        contacts: _contacts,
        addressCode: widget.addressCode,
        companyName: widget.companyName,
        ticketService: _ticketService,
        initialSelected: type == 'to'
            ? _toEmails
            : type == 'cc'
                ? _ccEmails
                : _bccEmails,
      ),
    );

    if (selectedEmails != null) {
      setState(() {
        if (type == 'to') {
          _toEmails = selectedEmails;
        } else if (type == 'cc') {
          _ccEmails = selectedEmails;
        } else {
          _bccEmails = selectedEmails;
        }
      });
    }
  }

  Future<void> _sendMail() async {
    if (_toEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one recipient')),
      );
      return;
    }

    if (_subjectController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter subject')),
      );
      return;
    }

    if (_selectedFromMail == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select from mail')),
      );
      return;
    }

    // Show loading dialog and capture its context
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => WillPopScope(
        onWillPop: () async => false,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );

    try {
      final result = await _ticketService.sendMail(
        fromMail: _selectedFromMail!,
        toMails: _toEmails,
        ccMails: _ccEmails,
        bccMails: _bccEmails,
        subject: _subjectController.text,
        mailType: _selectedMailType,
        content: _contentController.text,
        ticketId: widget.ticketId,
      );

      // Close loading dialog first
      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
        debugPrint('✅ Closed loading dialog');
      }

      if (result['success'] == true) {
        // UAT API response format: {"success": true, "content": {"Result": true, "Message": "Mail Sent Successfully...!!!"}}
        final message = result['content']?['Message'] ??
            result['message'] ??
            'Mail sent successfully';
        debugPrint('✅ Mail sent successfully: $message');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );

          // Wait a moment before closing to show the success message
          await Future.delayed(const Duration(milliseconds: 500));

          if (mounted && Navigator.canPop(context)) {
            Navigator.of(context).pop(); // Close the send mail page
            debugPrint('✅ Closed send mail page');
          }
        }
      } else {
        final message = result['content']?['Message'] ??
            result['message'] ??
            'Failed to send mail';
        debugPrint('❌ Mail send failed: $message');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error in _sendMail: $e');

      // Close loading dialog
      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context, rootNavigator: true).pop();
        debugPrint('✅ Closed loading dialog after error');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending mail: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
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
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isMobile
                        ? 'Send Mail'
                        : 'Tickets Mail Sending for ${widget.companyName} (Ticket No: ${widget.ticketId})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Top dropdown for Email selection
                Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  height: 32,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedTopDropdown,
                      isDense: true,
                      style:
                          TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 13),
                      items: _topDropdownOptions.map((option) {
                        return DropdownMenuItem<String>(
                          value: option,
                          child: Text(option),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedTopDropdown = value!);
                      },
                    ),
                  ),
                ),
                // Options menu with Feedback
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.white, size: 20),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  tooltip: 'Options',
                  onSelected: (value) {
                    if (value == 'feedback') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FeedbackPage(),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'feedback',
                      child: Row(
                        children: [
                          Icon(Icons.feedback_outlined, size: 18),
                          SizedBox(width: 12),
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
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_errorMessage!,
                                style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadInitialData,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadInitialData,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.all(isMobile ? 12 : 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                        // Mail Data Header
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isMobile ? 10 : 12),
                          decoration: BoxDecoration(
                            color: theme.primaryColor.withValues(alpha: 0.8),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(8),
                              topRight: Radius.circular(8),
                            ),
                          ),
                          child: Text(
                            isMobile
                                ? 'Mail Data'
                                : 'Mail Data ( Subject : ${_subjectController.text} )',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isMobile ? 14 : 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        // Form Container
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isMobile ? 12 : 16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(8),
                              bottomRight: Radius.circular(8),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.outline.withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // From Mail
                              _buildFormField(
                                label: 'From Mail',
                                isRequired: true,
                                child: DropdownButtonFormField<String>(
                                  value: _selectedFromMail,
                                  hint: const Text('Select From Mail'),
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 14),
                                  ),
                                  items: _userMails.map((mail) {
                                    return DropdownMenuItem<String>(
                                      value: mail['mail'],
                                      child: Text(
                                        '${mail['name'] ?? mail['mail']} (${mail['mail']})',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _selectedFromMail = value);
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),

                              // To mails
                              _buildEmailField(
                                label: 'To mails',
                                isRequired: true,
                                emails: _toEmails,
                                onAdd: () => _showEmailSelectionDialog('to'),
                                onRemove: (email) {
                                  setState(() => _toEmails.remove(email));
                                },
                              ),
                              const SizedBox(height: 16),

                              // CC mails
                              _buildEmailField(
                                label: 'CC mails',
                                isRequired: false,
                                emails: _ccEmails,
                                onAdd: () => _showEmailSelectionDialog('cc'),
                                onRemove: (email) {
                                  setState(() => _ccEmails.remove(email));
                                },
                              ),
                              const SizedBox(height: 16),

                              // BCC mails
                              _buildEmailField(
                                label: 'BCC mails',
                                isRequired: false,
                                emails: _bccEmails,
                                onAdd: () => _showEmailSelectionDialog('bcc'),
                                onRemove: (email) {
                                  setState(() => _bccEmails.remove(email));
                                },
                              ),
                              const SizedBox(height: 16),

                              // Subject
                              _buildFormField(
                                label: 'Subject',
                                isRequired: true,
                                child: TextFormField(
                                  controller: _subjectController,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Mail type
                              _buildFormField(
                                label: 'Mail type',
                                isRequired: true,
                                child: DropdownButtonFormField<String>(
                                  value: _selectedMailType,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 14),
                                  ),
                                  items: _mailTypes.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(type),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _selectedMailType = value!);
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Mail Content - Different types based on selection
                              _buildFormField(
                                label: 'Mail Content',
                                isRequired: false,
                                child: _buildMailContentWidget(isMobile),
                              ),
                            ],
                          ),
                        ),

                        // Add some bottom padding for FAB
                        const SizedBox(height: 80),
                      ], // Closes children (441)
                    ), // Closes Column (439)
                  ), // Closes SingleChildScrollView (436)
                ), // Closes RefreshIndicator (434)
              ), // Closes Expanded (416)
            ], // Closes children of body Column
          ), // Closes body Column
      floatingActionButton: FloatingActionButton(
        onPressed: _sendMail,
        backgroundColor: theme.primaryColor,
        tooltip: 'Send Mail',
        child: const Icon(Icons.send, color: Colors.white),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required bool isRequired,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 14,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildEmailField({
    required String label,
    required bool isRequired,
    required List<String> emails,
    required VoidCallback onAdd,
    required Function(String) onRemove,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 14,
                ),
              ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle, color: Colors.blue),
              onPressed: onAdd,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(4),
          ),
          child: emails.isEmpty
              ? Text(
                  'No emails selected',
                  style: TextStyle(color: theme.textTheme.bodySmall?.color),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: emails.map((email) {
                    return Chip(
                      label: Text(email),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () => onRemove(email),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  // Build different mail content widgets based on mail type
  Widget _buildMailContentWidget(bool isMobile) {
    final theme = Theme.of(context);
    switch (_selectedMailType) {
      case 'Plain':
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withOpacity(0.1),
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(4),
          ),
          child: TextFormField(
            controller: _contentController,
            maxLines: isMobile ? 6 : 10,
            decoration: const InputDecoration(
              hintText: 'Enter plain text content',
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(12),
            ),
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        );

      case 'Html':
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            children: [
              // HTML toolbar
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  border: Border(
                    bottom: BorderSide(color: theme.colorScheme.outline),
                  ),
                ),
                child: Row(
                  children: [
                    _buildHtmlButton('B', 'Bold', () => _insertHtmlTag('b')),
                    _buildHtmlButton('I', 'Italic', () => _insertHtmlTag('i')),
                    _buildHtmlButton(
                        'U', 'Underline', () => _insertHtmlTag('u')),
                    const SizedBox(width: 8),
                    _buildHtmlButton(
                        'H1', 'Header', () => _insertHtmlTag('h1')),
                    _buildHtmlButton(
                        'P', 'Paragraph', () => _insertHtmlTag('p')),
                  ],
                ),
              ),
              // HTML content editor
              TextFormField(
                controller: _contentController,
                maxLines: isMobile ? 6 : 10,
                decoration: const InputDecoration(
                  hintText: 'Enter HTML content',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                ),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ],
          ),
        );

      case 'Mailer':
      default:
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.05),
            border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: TextFormField(
            controller: _contentController,
            maxLines: isMobile ? 6 : 10,
            decoration: InputDecoration(
              hintText: 'Enter mail content (Mailer format)',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
              prefixIcon: Container(
                margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.yellow[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.mail, size: 16),
              ),
            ),
          ),
        );
    }
  }

  // Build HTML toolbar button
  Widget _buildHtmlButton(String text, String tooltip, VoidCallback onPressed) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          margin: const EdgeInsets.only(right: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.colorScheme.outline),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // Insert HTML tag at cursor position
  void _insertHtmlTag(String tag) {
    final text = _contentController.text;
    final selection = _contentController.selection;

    if (selection.isValid) {
      final selectedText = selection.textInside(text);
      final newText = '<$tag>$selectedText</$tag>';

      _contentController.text = text.replaceRange(
        selection.start,
        selection.end,
        newText,
      );

      // Move cursor to end of inserted text
      _contentController.selection = TextSelection.collapsed(
        offset: selection.start + newText.length,
      );
    } else {
      // Insert at end if no selection
      final newText = '<$tag></$tag>';
      _contentController.text = text + newText;
      _contentController.selection = TextSelection.collapsed(
        offset: _contentController.text.length - tag.length - 3,
      );
    }
  }
}

// Email Selection Dialog
class _EmailSelectionDialog extends StatefulWidget {
  final List<Map<String, dynamic>> contacts;
  final String addressCode;
  final String companyName;
  final TicketService ticketService;
  final List<String> initialSelected;

  const _EmailSelectionDialog({
    required this.contacts,
    required this.addressCode,
    required this.companyName,
    required this.ticketService,
    required this.initialSelected,
  });

  @override
  State<_EmailSelectionDialog> createState() => _EmailSelectionDialogState();
}

class _EmailSelectionDialogState extends State<_EmailSelectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _addressSearchController =
      TextEditingController();
  List<String> _selectedEmails = [];
  List<Map<String, dynamic>> _searchResults = [];
  List<Map<String, dynamic>> _addressSearchResults = [];
  String _selectedAddressName = '';
  List<Map<String, dynamic>> _currentContacts = [];

  // Debounce timers to prevent too many API calls
  Timer? _searchDebounce;
  Timer? _addressSearchDebounce;

  // Track if search returned no results
  bool _employeeSearchNoResults = false;
  bool _addressSearchNoResults = false;

  // Focus nodes to detect field changes
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _addressFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _selectedEmails = List.from(widget.initialSelected);
    _selectedAddressName = widget.companyName;
    _currentContacts = widget.contacts;

    // Set the current address as the initial text (not hint)
    _addressSearchController.text = widget.companyName;

    // Add listeners to clear suggestions when fields are cleared
    _searchController.addListener(() {
      if (_searchController.text.isEmpty && _searchResults.isNotEmpty) {
        setState(() {
          _searchResults = [];
        });
      }
    });

    _addressSearchController.addListener(() {
      if (_addressSearchController.text.isEmpty &&
          _addressSearchResults.isNotEmpty) {
        setState(() {
          _addressSearchResults = [];
        });
      }
    });

    // Close employee search results when focus moves to address field
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        setState(() {
          _searchResults = [];
          _employeeSearchNoResults = false;
        });
      }
    });

    // Close address search results when focus moves away
    _addressFocusNode.addListener(() {
      if (!_addressFocusNode.hasFocus) {
        setState(() {
          _addressSearchResults = [];
          _addressSearchNoResults = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _addressSearchDebounce?.cancel();
    _searchController.dispose();
    _addressSearchController.dispose();
    _searchFocusNode.dispose();
    _addressFocusNode.dispose();
    super.dispose();
  }

  void _searchEmployees(String query) {
    // Cancel previous timer
    _searchDebounce?.cancel();

    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _employeeSearchNoResults = false;
      });
      return;
    }

    // Wait 300ms before making API call
    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final result = await widget.ticketService.searchEmployeesByEmail(query);

        if (result['success'] == true && mounted) {
          final list = List<Map<String, dynamic>>.from(
              result['content']?['Data']?['list'] ?? []);
          setState(() {
            _searchResults = list;
            _employeeSearchNoResults = list.isEmpty;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _searchResults = [];
            _employeeSearchNoResults = false;
          });
        }
      }
    });
  }

  void _searchAddress(String query) {
    // Cancel previous timer
    _addressSearchDebounce?.cancel();

    if (query.isEmpty) {
      setState(() {
        _addressSearchResults = [];
        _addressSearchNoResults = false;
      });
      return;
    }

    // Don't search if it's the same as current address
    if (query == _selectedAddressName) {
      setState(() {
        _addressSearchResults = [];
        _addressSearchNoResults = false;
      });
      return;
    }

    // Wait 400ms before making API call
    _addressSearchDebounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        debugPrint('🔍 Searching address: $query');
        final result = await widget.ticketService.searchAddress(query);

        if (result['success'] == true && mounted) {
          final list = List<Map<String, dynamic>>.from(
              result['content']?['Data']?['list'] ?? []);
          debugPrint('✅ Found ${list.length} addresses');
          setState(() {
            _addressSearchResults = list;
            _addressSearchNoResults = list.isEmpty;
          });
        } else if (mounted) {
          debugPrint('⚠️ No addresses found or API failed');
          setState(() {
            _addressSearchResults = [];
            _addressSearchNoResults = true;
          });
        }
      } catch (e) {
        debugPrint('❌ Address search error: $e');
        if (mounted) {
          setState(() {
            _addressSearchResults = [];
            _addressSearchNoResults = false;
          });
        }
      }
    });
  }

  Future<void> _selectAddress(Map<String, dynamic> address) async {
    final addressCode = address['code'];
    final addressName = address['Name'];

    setState(() {
      _selectedAddressName = addressName;
      _addressSearchController.text = addressName;
      _addressSearchResults = [];
    });

    // Load contacts for the selected address
    try {
      final result =
          await widget.ticketService.getContactsByAddressCode(addressCode);
      if (result['success'] == true) {
        setState(() {
          _currentContacts =
              List<Map<String, dynamic>>.from(result['contacts'] ?? []);
        });
      }
    } catch (e) {
      debugPrint('Error loading contacts: $e');
    }
  }

  void _toggleEmail(String email) {
    setState(() {
      if (_selectedEmails.contains(email)) {
        _selectedEmails.remove(email);
      } else {
        _selectedEmails.add(email);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      insetPadding: isMobile
          ? const EdgeInsets.all(16)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        width: isMobile ? size.width : 600,
        constraints: BoxConstraints(
          maxHeight: isMobile ? size.height * 0.9 : 700,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Add and Close buttons
            Container(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  bottom: BorderSide(color: theme.colorScheme.outline),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Mails',
                    style: TextStyle(
                      fontSize: isMobile ? 16 : 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Add button
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context, _selectedEmails),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Add'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Close button
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Selected emails display
                    if (_selectedEmails.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectedEmails.map((email) {
                          return Chip(
                            label: Text(email,
                                style: const TextStyle(fontSize: 12)),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            onDeleted: () {
                              setState(() {
                                _selectedEmails.remove(email);
                              });
                            },
                            backgroundColor: Colors.blue[50],
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Employee Search field with dropdown
                    Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              decoration: InputDecoration(
                                hintText: 'Search and select employee mail',
                                prefixIcon: const Icon(Icons.person_search),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _searchController.text.isNotEmpty
                                        ? Icons.clear
                                        : Icons.search,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    if (_searchController.text.isNotEmpty) {
                                      _searchController.clear();
                                      setState(() {
                                        _searchResults = [];
                                      });
                                    }
                                  },
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              onChanged: (value) {
                                _searchEmployees(value);
                                setState(
                                    () {}); // Trigger rebuild for suffix icon
                              },
                            ),
                            // Reserve space for dropdown if results exist or no results message
                            if (_searchResults.isNotEmpty ||
                                _employeeSearchNoResults)
                              const SizedBox(height: 204),
                          ],
                        ),
                        // Employee search results dropdown positioned absolutely
                        if (_searchResults.isNotEmpty ||
                            _employeeSearchNoResults)
                          Positioned(
                            top: 52,
                            left: 0,
                            right: 0,
                            child: Container(
                              constraints: const BoxConstraints(maxHeight: 200),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                border: Border.all(color: theme.colorScheme.outline),
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: _employeeSearchNoResults
                                  ? Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Center(
                                        child: Text(
                                          'No Records found..... Please try other Keyword',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: theme.textTheme.bodySmall?.color,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      shrinkWrap: true,
                                      itemCount: _searchResults.length,
                                      itemBuilder: (context, index) {
                                        final employee = _searchResults[index];
                                        final email = employee['email'] ?? '';
                                        final isSelected =
                                            _selectedEmails.contains(email);

                                        return ListTile(
                                          dense: true,
                                          leading: Checkbox(
                                            value: isSelected,
                                            onChanged: (_) =>
                                                _toggleEmail(email),
                                          ),
                                          title: Text(
                                              employee['emp_name'] ?? '',
                                              style: const TextStyle(
                                                  fontSize: 13)),
                                          subtitle: Text(email,
                                              style: const TextStyle(
                                                  fontSize: 12)),
                                          onTap: () => _toggleEmail(email),
                                        );
                                      },
                                    ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Address field with search dropdown
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Address',
                          style: TextStyle(
                              fontWeight: FontWeight.w500, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Stack(
                          children: [
                            Column(
                              children: [
                                TextField(
                                  controller: _addressSearchController,
                                  focusNode: _addressFocusNode,
                                  decoration: InputDecoration(
                                    hintText:
                                        'Type to search for different address',
                                    prefixIcon: const Icon(Icons.business),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _addressSearchController.text !=
                                                _selectedAddressName
                                            ? Icons.clear
                                            : Icons.search,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        if (_addressSearchController.text !=
                                            _selectedAddressName) {
                                          _addressSearchController.text =
                                              _selectedAddressName;
                                          setState(() {
                                            _addressSearchResults = [];
                                          });
                                        }
                                      },
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 14),
                                  ),
                                  onChanged: (value) {
                                    _searchAddress(value);
                                    setState(
                                        () {}); // Trigger rebuild for suffix icon
                                  },
                                ),
                                // Reserve space for dropdown if results exist or no results message
                                if (_addressSearchResults.isNotEmpty ||
                                    _addressSearchNoResults)
                                  const SizedBox(height: 154),
                              ],
                            ),
                            // Address search results dropdown positioned absolutely
                            if (_addressSearchResults.isNotEmpty ||
                                _addressSearchNoResults)
                              Positioned(
                                top: 52,
                                left: 0,
                                right: 0,
                                child: Container(
                                  constraints:
                                      const BoxConstraints(maxHeight: 150),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface,
                                    border:
                                        Border.all(color: theme.colorScheme.outline),
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: _addressSearchNoResults
                                      ? Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Center(
                                            child: Text(
                                              'No Records found..... Please try other Keyword',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: theme.textTheme.bodySmall?.color,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        )
                                      : ListView.builder(
                                          shrinkWrap: true,
                                          itemCount:
                                              _addressSearchResults.length,
                                          itemBuilder: (context, index) {
                                            final address =
                                                _addressSearchResults[index];
                                            return ListTile(
                                              dense: true,
                                              leading: const Icon(
                                                  Icons.business,
                                                  size: 18),
                                              title: Text(address['Name'] ?? '',
                                                  style: const TextStyle(
                                                      fontSize: 13)),
                                              subtitle: Text(
                                                  address['address'] ?? '',
                                                  style: const TextStyle(
                                                      fontSize: 11),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                              onTap: () =>
                                                  _selectAddress(address),
                                            );
                                          },
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Contact List (no more search results here)
                    _buildContactsList(),
                  ],
                ),
              ),
            ),


          ],
        ),
      ),
    );
  }

  Widget _buildContactsList() {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    if (isMobile) {
      // Mobile: Use Column with Cards (no fixed height)
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: _currentContacts.map((contact) {
          final email = contact['mail'] ?? '';
          final isSelected = _selectedEmails.contains(email);

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Checkbox(
                value: isSelected,
                onChanged: (_) => _toggleEmail(email),
              ),
              title: Text(
                contact['contact_name'] ?? '',
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(email, style: const TextStyle(fontSize: 13)),
                  Text(contact['contact_no'] ?? '', style: const TextStyle(fontSize: 13)),
                ],
              ),
              onTap: () => _toggleEmail(email),
            ),
          );
        }).toList(),
      );
    }

    // Desktop: Use DataTable
    return DataTable(
      columns: const [
        DataColumn(label: Text('select')),
        DataColumn(label: Text('Name')),
        DataColumn(label: Text('Email')),
        DataColumn(label: Text('Contact')),
      ],
      rows: _currentContacts.map((contact) {
        final email = contact['mail'] ?? '';
        final isSelected = _selectedEmails.contains(email);

        return DataRow(
          cells: [
            DataCell(
              Checkbox(
                value: isSelected,
                onChanged: (_) => _toggleEmail(email),
              ),
            ),
            DataCell(Text(contact['contact_name'] ?? '')),
            DataCell(Text(email)),
            DataCell(Text(contact['contact_no'] ?? '')),
          ],
        );
      }).toList(),
    );
  }
}
