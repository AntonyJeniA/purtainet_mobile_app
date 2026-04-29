import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/bd_requirements_service.dart';
import 'package:purta_i_net/app/pages/business_development/requirement_design_upload_page.dart';
import 'package:purta_i_net/app/pages/business_development/requirement_designs_list_page.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'dart:convert';

class BdRequirementFullViewPage extends StatefulWidget {
  final Map<String, dynamic> projectData;

  const BdRequirementFullViewPage({super.key, required this.projectData});

  @override
  State<BdRequirementFullViewPage> createState() => _BdRequirementFullViewPageState();
}

class _BdRequirementFullViewPageState extends State<BdRequirementFullViewPage> {
  late Map<String, dynamic> _projectData;
  final BdRequirementsService _service = BdRequirementsService();
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _projectData = widget.projectData;
  }

  Future<void> _handleRefresh() async {
    final searchKey = _projectData['p_key'] ?? _projectData['code'] ?? '';
    if (searchKey.toString().isEmpty || searchKey == 'NA') {
      return;
    }

    try {
      final result = await _service.getBdLists(key: searchKey, noOfRecords: 1);
      if (result['success'] == true) {
        final data = result['content']?['Data']?['list'] as List?;
        if (data != null && data.isNotEmpty) {
           final updatedItem = data.first;
           if (mounted) {
             setState(() {
               _projectData = Map<String, dynamic>.from(updatedItem);
               _isUpdating = false;
             });
           }
        }
      }
    } catch (e) {
      debugPrint("Refresh Error: $e");
    }
  }
  
  Future<void> _updateRequirement(String id, String text, [List<PlatformFile>? files]) async {
      setState(() { _isUpdating = true; });

      try {
        final formData = FormData.fromMap({
           "requirement_id": id,
           "name": text,
        });
        
        if (files != null && files.isNotEmpty) {
            for (var file in files) {
               if (file.path != null) {
                  formData.files.add(MapEntry(
                     "file[]",
                     await MultipartFile.fromFile(file.path!, filename: file.name),
                  ));
               }
            }
        }
        
        final result = await _service.updateRequirement(formData);
        
        final bool isSuccess = result['success'] == true || result['content']?['Result'] == true;
        
        if (isSuccess) {
           final content = result['content'];
           String msg = 'Requirement Updated';
           if (content is Map) {
               msg = content['Message']?.toString() ?? msg;
           } else if (result['Message'] != null) {
               msg = result['Message'].toString();
           }
           Fluttertoast.showToast(msg: msg, backgroundColor: Colors.black, textColor: Colors.white);
           await _handleRefresh();
        } else {
           String errorMsg = "Update Failed";
           if (result['content'] is Map) {
              errorMsg = result['content']['Message']?.toString() ?? errorMsg;
           } else {
              errorMsg = result['message']?.toString() ?? errorMsg;
           }
           Fluttertoast.showToast(msg: errorMsg, backgroundColor: Colors.red, textColor: Colors.white);
           setState(() { _isUpdating = false; });
        }
      } catch (e) {
         debugPrint("Error Update: $e");
         Fluttertoast.showToast(msg: "Error: $e");
         setState(() { _isUpdating = false; });
      }
  }
  
  void _showEditDialog(Map<String, dynamic> reqItem) {
    final TextEditingController controller = TextEditingController(text: reqItem['requirement'] ?? reqItem['particulars'] ?? '');
    List<PlatformFile> pickedFiles = [];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final theme = Theme.of(context);
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              titlePadding: const EdgeInsets.all(0),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              
              title: Container(
                color: theme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                width: double.infinity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Requirements", style: TextStyle(color: Colors.white, fontSize: 16)),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close, color: Colors.white, size: 20),
                    )
                  ],
                ),
              ), 
              
              content: Column(
                 mainAxisSize: MainAxisSize.min,
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                    const SizedBox(height: 16),
                    Text("Requirement of Projet", style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                       controller: controller,
                       maxLines: 4,
                       decoration: const InputDecoration(
                         border: OutlineInputBorder(),
                         hintText: "Enter requirements",
                       ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton(
                           onPressed: () async {
                              try {
                                 final result = await FilePicker.platform.pickFiles(allowMultiple: true);
                                 if (result != null) {
                                    setStateDialog(() {
                                       pickedFiles = result.files;
                                    });
                                 }
                              } catch (e) {
                                 debugPrint("File Picker Error: $e");
                              }
                           }, 
                           child: const Text("Choose files"),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(
                           pickedFiles.isEmpty ? "No file chosen" : "${pickedFiles.length} file(s) selected", 
                           style: const TextStyle(fontSize: 12, color: Colors.grey),
                           overflow: TextOverflow.ellipsis,
                        )),
                      ],
                    ),
                     const SizedBox(height: 4),
                     const Text("Sample images of requirement", style: TextStyle(color: Colors.teal, fontSize: 12)),
                     const SizedBox(height: 20),
                     
                     Align(
                       alignment: Alignment.centerRight,
                       child: FloatingActionButton(
                         onPressed: () {
                            final newText = controller.text;
                            Navigator.pop(context);
                            _updateRequirement(reqItem['id'].toString(), newText, pickedFiles);
                         },
                         backgroundColor: theme.primaryColor,
                         elevation: 2,
                         mini: false,
                         child: const Icon(Icons.check, color: Colors.white),
                       ),
                     ),
                     const SizedBox(height: 8),
                 ]
              ),
            );
          }
        );
      }
    );
  }


  // --- NEW UPLOAD REQUIREMENT DESIGN LOGIC (Separate Page) ---
  
  void _showUploadDesignPage(Map<String, dynamic> reqItem) {
     Navigator.push(
       context,
       MaterialPageRoute(
         builder: (context) => RequirementDesignUploadPage(
            reqId: reqItem['id']?.toString() ?? ''
         ),
       ),
     ).then((value) {
        // If upload was successful (value == true), refresh the list (optional, if designs are shown here)
        // User asked to 'refresh page' in general context, so updating the data ensures consistency.
        if (value == true) {
           _handleRefresh();
        }
     });
  }



  @override
  Widget build(BuildContext context) {
    // Extract data
    final name = _projectData['name'] ?? '****** Not Available ******';
    final keyword = _projectData['p_key'] ?? 'NA';
    final details = _projectData['details'] ?? '';
    final List requirements = (_projectData['reqs'] as List?) ?? [];
    
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Header
          Container(
            height: 44,
            width: double.infinity,
            color: primaryColor,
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
                    "Requirement Fullview",
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                if (_isUpdating) 
                   const Padding(
                     padding: EdgeInsets.only(right: 16),
                     child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                   )
                else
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
              onRefresh: _handleRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 16.0),
                        child: Text(
                          "Project Requirements",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500
                          ),
                        ),
                      ),
                    ),
                    
                    // Project Info Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.red.shade200),
                        borderRadius: BorderRadius.circular(4),
                        color: const Color(0xFFFFFFF0),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                           _buildInfoRow("Name of the Project : ", name),
                           const SizedBox(height: 12),
                           _buildInfoRow("Proposed Key Word : ", keyword),
                           const SizedBox(height: 12),
                           _buildInfoRow("Details of Project : ", details),
                        ],
                      ),
                    ),
                    
                    // Card Body
                    if (requirements.isEmpty)
                       Container(
                         margin: const EdgeInsets.only(top: 16),
                         padding: const EdgeInsets.all(20),
                         decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300)),
                         child: const Center(child: Text("No requirements added yet.")),
                       )
                    else
                       ListView.builder(
                         shrinkWrap: true,
                         physics: const NeverScrollableScrollPhysics(),
                         itemCount: requirements.length,
                         itemBuilder: (context, index) {
                           final req = requirements[index];
                           final slNo = req['SlNo.']?.toString() ?? "${index + 1}";
                           final text = req['requirement'] ?? req['particulars'] ?? '';
                           
                           return Container(
                             margin: const EdgeInsets.symmetric(vertical: 8),
                             decoration: BoxDecoration(
                               color: Colors.white,
                               borderRadius: BorderRadius.circular(12),
                               border: Border.all(color: Colors.black87),
                             ),
                             child: Stack(
                               children: [
                                 // Content
                                 Padding(
                                   padding: const EdgeInsets.fromLTRB(16, 16, 50, 16),
                                   child: Text(
                                     "$slNo. $text",
                                     style: const TextStyle(
                                       fontSize: 14, 
                                       fontWeight: FontWeight.bold,
                                       height: 1.4,
                                     ),
                                   ),
                                 ),
                                 
                                 // Icons Column (Right Side)
                                 Positioned(
                                    right: 8, top: 8, bottom: 8,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                         // Edit Icon (Top Right)
                                         InkWell(
                                            onTap: () {
                                              _showEditDialog(req);
                                            },
                                            child: Container(
                                              width: 28, height: 28,
                                              decoration: BoxDecoration(
                                                color: primaryColor,
                                                borderRadius: BorderRadius.circular(4)
                                              ),
                                              child: const Icon(Icons.edit, color: Colors.white, size: 16),
                                            ),
                                         ),

                                         // Bottom Icons
                                         Row(
                                           mainAxisSize: MainAxisSize.min,
                                           children: [
                                              // Add Icon (Upload Design Page)
                                              InkWell(
                                                onTap: () => _showUploadDesignPage(req),
                                                child: Icon(Icons.add, color: primaryColor, size: 28),
                                              ),
                                              const SizedBox(width: 8),
                                              // Eye Icon
                                              InkWell(
                                                onTap: () {
                                                   if (req['id'] != null) {
                                                     Navigator.push(context, MaterialPageRoute(builder: (context) => RequirementDesignsListPage(reqId: req['id'].toString())));
                                                   }
                                                },
                                                child: const Icon(Icons.remove_red_eye_outlined, color: Colors.teal, size: 24),
                                              ),
                                           ],
                                         )
                                      ],
                                    ),
                                 )
                               ],
                             ),
                           );
                         },
                       ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black87, fontSize: 14),
        children: [
          TextSpan(text: label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
          TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        ],
      ),
    );
  }
}
