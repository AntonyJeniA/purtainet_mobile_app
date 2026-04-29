import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/wip_service.dart';

class UpdateWipDialog extends StatefulWidget {
  final String ticketCode;
  final VoidCallback? onWipSaved;

  const UpdateWipDialog({
    super.key,
    required this.ticketCode,
    this.onWipSaved,
  });

  @override
  State<UpdateWipDialog> createState() => _UpdateWipDialogState();
}

class _UpdateWipDialogState extends State<UpdateWipDialog> {
  final WipService _wipService = WipService();
  final TextEditingController _contentController = TextEditingController();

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
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _wipService.getWipData(widget.ticketCode);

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
      taskCode: widget.ticketCode,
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

        // Call callback to refresh ticket list
        widget.onWipSaved?.call();

        // Close dialog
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
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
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
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: _buildForm(),
                ),
              ),
            if (!_isLoading && _errorMessage == null) _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.update, color: Colors.white),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Update WIP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status Dropdown
        _buildLabel('Select Status'),
        const SizedBox(height: 8),
        _buildStatusDropdown(),
        const SizedBox(height: 20),

        // Stage Dropdown
        _buildLabel('Select Stage'),
        const SizedBox(height: 8),
        _buildStageDropdown(),
        const SizedBox(height: 20),

        // Reporting To Dropdown
        _buildLabel('Reporting To'),
        const SizedBox(height: 8),
        _buildReportingDropdown(),
        const SizedBox(height: 20),

        // Content/Remarks
        _buildLabel('Content / Remarks'),
        const SizedBox(height: 8),
        _buildContentField(),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      ),
    );
  }

  Widget _buildStatusDropdown() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedStatusId,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          items: _statusList.map((status) {
            final statusId = status['status_id'].toString();
            final statusName = status['status_name'] ?? '';
            final statusColor = _getColorFromName(status['status_color']);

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
          onChanged: (value) {
            setState(() {
              _selectedStatusId = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildStageDropdown() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedStageId,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          items: _stagesList.map((stage) {
            final stageId = stage['stage_id'].toString();
            final stageName = stage['stage_name'] ?? '';

            return DropdownMenuItem<String>(
              value: stageId,
              child: Text(stageName),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedStageId = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildReportingDropdown() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedReportingId,
          isExpanded: true,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          items: _userList.map((user) {
            final userId = user['user_id'].toString();
            final userName = user['user_name'] ?? '';

            return DropdownMenuItem<String>(
              value: userId,
              child: Text(userName),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedReportingId = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildContentField() {
    return TextField(
      controller: _contentController,
      maxLines: 5,
      decoration: InputDecoration(
        hintText: 'Enter your remarks or update...',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Theme.of(context).primaryColor),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: _isSaving ? null : _saveWip,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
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
