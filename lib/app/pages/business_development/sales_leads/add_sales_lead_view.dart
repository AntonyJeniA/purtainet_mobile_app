import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/sales_leads_service.dart';
import 'dart:async'; 

class AddSalesLeadPage extends StatefulWidget {
  final String? viewCode; // If provided, opens in View Mode
  const AddSalesLeadPage({super.key, this.viewCode});

  @override
  State<AddSalesLeadPage> createState() => _AddSalesLeadPageState();
}

class _AddSalesLeadPageState extends State<AddSalesLeadPage> {
  final _formKey = GlobalKey<FormState>();
  final SalesLeadsService _service = SalesLeadsService();

  // Controllers
  final TextEditingController _leadSourceController = TextEditingController();
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _companyTypeController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _webLinkController = TextEditingController();
  final TextEditingController _contactNameController = TextEditingController();
  final TextEditingController _designationController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _contactNumberController = TextEditingController();
  
  String _customerType = 'Individual';
  String? _companyProfileSent = 'No';

  // Selected Data Objects
  dynamic _selectedLeadSource;
  dynamic _selectedCompany;
  dynamic _selectedCompanyType;
  dynamic _selectedDesignation;

  // Search Results
  List<dynamic> _leadSourceResults = [];
  List<dynamic> _companyNameResults = [];
  
  // Static Data
  List<dynamic> _companyTypes = []; 
  List<dynamic> _designations = []; 
  final List<String> _yesNoOptions = ['Yes', 'No'];

  String? _activeField; 
  Timer? _debounce;
  bool _isSaving = false;
  bool _isLoadingDetails = false;

  // View Mode Data
  String? _createdBy;
  String? _updatedBy;
  String? _updatedOn;

  bool get _isViewMode => widget.viewCode != null;

  @override
  void initState() {
    super.initState();
    _fetchStaticData();
    if (_isViewMode) {
       _fetchLeadDetails();
    }
  }

  Future<void> _fetchStaticData() async {
    _service.getCustomerTypes().then((result) {
      if (mounted && result['success'] == true && result['content'] != null) {
        final data = result['content']['Data'];
        if (data != null && data['list'] is List) {
          setState(() {
            _companyTypes = List.from(data['list']);
          });
        }
      }
    });

    _service.getDesignations().then((result) {
      if (mounted && result['success'] == true && result['content'] != null) {
         final content = result['content'];
         if (content['Data'] != null && content['Data']['designations'] is List) {
            final list = content['Data']['designations'] as List;
            setState(() {
               _designations = List.from(list);
            });
         }
      }
    });
  }

  Future<void> _fetchLeadDetails() async {
     setState(() => _isLoadingDetails = true);
     final result = await _service.getSalesLeadByCode(widget.viewCode!);
     if (mounted && result['success'] == true && result['content'] != null) {
        final data = result['content']['Data'];
        if (data != null && data['list'] != null) {
           final item = data['list'];
           
           setState(() {
              _createdBy = item['created_by']; // "MN Service Providers (TN)" from screenshot? No, usually name.
              // Screenshot says "Created By : MN Service Providers". Maybe lead source name used as creator? 
              // API Response shows "created_by": "Vimal...". 
              // Screenshot: "Created By : MN Service Providers (TN)". This is possibly the `Lead Source`.
              // Actually, looking at screenshot payload: "lead_source": "MN Service Providers (TN)".
              // So Header might show Lead Source as "Created By"? 
              // Or custom logic. I will use `created_by` field for now, or match screenshot if user clarifies.
              // Screenshot Header: "Created By : MN Service Providers (TN)".
              // API `list` has `lead_source`: "MN Service Providers (TN)".
              // API `list` has `created_by`: "Vimal Arockia Raj S".
              // I will stick to displaying what the API gives for `created_by` or `lead_source` based on your preference?
              // I'll show `lead_source` as the screenshot matches that string exactly.
              _createdBy = item['lead_source']; 
              
              _updatedBy = item['updated_by'];
              _updatedOn = item['updated_on'];

              _leadSourceController.text = item['lead_source'] ?? '';
              _customerType = item['ind_bus'] == "0" ? 'Individual' : 'Business';
              _companyNameController.text = item['company_name'] ?? '';
              _companyTypeController.text = item['company_type'] ?? '';
              _locationController.text = item['location'] ?? '';
              _remarksController.text = item['remarks'] ?? '';
              _webLinkController.text = item['weblink'] ?? '';
              _contactNameController.text = item['contact_person'] ?? '';
              _designationController.text = item['designation'] ?? '';
              _emailController.text = item['email_id'] ?? '';
              _contactNumberController.text = item['contact_number'] ?? '';
              // mail_sent: "0" or "Yes"? API response shows "0". List API showed "Yes".
              // Handle both.
              String ms = item['mail_sent'].toString();
              _companyProfileSent = (ms == "1" || ms.toLowerCase() == "yes") ? 'Yes' : 'No';
           });
        }
     }
     if (mounted) setState(() => _isLoadingDetails = false);
  }

