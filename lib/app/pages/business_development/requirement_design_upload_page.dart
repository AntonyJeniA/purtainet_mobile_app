import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/bd_requirements_service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';

class RequirementDesignUploadPage extends StatefulWidget {
  final String reqId;

  const RequirementDesignUploadPage({super.key, required this.reqId});

  @override
  State<RequirementDesignUploadPage> createState() => _RequirementDesignUploadPageState();
}

class _RequirementDesignUploadPageState extends State<RequirementDesignUploadPage> {
  final BdRequirementsService _service = BdRequirementsService();
  
  List<dynamic> _versions = [];
  String? _selectedVersionId;
  final TextEditingController _descController = TextEditingController();
  List<PlatformFile> _pickedFiles = [];
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchVersions();
  }

  Future<void> _fetchVersions() async {
    try {
      final result = await _service.getVersions();
      
      Map<String, dynamic>? dataMap;
      
      if (result['success'] == true) {
         dynamic content = result['content'];
         if (content is String) {
            try { content = jsonDecode(content); } catch(e) {/* ignore */}
         }
         
         if (content is Map) {
            if (content['Data'] is Map) {
               dataMap = content['Data'];
            } else if (content['Data'] is String) {
               try { dataMap = jsonDecode(content['Data']); } catch(e) {/* ignore */}
            }
         }
         
         if (dataMap != null && dataMap['lists'] is List) {
             if (mounted) {
               setState(() {
                  _versions = dataMap!['lists'];
                  _isLoading = false;
               });
             }
             return;
         }
      }
    } catch (e) {
      debugPrint("Version Fetch Error: $e");
    }
    
    if (mounted) setState(() { _isLoading = false; });
  }

  Future<void> _submit() async {
     if (_selectedVersionId == null) {
       Fluttertoast.showToast(msg: "Please select a version");
       return;
     }

     setState(() { _isSubmitting = true; });

     try {
       // Attempt to fix server 'no default value' error by sending is_deleted explicitly
       final formData = FormData.fromMap({
         "req_id": widget.reqId,
         "version_id": _selectedVersionId,
         "description": _descController.text,
         "is_deleted": "0", 
         "status": "1",
       });

       for (var file in _pickedFiles) {
          if (file.path != null) {
             formData.files.add(MapEntry(
                "file[]",
                await MultipartFile.fromFile(file.path!, filename: file.name),
             ));
          }
       }

       final result = await _service.uploadRequirementDesign(formData);
       
       bool isSuccess = result['success'] == true;
       dynamic content = result['content'];
       
       if (content is String) {
          try { content = jsonDecode(content); } catch (e) { isSuccess = false; }
       }
       
       if (isSuccess && content is Map) {
          if (content.containsKey('Result') && content['Result'] != true) {
             isSuccess = false;
          }
       }

       if (isSuccess) {
          Fluttertoast.showToast(msg: "Design Uploaded Successfully", backgroundColor: Colors.black, textColor: Colors.white);
          if (mounted) Navigator.pop(context, true); 
       } else {
          String msg = "Upload Failed";
          
          if (content is Map) {
             msg = content['Message']?.toString() ?? result['message']?.toString() ?? msg;
          } else if (content is String) {
             msg = content;
          } else if (result['message'] != null) {
             msg = result['message'].toString();
          }
          
          // Friendly Error Mapping
          if (msg.contains("SQL") || msg.contains("Field 'is_deleted'")) {
             msg = "Server Error: Unable to save design (Database Issue).";
          } else if (msg.contains("<br>")) {
             msg = msg.replaceAll(RegExp(r'<[^>]*>'), ''); // Strip HTML
             if (msg.length > 100) msg = "Server Error: Request failed.";
          }
          
          Fluttertoast.showToast(msg: msg, backgroundColor: Colors.red, textColor: Colors.white);
       }
     } catch (e) {
        debugPrint("Upload Error: $e");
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
          // Header (Custom 44px)
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Row(
              children: [
                IconButton(
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                  onPressed: () => Navigator.pop(context),
                ),
                
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "Requirement Designs Upload",
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),

                IconButton(
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.close, color: Colors.white, size: 24),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   const Text(
                     "Select version:", 
                     style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)
                   ),
                   const SizedBox(height: 8),
                   
                   // Dropdown
                   _isLoading 
                      ? const LinearProgressIndicator() 
                      : DropdownButtonFormField<String>(
                          value: _selectedVersionId,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 14, color: Colors.black),
                          items: _versions.map<DropdownMenuItem<String>>((v) {
                             return DropdownMenuItem(
                               value: v['id']?.toString(),
                               child: Text(v['name']?.toString() ?? '', style: const TextStyle(fontSize: 14)),
                             );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedVersionId = val),
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(borderSide: BorderSide(color: Colors.black87)),
                            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black87)),
                            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
                            isDense: true,
                          ),
                          hint: const Text("Select", style: TextStyle(fontSize: 14)),
                        ),
                   
                   const SizedBox(height: 20),
                   const Text("Description:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                   const SizedBox(height: 8),
                   TextFormField(
                      controller: _descController,
                      maxLines: 4,
                      style: const TextStyle(fontSize: 14),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(borderSide: BorderSide(color: Colors.black87)),
                        enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black87)),
                        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.black, width: 2)),
                        hintText: "Enter description...",
                        hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                        contentPadding: EdgeInsets.all(12),
                      ),
                   ),
                   
                   const SizedBox(height: 20),
                   // File Button
                   InkWell(
                       onTap: () async {
                          try {
                             final result = await FilePicker.platform.pickFiles(allowMultiple: true);
                             if (result != null) {
                                setState(() { _pickedFiles = result.files; });
                             }
                          } catch (e) { debugPrint("Picker Error $e"); }
                       },
                       child: Padding(
                         padding: const EdgeInsets.symmetric(vertical: 8.0),
                         child: Row(
                           mainAxisSize: MainAxisSize.min,
                           children: [
                             Icon(Icons.attach_file, size: 22, color: Colors.grey[800]),
                             const SizedBox(width: 8),
                             Text(
                               "Attach Files",
                               style: TextStyle(fontSize: 14, color: Colors.grey[800], fontWeight: FontWeight.w500),
                             ),
                           ],
                         ),
                       ),
                   ),
                   
                   if (_pickedFiles.isNotEmpty)
                     Padding(
                       padding: const EdgeInsets.only(top: 8.0),
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: _pickedFiles.map((f) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(f.name, style: const TextStyle(fontSize: 13, color: Colors.teal)),
                         )).toList(),
                       ),
                     ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      floatingActionButton: FloatingActionButton(
        onPressed: _isSubmitting ? null : _submit,
        backgroundColor: theme.primaryColor,
        child: _isSubmitting 
           ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
           : const Icon(Icons.check, color: Colors.white),
      ),
    );
  }
}
