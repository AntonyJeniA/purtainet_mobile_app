import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/bd_requirements_service.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:fluttertoast/fluttertoast.dart';

class ProjectRequirementsPage extends StatefulWidget {
  final Map<String, dynamic>? projectData;

  const ProjectRequirementsPage({super.key, this.projectData});

  @override
  State<ProjectRequirementsPage> createState() => _ProjectRequirementsPageState();
}

class _ProjectRequirementsPageState extends State<ProjectRequirementsPage> {
  final BdRequirementsService _service = BdRequirementsService();
  final TextEditingController _reqController = TextEditingController();
  

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showRequirement = false;
  final TextEditingController _intimationController = TextEditingController();
  String _intimationValue = "";


  @override
  void initState() {
    super.initState();

    _fetchJobDescriptions();
    
    // Auto-fill project name if available?
    // if (widget.projectData != null) {
    //    _reqController.text = widget.projectData!['name'] ?? '';
    // }
  }
  




  Future<void> _fetchJobDescriptions() async {
     await _service.getJobDescriptions();
     // Currently we just fetch it as requested. 
     // If we need to use the data, we would store it.
  }
  
  Future<void> _submit() async {
     // Check if at least one field is filled? Or specifically reqController?
     // User says Input Field "Select intimation to" exists.
     // Assuming main Requirement field is mandatory? Or maybe either?
     // Existing check was only for reqController. I'll keep it or check both.
     
     if (_reqController.text.trim().isEmpty && _intimationController.text.trim().isEmpty) {
        Fluttertoast.showToast(msg: "Please enter requirement details");
        return;
     }
     
     setState(() { _isSubmitting = true; });
     
     try {
       final reqText = _reqController.text.trim();
       final intimationText = _intimationValue.trim(); // Use local value
       
       debugPrint("AddReq Submit: Req='$reqText', IntVal='$intimationText'");

       // Get ID from project data (id or uid)
       final id = widget.projectData?['id']?.toString() ?? widget.projectData?['uid']?.toString() ?? '';

       List<Map<String, String>> reqList = [];
       if (reqText.isNotEmpty) reqList.add({"name": reqText});
       if (intimationText.isNotEmpty) reqList.add({"name": intimationText});

       final payload = {
          "id": id,
          "requirement": reqList, 
       };
       
       debugPrint("Submitting Add Req Payload: $payload");

       final response = await _service.addRequirementToProject(payload);
       
       debugPrint("API Response: $response");

       bool success = response['success'] == true;
       String msg = response['message'] ?? "Unknown Error";

       // Inspect content for specific message/status
       if (response.containsKey('content')) {
          final content = response['content'];
          if (content is Map) {
             // Extract Message if present (It holds the detailed error like "Already Exists")
             if (content['Message'] != null && content['Message'].toString().isNotEmpty) {
                 msg = content['Message'].toString();
             } else if (content['message'] != null && content['message'].toString().isNotEmpty) {
                 msg = content['message'].toString();
             }
             
             // Check Result status (handle bool or string)
             if (content.containsKey('Result')) {
                 final res = content['Result'];
                 if (res == false || res.toString().toLowerCase() == 'false') {
                     success = false;
                 }
             }
          }
       }
       
       if (success) {
          Fluttertoast.showToast(msg: "Requirement Added Successfully");
          if (mounted) Navigator.pop(context, true);
       } else {
          // Sanitize message (Replace <br> with newlines, remove other tags)
          msg = msg.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
          msg = msg.replaceAll(RegExp(r'<[^>]*>'), ''); // Remove other HTML tags

          Fluttertoast.showToast(
             msg: msg.trim(),
             toastLength: Toast.LENGTH_LONG,
             gravity: ToastGravity.BOTTOM,
             backgroundColor: Colors.black87,
             textColor: Colors.white,
          );
       }
     } catch (e) {
        debugPrint("Submit Error: $e");
        Fluttertoast.showToast(msg: "Error: $e");
     } finally {
        if (mounted) setState(() { _isSubmitting = false; });
     }
  }





  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header (44px)
          Container(
             height: 44,
             width: double.infinity,
             color: theme.primaryColor,
             padding: const EdgeInsets.symmetric(horizontal: 0),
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
                      "Requirements View",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                 ),
                 PopupMenuButton<String>(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                    icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                    onSelected: (val) {
                       if (val == 'feedback') {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackPage()));
                       }
                    },
                    itemBuilder: (ctx) => [
                       const PopupMenuItem(value: 'feedback', child: Text("Feedback")),
                    ]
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
             child: RefreshIndicator(
                onRefresh: _fetchJobDescriptions,
                child: SingleChildScrollView(
                   padding: const EdgeInsets.all(16),
                   physics: const AlwaysScrollableScrollPhysics(),
                   child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         SizedBox(
                            height: 40,
                            child: ElevatedButton.icon(
                               onPressed: () {
                                  setState(() {
                                     _showRequirement = !_showRequirement;
                                  });
                               },
                               style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                     borderRadius: BorderRadius.circular(4),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                               ),
                               icon: Icon(_showRequirement ? Icons.remove : Icons.add, size: 18),
                               label: const Text('Add Requirements'),
                            ),
                         ),
                         const SizedBox(height: 8),
                         const Text("Requirements of Project", style: TextStyle(color: Colors.grey, fontSize: 12)),
                         
                         const SizedBox(height: 12),
                         if (_showRequirement)
                           TextFormField(
                              controller: _reqController,
                              maxLines: 4,
                            decoration: const InputDecoration(
                               hintText: "Example : Employee Management",
                               border: OutlineInputBorder(),
                               contentPadding: EdgeInsets.all(12),
                            ),
                         ),
                         
                         const SizedBox(height: 20),
                         const Text("Select intimation to", style: TextStyle(color: Colors.grey, fontSize: 12)),
                         const SizedBox(height: 8),
                         
                          TextFormField(
                             controller: _intimationController,
                             onChanged: (val) {
                                _intimationValue = val;
                                debugPrint("Intimation Update: $val");
                             },
                             decoration: const InputDecoration(
                                hintText: "Enter Intimation",
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.all(12),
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
         onPressed: _isSubmitting ? null : _submit,
         backgroundColor: theme.primaryColor,
         child: _isSubmitting 
           ? const CircularProgressIndicator(color: Colors.white) 
           : const Icon(Icons.check, color: Colors.white), 
      ),
    );
  }
}
