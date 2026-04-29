import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/bd_requirements_service.dart';
import 'package:fluttertoast/fluttertoast.dart';

class RequirementDesignsListPage extends StatefulWidget {
  final String reqId;

  const RequirementDesignsListPage({super.key, required this.reqId});

  @override
  State<RequirementDesignsListPage> createState() => _RequirementDesignsListPageState();
}

class _RequirementDesignsListPageState extends State<RequirementDesignsListPage> {
  final BdRequirementsService _service = BdRequirementsService();
  bool _isLoading = true;
  List<dynamic> _list = [];
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchDesigns();
  }

  Future<void> _fetchDesigns() async {
    try {
      final result = await _service.getRequirementDesigns(widget.reqId);
      
      bool success = result['success'] == true;
      dynamic content = result['content'];
      
      // Handle String content
      if (content is String) {
         try { content = jsonDecode(content); } catch (e) {}
      }
      
      List<dynamic> fetchedList = [];
      String? message; // Message to toast

      if (success && content is Map) {
          if (content['Result'] == true) {
             // Success with data
             if (content['Data'] is List) {
                fetchedList = content['Data'];
             } else if (content['Data'] is Map && content['Data']['lists'] is List) {
                fetchedList = content['Data']['lists'];
             }
          } else {
             // Logic success but Result false (e.g. "No details found")
             message = content['Message']?.toString();
          }
      } else {
          // Failure
          message = content is Map ? content['Message']?.toString() : (result['message']?.toString() ?? "Failed to load");
      }
      
      // Toast the message if exists
      if (message != null && message.isNotEmpty) {
         Fluttertoast.showToast(
            msg: message, 
            backgroundColor: (success && content['Result'] != true) ? Colors.black87 : Colors.red,
            textColor: Colors.white
         );
      }

      if (mounted) {
         setState(() {
            _list = fetchedList;
            _isLoading = false;
            _hasError = !success;
         });
      }
    } catch (e) {
      debugPrint("Fetch Designs Error: $e");
      Fluttertoast.showToast(msg: "Error: $e", backgroundColor: Colors.red, textColor: Colors.white);
      if (mounted) setState(() { _isLoading = false; _hasError = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header (Matched to RequirementFullView style: 44px height, No SafeArea wrapper to fill status bar area)
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Row(
              children: [
                // Back Icon (Left)
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "Business Requirement Design",
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                
                // Close Icon (Right)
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
               : _list.isEmpty 
                   ? const SizedBox.shrink() 
                   : ListView.separated(
                       padding: const EdgeInsets.all(12),
                       itemCount: _list.length,
                       separatorBuilder: (_, __) => const Divider(),
                       itemBuilder: (ctx, i) {
                          final item = _list[i];
                          final desc = item['description'] ?? 'No Description';
                          final ver = item['version_name'] ?? item['version_id'] ?? '';
                          
                          return ListTile(
                             title: Text(desc, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                             subtitle: Text("Version: $ver", style: const TextStyle(fontSize: 12)),
                             trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                          );
                       }
                     ),
          ),
        ],
      ),
    );
  }
}
