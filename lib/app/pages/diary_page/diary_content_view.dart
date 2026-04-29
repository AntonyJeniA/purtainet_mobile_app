import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/diary_provider.dart';
import '../tickets_page/feedback_page.dart';  // Import FeedbackPage
import 'diary_edit_view.dart';
import '../../core/helpers/fuctions/toast_helper.dart';

class DiaryContentView extends StatefulWidget {
  final Map<String, dynamic> diaryItem;

  const DiaryContentView({super.key, required this.diaryItem});

  @override
  State<DiaryContentView> createState() => _DiaryContentViewState();
}

class _DiaryContentViewState extends State<DiaryContentView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchContent();
    });
  }

  Future<void> _fetchContent() async {
    final code = widget.diaryItem['code']?.toString() ?? '';
    if (code.isNotEmpty) {
      context.read<DiaryProvider>().fetchDiaryContent(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subject = widget.diaryItem['subject']?.toString() ?? 'Diary Content';
    // Format Title: "Diary Content ( [Subject] )"
    final formattedTitle = 'Diary Content ( $subject )';

    return Scaffold(
      body: Column(
        children: [
            // CUSTOM COMPACT HEADER (Matches NewTicketPage)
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
                  Expanded(
                    child: Text(
                      formattedTitle,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // 3-Dot Menu with Feedback
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert,
                        color: Colors.white, size: 20),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(),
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
                  
                  // Close "X" Button
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            
            // BODY CONTENT
            Expanded(
              child: Consumer<DiaryProvider>(
                builder: (context, provider, child) {
                  if (provider.isContentLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (provider.diaryContentList.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                           Icon(Icons.description_outlined, size: 60, color: Colors.grey[400]),
                           const SizedBox(height: 16),
                           Text(
                            'No content found',
                            style: TextStyle(color: Colors.grey[600], fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: _fetchContent,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: provider.diaryContentList.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = provider.diaryContentList[index];
                        return _buildContentCard(item, index + 1, theme);
                      },
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DiaryEditView(diaryItem: widget.diaryItem),
            ),
          );

          if (result == true && mounted) {
            _fetchContent(); // Automatically refresh content
          }
        },
        backgroundColor: theme.primaryColor, // Dynamic Primary Color
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildContentCard(dynamic item, int index, ThemeData theme) {
    final content = item['name']?.toString() ?? '';
    final id = item['id']?.toString() ?? '';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      surfaceTintColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SlNo Badge
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$index',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
            ),
            const SizedBox(width: 12),
            
            // Content
            Expanded(
              child: SelectableText(
                content,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: Colors.black87,
                ),
              ),
            ),
            
            // Delete Action - NOW RED
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _showDeleteConfirmation(id),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(String id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Description'),
        content: const Text('Are you sure you want to delete this description?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final diaryProvider = context.read<DiaryProvider>();
              Navigator.pop(dialogContext); // Close dialog

              final result = await diaryProvider.deleteDescription(id);
              if (mounted) {
                if (result['success']) {
                  ToastHelper.showSuccess(context, result['message']);
                  _fetchContent(); // Refresh content
                } else {
                  ToastHelper.showError(context, result['message']);
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