  void _onSearchLeadSource(String query) {
    if (_isViewMode) return;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
       if (query.isEmpty) {
          setState(() => _leadSourceResults = []);
          return;
       }
       final result = await _service.searchLeadSource(query);
       if (mounted && result['success'] == true && result['content'] != null) {
          final data = result['content']['Data'];
          if (data is List) {
             setState(() {
                _leadSourceResults = List.from(data);
             });
          }
       }
    });
  }

  void _onSearchCompany(String query) {
    if (_isViewMode) return;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
       if (query.isEmpty) {
          setState(() => _companyNameResults = []);
          return;
       }
       final result = await _service.searchCompany(query);
       if (mounted && result['success'] == true && result['content'] != null) {
          final data = result['content']['Data'];
          if (data is Map && data['ledgers'] is List) {
             final list = data['ledgers'] as List;
             setState(() {
                _companyNameResults = List.from(list);
             });
          }
       }
    });
  }

  void _toggleSuggestion(String fieldKey) {
    if (_isViewMode) return; // Disable toggle in view mode
    setState(() {
      if (_activeField == fieldKey) {
        _activeField = null;
        FocusScope.of(context).unfocus(); 
      } else {
        _activeField = fieldKey;
      }
    });
  }

  OverlayEntry? _overlayEntry;
  void _showToast(String message, {bool isError = false}) {
     if (_overlayEntry != null) {
        _overlayEntry!.remove();
        _overlayEntry = null;
     }

     final overlay = Overlay.of(context);
     final entry = OverlayEntry(
        builder: (context) => Positioned(
           bottom: 100.0,
           left: 20,
           right: 20,
           child: Material(
              color: Colors.transparent,
              child: Center(
                 child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                       color: isError ? Colors.red.shade600 : Colors.green.shade600,
                       borderRadius: BorderRadius.circular(30),
                       boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))
                       ]
                    ),
                    child: Text(
                       message, 
                       textAlign: TextAlign.center,
                       style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)
                    ),
                 ),
              ),
           ),
        ),
     );
     overlay.insert(entry);
     _overlayEntry = entry;
     Future.delayed(const Duration(seconds: 3), () {
        if (entry == _overlayEntry) {
           entry.remove();
           _overlayEntry = null;
        }
     });
  }

  String _sanitizeErrorMessage(String msg) {
    if (msg.toLowerCase().contains("sql syntax") || msg.toLowerCase().contains("mariadb")) {
      return "Unable to send profile (Database Error). Please try again later.";
    }
    if (msg.toLowerCase().contains("select * from")) {
       return "Server Error: Invalid data structure.";
    }
    return msg; 
  }

  Future<void> _handleSubmit() async {
    // Submit Logi (Same as before, mainly for Edit mode if we had it, or Add mode)
    // In View Mode this is not reachable as FAB is hidden
    if (_formKey.currentState!.validate()) {
       setState(() => _isSaving = true);
       bool leadCreated = false;
       List<Future> tasks = [];

       final payload = {
          "location": _locationController.text,
          "company_name": _selectedCompany != null ? _selectedCompany['code'] : _companyNameController.text, 
          "company_type": _selectedCompanyType != null ? _selectedCompanyType['code'] : "", 
          "web_link": _webLinkController.text,
          "contact_person": _contactNameController.text,
          "designation": _selectedDesignation != null ? _selectedDesignation['des_key'] : "", 
          "email_id": _emailController.text,
          "contact_number": _contactNumberController.text,
          "mail_sent": _companyProfileSent == 'Yes' ? 1 : 0,
          "remarks": _remarksController.text,
          "lead_source_code": _selectedLeadSource != null ? _selectedLeadSource['mappercode'] : "",
          "ind_bus": _customerType == 'Individual' ? "0" : "1"
       };

       tasks.add(_service.createSalesLead(payload).then((result) {
          if (result['success'] == true && result['content'] != null && result['content']['Result'] == true) {
             _showToast(result['content']['Message'] ?? "Leads Added Successfully!", isError: false);
             leadCreated = true;
          } else {
             _showToast(_sanitizeErrorMessage(result['message'] ?? "Failed to create lead"), isError: true);
          }
       }));

       if (_companyProfileSent == 'Yes') {
          if (_emailController.text.isNotEmpty) {
             tasks.add(_service.sendCompanyProfile(_companyNameController.text, _emailController.text).then((result) {
                final rawMsg = result['message']?.toString() ?? "Email processed";
                bool isErr = result['success'] != true;
                if (rawMsg.toLowerCase().contains("error")) isErr = true;
                _showToast(_sanitizeErrorMessage(rawMsg), isError: isErr);
             }));
          } else {
             _showToast("Email empty, skipping profile send", isError: true);
          }
       }
       await Future.wait(tasks);
       setState(() => _isSaving = false);
       if (leadCreated && mounted) Navigator.pop(context, true); 
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  Future<void> _handleApprove() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Approval"),
        content: const Text("Are you sure make this lead as Qualified Lead?"), // "Are you sure want to approve" - user phrasing
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("No")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Yes")),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      setState(() => _isSaving = true); // Use saving indicator logic if applicable, or custom loading
      
      // Show loading toast?
      _showToast("Approving...", isError: false);

      final result = await _service.approveSalesLead(widget.viewCode!);
      
      if (mounted) {
         setState(() => _isSaving = false);
         if (result['success'] == true && result['content'] != null && result['content']['Result'] == true) {
            _showToast(result['content']['Message'] ?? "Updated Successfully");
            // Wait briefly for toast then pop
            await Future.delayed(const Duration(milliseconds: 500));
            if (mounted) Navigator.pop(context, true); // Return true to refresh list
         } else {
            _showToast(_sanitizeErrorMessage(result['message'] ?? "Failed to approve"), isError: true);
         }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isView = _isViewMode;
    final readOnlyColor = Colors.grey.shade100;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header: Exact 44px, matching NewTicketPage style
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                 IconButton(
                   padding: const EdgeInsets.all(8),
                   constraints: const BoxConstraints(),
                   icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                   onPressed: () => Navigator.pop(context),
                   tooltip: 'Back',
                 ),
                 const SizedBox(width: 8),
                 
                 Expanded(
                   child: Text(
                     'Non Qualified Leads',
                     style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                     overflow: TextOverflow.ellipsis,
                   ),
                 ),
                 
                 if (isView) 
                    IconButton(
                       padding: const EdgeInsets.all(8),
                       constraints: const BoxConstraints(),
                       icon: const Icon(Icons.check_circle_outline, color: Colors.white, size: 24),
                       onPressed: _handleApprove,
                       tooltip: 'Approve',
                    )
                 else
                    IconButton(
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.close, color: Colors.white, size: 24),
                      onPressed: () => Navigator.pop(context),
                    ),
              ],
            ),
          ),
            
            // Sub-Header: Created By (View Mode Only)
            if (isView && _createdBy != null)
               Container(
                 color: theme.primaryColor,
                 width: double.infinity,
                 padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                 child: Text(
                    "Created By : $_createdBy",
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                 ),
               ),

            Expanded(
              child: _isLoadingDetails 
               ? const Center(child: CircularProgressIndicator())
               : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /* Fields ... Same as before */
                      _buildGenericSuggestionField(
                        label: "Lead Source *",
                        controller: _leadSourceController,
                        items: _leadSourceResults,
                        fieldKey: 'lead_source',
                        suffixType: _SuffixType.search,
                        onChanged: _onSearchLeadSource,
                        displayString: (item) => item['name'] ?? '',
                        onSelected: (item) {
                           setState(() {
                              _selectedLeadSource = item;
                              _leadSourceController.text = item['name'] ?? '';
                           });
                        },
                        internalFilter: false,
                        readOnly: isView,
                        fillColor: isView ? readOnlyColor : Colors.white,
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Radio<String>(
                            value: 'Individual',
                            groupValue: _customerType,
                            onChanged: isView ? null : (val) => setState(() => _customerType = val!),
                            activeColor: theme.primaryColor,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          const Text("Individual", style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 16),
                          Radio<String>(
                            value: 'Business',
                            groupValue: _customerType,
                            onChanged: isView ? null : (val) => setState(() => _customerType = val!),
                            activeColor: theme.primaryColor,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          const Text("Business", style: TextStyle(fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 16),

                      _buildGenericSuggestionField(
                        label: "Company Name", 
                        controller: _companyNameController,
                        items: _companyNameResults, 
                        fieldKey: 'company_name',
                        suffixType: _SuffixType.search,
                        onChanged: _onSearchCompany,
                        displayString: (item) => item['ledger_name'] ?? '',
                        onSelected: (item) {
                           setState(() {
                              _selectedCompany = item;
                              _companyNameController.text = item['ledger_name'] ?? '';
                           });
                        },
                        internalFilter: false,
                        readOnly: isView,
                        fillColor: isView ? readOnlyColor : Colors.white,
                      ),
                      const SizedBox(height: 16),

                      _buildGenericSuggestionField(
                        label: "Company Type", 
                        controller: _companyTypeController,
                        items: _companyTypes,
                        fieldKey: 'company_type',
                        suffixType: _SuffixType.boxArrow,
                        displayString: (item) => item['name'] ?? '',
                        onSelected: (item) => setState(() {
                            _selectedCompanyType = item;
                            _companyTypeController.text = item['name'] ?? '';
                        }),
                        readOnly: isView,
                        fillColor: isView ? readOnlyColor : Colors.white,
                      ),
                      const SizedBox(height: 16),
                      
                      _buildTextArea("Location", _locationController, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildTextArea("Remarks", _remarksController, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildStandardField("Web Link", _webLinkController, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildStandardField("Contact Name", _contactNameController, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildGenericSuggestionField(
                        label: "Designation",
                        controller: _designationController,
                        items: _designations,
                        fieldKey: 'designation',
                        suffixType: _SuffixType.boxArrow,
                        displayString: (item) => item['name'] ?? '',
                        onSelected: (item) => setState(() {
                            _selectedDesignation = item;
                            _designationController.text = item['name'] ?? '';
                        }),
                        readOnly: isView,
                        fillColor: isView ? readOnlyColor : Colors.white,
                      ),
                      const SizedBox(height: 16),

                      _buildStandardField("Email", _emailController, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildStandardField("Contact Number", _contactNumberController, isNumber: true, readOnly: isView, fillColor: isView ? readOnlyColor : Colors.white),
                      const SizedBox(height: 16),

                      _buildDropdownField("Company Profile Sent?", _companyProfileSent, 
                         isView ? null : (val) => setState(() => _companyProfileSent = val),
                         readOnly: isView,
                         fillColor: isView ? readOnlyColor : Colors.white
                      ),
                      
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

      floatingActionButton: (!isView) ? FloatingActionButton(
        onPressed: _isSaving ? null : _handleSubmit,
        backgroundColor: theme.primaryColor,
        child: _isSaving 
           ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
           : const Icon(Icons.save, color: Colors.white),
      ) : null,
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Text(
        label,
        style: TextStyle(fontSize: 13, color: Theme.of(context).primaryColor, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildGenericSuggestionField({
    required String label,
    required TextEditingController controller,
    required List<dynamic> items,
    required String fieldKey,
    required _SuffixType suffixType,
    required String Function(dynamic) displayString,
    required Function(dynamic) onSelected,
    ValueChanged<String>? onChanged,
    bool internalFilter = true,
    bool readOnly = false,
    Color fillColor = Colors.white,
  }) {
    final isActive = _activeField == fieldKey;
    final theme = Theme.of(context);
    
    List<dynamic> suggestions;
    if (internalFilter) {
       final query = controller.text.toLowerCase();
       suggestions = items.where((i) => displayString(i).toLowerCase().contains(query)).toList();
    } else {
       suggestions = items; 
    }

    IconData iconData = Icons.search;
    if (suffixType == _SuffixType.boxArrow) {
       // If readOnly, keep closed/down icon? Or just standard. 
       iconData = Icons.keyboard_arrow_down;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        
        Container(
          height: 48, 
          decoration: BoxDecoration(
            color: fillColor,
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  canRequestFocus: !readOnly,
                  onFocusChange: (hasFocus) {
                    if (hasFocus) {
                      setState(() => _activeField = fieldKey);
                    } else {
                       Future.delayed(const Duration(milliseconds: 200), () {
                          if (mounted && _activeField == fieldKey) {
                             // _activeField = null; 
                          }
                       });
                    }
                  },
                  child: TextField(
                    controller: controller,
                    readOnly: readOnly,
                    decoration: InputDecoration(
                      hintText: readOnly ? "" : "Search $label",
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                      border: InputBorder.none,       
                      enabledBorder: InputBorder.none, 
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none, 
                      disabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    style: const TextStyle(fontSize: 14),
                    textAlignVertical: TextAlignVertical.center,
                    onChanged: (val) {
                      if (onChanged != null) onChanged(val);
                      setState(() {});
                    },
                  ),
                ),
              ),
              InkWell(
                onTap: readOnly ? null : () => _toggleSuggestion(fieldKey),
                child: Container(
                  width: 48,
                  height: 48, 
                  decoration: BoxDecoration(
                    color: theme.primaryColor,
                    borderRadius: const BorderRadius.only(topRight: Radius.circular(3), bottomRight: Radius.circular(3)),
                  ),
                  child: Icon(iconData, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),

        // Suggestions only show if not readOnly
        if (isActive && suggestions.isNotEmpty && !readOnly)
          Container(
             margin: const EdgeInsets.only(top: 2),
             decoration: BoxDecoration(
               border: Border.all(color: Colors.grey.shade300),
               color: Colors.white,
               boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
             ),
             child: Column(
               children: [
                 Container(
                   width: double.infinity,
                   color: theme.primaryColor,
                   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                   child: const Text("Suggestions", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                 ),
                 SizedBox(
                   height: 200,
                   child: ListView.builder(
                     padding: EdgeInsets.zero,
                     itemCount: suggestions.length,
                     itemBuilder: (ctx, i) {
                        final text = displayString(suggestions[i]);
                       return ListTile(
                         dense: true,
                         title: Text(text, style: const TextStyle(fontSize: 14)),
                         onTap: () {
                           onSelected(suggestions[i]);
                           setState(() => _activeField = null);
                           FocusScope.of(context).unfocus();
                         },
                       );
                     },
                   ),
                 ),
               ],
             ),
          )
      ],
    );
  }

  Widget _buildStandardField(String label, TextEditingController controller, {bool isNumber = false, bool readOnly = false, Color fillColor = Colors.white}) {
    // Standard field styling
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: Colors.grey.shade400));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
             contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
             border: border,
             enabledBorder: border,
             focusedBorder: readOnly ? border : border.copyWith(borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5)),
             hintText: readOnly ? "" : "Enter $label",
             hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
             isDense: true,
             filled: true,
             fillColor: fillColor,
          ),
        ),
      ],
    );
  }

  Widget _buildTextArea(String label, TextEditingController controller, {bool readOnly = false, Color fillColor = Colors.white}) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: Colors.grey.shade400));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: controller,
          maxLines: 4,
          readOnly: readOnly,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: readOnly ? "" : "Enter $label",
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
            contentPadding: const EdgeInsets.all(12),
            border: border,
            enabledBorder: border,
            focusedBorder: readOnly ? border : border.copyWith(borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5)),
            filled: true,
            fillColor: fillColor,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, String? value, ValueChanged<String?>? onChanged, {bool readOnly = false, Color fillColor = Colors.white}) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: Colors.grey.shade400));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        // If ReadOnly, use ignore pointer or just disabled? 
        // DropdownButtonFormField doesn't have readOnly. 
        // Best to use input disabled decoration using null onChanged, but we want to show value.
        // Actually passing null onChanged disables it. 
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
             contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
             border: border,
             enabledBorder: border,
             filled: true,
             fillColor: fillColor,
             isDense: true,
          ),
          dropdownColor: Colors.white,
          style: const TextStyle(fontSize: 14, color: Colors.black87),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.black54),
          items: _yesNoOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged, // Null if readOnly disables it
        ),
      ],
    );
  }

}

enum _SuffixType { none, search, boxArrow }
