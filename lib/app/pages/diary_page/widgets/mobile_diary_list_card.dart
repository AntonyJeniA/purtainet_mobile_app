import 'package:flutter/material.dart';
import '../diary_content_view.dart';
import '../diary_edit_view.dart';
import '../diary_tag_list_view.dart';
import 'package:provider/provider.dart';
import '../../../providers/diary_provider.dart';
import '../../../core/helpers/fuctions/toast_helper.dart';

class MobileDiaryListCard extends StatelessWidget {
  final dynamic item;
  final VoidCallback onRefresh;

  const MobileDiaryListCard({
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
    final createdAt = item['created_at']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Expand Icon + Subject + Created By (TOP RIGHT)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 4, 12, 4), // Removed left padding completely
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMenuButton(context, primaryColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subject,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                   createdBy,
                                   style: TextStyle(
                                     color: Colors.black.withOpacity(0.6), 
                                     fontSize: 11, 
                                     fontWeight: FontWeight.bold
                                   ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Row 2: Tagged By & To
          if (taggedBy.isNotEmpty || taggedTo.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Wrap(
                spacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                   if (taggedBy.isNotEmpty)
                      _buildInlineTaggedText('By:', taggedBy, Colors.black87),
                   if (taggedTo.isNotEmpty)
                      _buildInlineTaggedText('To:', taggedTo, Colors.black87),
                ],
              ),
            ),
          
          // Row 3: Created At
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Align(
              alignment: Alignment.bottomRight,
              child: Text(
                createdAt,
                style: TextStyle(fontSize: 9, color: Colors.black.withOpacity(0.5), fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, Color primaryColor) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      offset: const Offset(0, 35),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2, vertical: 8),
        child: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black, size: 28),
      ),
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
    );
  }

  Widget _buildInlineTaggedText(String label, String value, Color color) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
          TextSpan(
            text: value,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w400),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _buildMenuItem(String text, IconData icon) {
    return PopupMenuItem<String>(
      value: text,
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black),
          const SizedBox(width: 12),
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
