import 'package:flutter/material.dart';
import '../diary_content_view.dart';
import '../diary_edit_view.dart';
import '../diary_tag_list_view.dart';
import 'package:provider/provider.dart';
import '../../../providers/diary_provider.dart';
import '../../../core/helpers/fuctions/toast_helper.dart';


class MobileDiaryGridItem extends StatelessWidget {
  final dynamic item;
  final VoidCallback onRefresh;

  const MobileDiaryGridItem({
    super.key,
    required this.item,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    final taggedBy = item['names_shared_by']?.toString() ?? '';
    final taggedTo = item['names_shared_to']?.toString() ?? '';
    final createdBy = item['created_by']?.toString() ?? '';
    final subject = item['subject']?.toString() ?? 'No Subject';
    final createdAt = item['created_at']?.toString().split(' ')[0] ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Expand Menu - TRUE TOP LEFT CORNER
          Positioned(
            top: -6,
            left: -8,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black, size: 28),
                offset: const Offset(10, 30),
                onSelected: (value) async {
                  // SAFE NAVIGATION HANDLER
                  if (!context.mounted) return;
                  
                  debugPrint('Selected menu item: $value');
                  
                  if (value == 'View Content') {
                    final itemMap = item is Map ? item : Map<String, dynamic>.from(item as dynamic);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryContentView(diaryItem: itemMap),
                      ),
                    );
                  } else if (value == 'Edit') {
                    final itemMap =
                        item is Map ? item : Map<String, dynamic>.from(item as dynamic);
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryEditView(diaryItem: itemMap),
                      ),
                    );

                    if (result == true && context.mounted) {
                      onRefresh(); // Refresh the main list to see reflections
                    }
                  } else if (value == 'Tag List') {
                    final itemMap =
                        item is Map ? item : Map<String, dynamic>.from(item as dynamic);
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryTagListView(diaryItem: itemMap),
                      ),
                    );
                    if (result == true && context.mounted) {
                      onRefresh();
                    }
                  } else if (value == 'Remove') {
                    final itemMap =
                        item is Map ? item : Map<String, dynamic>.from(item as dynamic);
                    final code = itemMap['code']?.toString() ?? '';
                    _showRemoveConfirmation(context, code);
                  }
                },
                itemBuilder: (context) {
                  // Check item permissions - my_tag determines if user can edit/delete
                  final itemMap = item is Map ? item : Map<String, dynamic>.from(item as dynamic);
                  final myTag = itemMap['my_tag'];
                  
                  // REVERSED LOGIC: If my_tag is FALSE, user has full permissions
                  // If my_tag is TRUE, user can only view
                  final canEdit = !(myTag == true || myTag == 'true' || myTag == '1');

                  return [
                    _buildMenuItem('View Content', Icons.visibility_outlined),
                    
                    if (canEdit)
                      _buildMenuItem('Edit', Icons.edit_outlined),
                    
                    if (canEdit)
                      _buildMenuItem('Remove', Icons.delete_outline),
                    
                    if (canEdit)
                      _buildMenuItem('Tag List', Icons.info_outline),
                  ];
                },
              ),
          ),
          
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Text(
                    createdBy,
                    style: TextStyle(color: Colors.black.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const Spacer(),
                if (taggedBy.isNotEmpty)
                  _buildSmallTaggedText('By:', taggedBy, Colors.black87),
                if (taggedTo.isNotEmpty)
                  _buildSmallTaggedText('To:', taggedTo, Colors.black87),
                
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    createdAt,
                    style: TextStyle(fontSize: 9, color: Colors.black.withOpacity(0.5)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallTaggedText(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasPermission(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      final lower = value.toLowerCase();
      return lower == '1' || lower == 'true' || lower == 'yes';
    }
    if (value is num) return value == 1;
    return false;
  }

  PopupMenuItem<String> _buildMenuItem(String text, IconData icon) {
    return PopupMenuItem<String>(
      height: 38,
      value: text,
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontSize: 13, color: Colors.black)),
        ],
      ),
    );
  }

  void _showRemoveConfirmation(BuildContext context, String code) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Diary'),
        content: const Text('Are you sure you want to remove this diary entry?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final diaryProvider = context.read<DiaryProvider>();
              Navigator.pop(dialogContext);

              final result = await diaryProvider.deleteDiaryEntry(code);
              if (context.mounted) {
                if (result['success']) {
                  ToastHelper.showSuccess(context, result['message']);
                  onRefresh();
                } else {
                  ToastHelper.showError(context, result['message']);
                }
              }
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
