import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/diary_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';

class DiaryEditView extends StatefulWidget {
  final Map<String, dynamic> diaryItem;

  const DiaryEditView({super.key, required this.diaryItem});

  @override
  State<DiaryEditView> createState() => _DiaryEditViewState();
}

class _DiaryEditViewState extends State<DiaryEditView> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _subjectController;
  final TextEditingController _descriptionController = TextEditingController();
  bool _showDescription = false;

  @override
  void initState() {
    super.initState();
    _subjectController =
        TextEditingController(text: widget.diaryItem['subject'] ?? '');
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdate() async {
    if (!_formKey.currentState!.validate()) return;

    final code = widget.diaryItem['code']?.toString() ?? '';
    final subject = _subjectController.text.trim();
    final description = _descriptionController.text.trim();
    
    // Payload expects description as a list of strings
    final List<String> descriptionList = description.isNotEmpty ? [description] : [];

    final result = await context.read<DiaryProvider>().editDiary(
      code: code,
      subject: subject,
      descriptions: descriptionList,
    );

    if (mounted) {
      if (result['success']) {
        ToastHelper.showSuccess(context, result['message'] ?? 'Updated successfully');
        Navigator.pop(context, true); // Return true to trigger refresh
      } else {
        ToastHelper.showError(context, result['message'] ?? 'Update failed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Reuse the exact header style from DiaryContentView/NewTicketPage
    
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
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Edit Diary',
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
                    // Subject Field
                    const Text(
                      'Subject',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _subjectController,
                      decoration: InputDecoration(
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
                          child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 48),
                      ),
                      validator: (value) {
                         if (value == null || value.isEmpty) {
                           return 'Subject is required';
                         }
                         return null;
                      },
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Add Description Button
                    SizedBox(
                      height: 40,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _showDescription = !_showDescription;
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
                        icon: Icon(_showDescription ? Icons.remove : Icons.add, size: 18),
                        label: const Text('Add Description'),
                      ),
                    ),
                    
                    if (_showDescription) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Enter Description',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 5,
                        decoration: InputDecoration(
                           hintText: 'Enter Description',
                           hintStyle: TextStyle(color: Colors.grey[400]),
                           filled: true,
                           fillColor: Colors.white,
                           border: OutlineInputBorder(
                             borderRadius: BorderRadius.circular(4),
                             borderSide: BorderSide(color: Colors.grey[300]!),
                           ),
                           enabledBorder: OutlineInputBorder(
                             borderRadius: BorderRadius.circular(4),
                             borderSide: BorderSide(color: Colors.grey[300]!),
                           ),
                           focusedBorder: OutlineInputBorder(
                             borderRadius: BorderRadius.circular(4),
                             borderSide: BorderSide(color: theme.primaryColor, width: 1.5),
                           ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: context.watch<DiaryProvider>().isEditLoading ? null : _handleUpdate,
        backgroundColor: theme.primaryColor,
        child: context.watch<DiaryProvider>().isEditLoading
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
}
