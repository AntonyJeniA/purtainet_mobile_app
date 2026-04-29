import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/wip_service.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';
import 'package:image_picker/image_picker.dart';

class UpdateWipPage extends StatefulWidget {
  final String? ticketTitle;
  final String? ticketId;

  const UpdateWipPage({
    super.key,
    this.ticketTitle,
    this.ticketId,
  });

  @override
  State<UpdateWipPage> createState() => _UpdateWipPageState();
}

class _UpdateWipPageState extends State<UpdateWipPage> {
  final WipService _wipService = WipService();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  Map<String, dynamic>? _wipData;
  String? _selectedStatusId;
  String? _selectedStageId;
  String? _selectedReportingId;

  List<dynamic> _statusList = [];
  List<dynamic> _stagesList = [];
  List<dynamic> _userList = [];
  List<XFile> _selectedFiles = [];

  @override
  void initState() {
    super.initState();
    _loadWipData();
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadWipData() async {
    if (widget.ticketId == null || widget.ticketId!.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Invalid ticket ID';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _wipService.getWipData(widget.ticketId!);

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success'] == true) {
          _wipData = result['data'];
          _statusList = _wipData?['status'] ?? [];
          _stagesList = _wipData?['stages'] ?? [];
          _userList = _wipData?['user_list'] ?? [];

          // Set default values
          _selectedStatusId = _wipData?['default_status'];
          _selectedStageId = _wipData?['default_stages'];
          _selectedReportingId = _wipData?['default_reporting'];
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          _selectedFiles.addAll(images);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${images.length} file(s) selected'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking files: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  Future<void> _saveWip() async {
    if (_selectedStatusId == null ||
        _selectedStageId == null ||
        _selectedReportingId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter content/remarks'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final result = await _wipService.saveWip(
      taskCode: widget.ticketId!,
      statusId: _selectedStatusId!,
      stageId: _selectedStageId!,
      content: _contentController.text.trim(),
      reportingId: _selectedReportingId!,
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
      });

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'WIP saved successfully'),
            backgroundColor: Colors.green,
          ),
        );

        // Return true to indicate success
        Navigator.pop(context, true);
      } else {
        // Handle error message - it can be a String or Map
        String errorMessage = 'Failed to save WIP';
        if (result['message'] != null) {
          if (result['message'] is String) {
            errorMessage = result['message'];
          } else if (result['message'] is Map) {
            errorMessage = result['message']['Message'] ?? errorMessage;
          }
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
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
                const Expanded(
                  child: Text(
                    'Update WIP',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.refresh,
                      color: Colors.white, size: 20),
                  onPressed: _loadWipData,
                  tooltip: 'Refresh',
                ),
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
                          SizedBox(width: 8),
                          Text('Feedback'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadWipData,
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
                                onPressed: _loadWipData,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : Form(
                          key: _formKey,
                          child: Column(
                            children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.all(isMobile ? 16 : 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Ticket Title
                                if (widget.ticketTitle != null) ...[
                                  Text(
                                    widget.ticketTitle!,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: Colors.grey[800],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                // Remarks Field
                                Text(
                                  'Enter Remarks ( Max : 1000 letters )',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.textTheme.bodyMedium?.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _contentController,
                                  maxLines: 6,
                                  maxLength: 1000,
                                  style: const TextStyle(fontSize: 14),
                                  decoration: InputDecoration(
                                    hintText: 'Example : Starting the task',
                                    hintStyle:
                                        TextStyle(color: Colors.grey[400]),
                                    filled: true,
                                    fillColor: theme.colorScheme.primaryContainer,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide:
                                          BorderSide(color: theme.colorScheme.outline),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide:
                                          BorderSide(color: theme.colorScheme.outline),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                      borderSide: BorderSide(
                                          color: theme.primaryColor, width: 2),
                                    ),
                                    contentPadding: const EdgeInsets.all(12),
                                    counterStyle: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Stage, Status, and Reporting Row
                                if (isMobile) ...[
                                  _buildMobileFields(theme),
                                ] else ...[
                                  _buildDesktopFields(theme),
                                ],

                                const SizedBox(height: 20),

                                // Upload Files
                                Text(
                                  'Upload files',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.textTheme.bodyMedium?.color,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: _pickImages,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.grey[300],
                                        foregroundColor: Colors.black87,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                                      child: const Text('Choose files'),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      _selectedFiles.isEmpty
                                          ? 'No file chosen'
                                          : '${_selectedFiles.length} file(s) selected',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),

                                // Show selected files
                                if (_selectedFiles.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _selectedFiles
                                        .asMap()
                                        .entries
                                        .map((entry) {
                                      final index = entry.key;
                                      final file = entry.value;
                                      return Chip(
                                        label: Text(
                                          file.name,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        deleteIcon:
                                            const Icon(Icons.close, size: 18),
                                        onDeleted: () => _removeFile(index),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                        // Bottom Action Bar
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 16 : 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primaryColor,
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 4,
                                offset: Offset(0, -2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ElevatedButton(
                                onPressed: _isSaving ? null : _saveWip,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.secondary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 24 : 32,
                                    vertical: 12,
                                  ),
                                ),
                                child: _isSaving
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    : const Text('Save'),
                              ),
                              const SizedBox(width: 12),
                              ElevatedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.pop(context),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.secondary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isMobile ? 24 : 32,
                                    vertical: 12,
                                  ),
                                ),
                                child: const Text('Cancel'),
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
          );
  }

  Widget _buildDesktopFields(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildDropdownField(
            label: 'Select Stage',
            value: _selectedStageId,
            items: _stagesList,
            idKey: 'stage_id',
            nameKey: 'stage_name',
            onChanged: (value) {
              setState(() => _selectedStageId = value);
            },
            theme: theme,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatusDropdownField(
            label: 'Select Status',
            value: _selectedStatusId,
            items: _statusList,
            onChanged: (value) {
              setState(() => _selectedStatusId = value);
            },
            theme: theme,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildDropdownField(
            label: 'Select Reporting',
            value: _selectedReportingId,
            items: _userList,
            idKey: 'user_id',
            nameKey: 'user_name',
            onChanged: (value) {
              setState(() => _selectedReportingId = value);
            },
            theme: theme,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileFields(ThemeData theme) {
    return Column(
      children: [
        _buildDropdownField(
          label: 'Select Stage',
          value: _selectedStageId,
          items: _stagesList,
          idKey: 'stage_id',
          nameKey: 'stage_name',
          onChanged: (value) {
            setState(() => _selectedStageId = value);
          },
          theme: theme,
        ),
        const SizedBox(height: 16),
        _buildStatusDropdownField(
          label: 'Select Status',
          value: _selectedStatusId,
          items: _statusList,
          onChanged: (value) {
            setState(() => _selectedStatusId = value);
          },
          theme: theme,
        ),
        const SizedBox(height: 16),
        _buildDropdownField(
          label: 'Select Reporting',
          value: _selectedReportingId,
          items: _userList,
          idKey: 'user_id',
          nameKey: 'user_name',
          onChanged: (value) {
            setState(() => _selectedReportingId = value);
          },
          theme: theme,
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String? value,
    required List<dynamic> items,
    required String idKey,
    required String nameKey,
    required Function(String?) onChanged,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[400]!),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: const Icon(Icons.info_outline,
                    color: Colors.white, size: 20),
              ),
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(4),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: value,
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      items: items.map((item) {
                        final id = item[idKey].toString();
                        final name = item[nameKey] ?? '';

                        return DropdownMenuItem<String>(
                          value: id,
                          child: Text(name),
                        );
                      }).toList(),
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusDropdownField({
    required String label,
    required String? value,
    required List<dynamic> items,
    required Function(String?) onChanged,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[700],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[400]!),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    bottomLeft: Radius.circular(4),
                  ),
                ),
                child: const Icon(Icons.info_outline,
                    color: Colors.white, size: 20),
              ),
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(4),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: value,
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      items: items.map((status) {
                        final statusId = status['status_id'].toString();
                        final statusName = status['status_name'] ?? '';
                        final statusColor =
                            _getColorFromName(status['status_color']);

                        return DropdownMenuItem<String>(
                          value: statusId,
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(statusName),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: onChanged,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getColorFromName(String? colorName) {
    switch (colorName?.toLowerCase()) {
      case 'red':
        return Colors.red;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'grey':
      case 'gray':
        return Colors.grey;
      case 'black':
        return Colors.black;
      case 'yellow':
        return Colors.yellow;
      case 'blue':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
