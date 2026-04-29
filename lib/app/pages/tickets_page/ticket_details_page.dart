import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:purta_i_net/app/models/ticket_model.dart';
import 'package:purta_i_net/services/ticket_details_service.dart';
import 'package:purta_i_net/utils/native_launcher.dart';
import 'package:purta_i_net/utils/native_webview.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/api_client.dart';
import 'package:purta_i_net/app/pages/tickets_page/update_wip_dialog.dart';

class TicketDetailsPage extends StatefulWidget {
  final TicketModel ticket;

  const TicketDetailsPage({
    super.key,
    required this.ticket,
  });

  @override
  State<TicketDetailsPage> createState() => _TicketDetailsPageState();
}

class _TicketDetailsPageState extends State<TicketDetailsPage> {
  final TicketDetailsService _detailsService = TicketDetailsService();
  Map<String, dynamic>? _ticketDetails;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTicketDetails();
  }

  Future<void> _loadTicketDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result =
        await _detailsService.getTicketDetails(widget.ticket.code ?? '');

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success'] == true) {
          _ticketDetails = result['data'];
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  Future<void> _openUpdateWipDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => UpdateWipDialog(
        ticketCode: widget.ticket.code ?? '',
        onWipSaved: () {
          // Refresh ticket details after WIP is saved
          _loadTicketDetails();
        },
      ),
    );

    // If WIP was saved successfully, you might want to pop back to tickets list
    // and refresh the list there as well
    if (result == true && mounted) {
      // Optionally pop back with a result to refresh the tickets list
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                    'Ticket View',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Actions
                TextButton(
                  onPressed: _openUpdateWipDialog,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 0),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('WIP',
                      style: TextStyle(
                          fontWeight: FontWeight.w500, fontSize: 13)),
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert,
                      color: Colors.white, size: 20),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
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
                  onSelected: (value) {
                    if (value == 'feedback') {
                      Navigator.pushNamed(context, '/feedback');
                    }
                  },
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
              onRefresh: _loadTicketDetails,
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
                                onPressed: _loadTicketDetails,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildInfoCard(),
                              const SizedBox(height: 24),
                              _buildTimelineList(),
                            ],
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    final theme = Theme.of(context);
    final details = _ticketDetails;
    if (details == null) return const SizedBox();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Task Name', details['task_name'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Estimated\nTime', details['estimated_time'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Start Date', details['duration_start'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('End Date', details['duration_end'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Created By', details['task_created_name'] ?? 'N/A'),
          const Divider(height: 32, thickness: 1),
          _buildInfoRow('Company\nName', details['address_name'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Contact\nName', details['contact_name'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Contact No', details['contact_no'] ?? 'N/A'),
          const SizedBox(height: 12),
          _buildInfoRow('Contact Mail', details['contact_mail'] ?? 'N/A'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyMedium?.color,
              height: 1.3,
            ),
          ),
        ),
        const Text(' : ',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color, height: 1.3),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineList() {
    final theme = Theme.of(context);
    final details = _ticketDetails;
    if (details == null) return const SizedBox();

    final taskList = details['task_list'] as List?;
    if (taskList == null || taskList.isEmpty) {
      return const Center(child: Text('No timeline data available'));
    }

    return Column(
      children: taskList.map((task) {
        final statusColor = _getStatusColorFromName(task['status_name'] ?? '');
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildTimelineItem(
            duration: task['time_taken'] ?? '0 mins',
            fromDate: task['start_time'],
            toDate: task['end_time'],
            remarks: task['name'] ?? 'No remarks',
            userName: task['updated_name'] ?? 'Unknown',
            statusColor: statusColor,
            attachments: task['attach'],
          ),
        );
      }).toList(),
    );
  }

  Color _getStatusColorFromName(String statusName) {
    switch (statusName.toLowerCase()) {
      case 'not started':
        return Colors.red;
      case 'on going':
      case 'ongoing':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'rework':
        return Colors.grey;
      case 'on hold':
        return Colors.black;
      default:
        return Colors.orange;
    }
  }

  Widget _buildTimelineItem({
    required String duration,
    required String? fromDate,
    required String? toDate,
    required String remarks,
    required String userName,
    required Color statusColor,
    dynamic attachments,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
            Container(width: 3, height: 120, color: statusColor),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: statusColor, width: 3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(duration,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
                Text('From : ${fromDate ?? 'N/A'} -',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyMedium?.color)),
                Text('To : ${toDate ?? 'N/A'}',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: theme.textTheme.bodyMedium?.color)),
                const SizedBox(height: 10),
                Text('Remarks : $remarks',
                    style: TextStyle(fontSize: 13, color: theme.textTheme.bodyMedium?.color)),
                const SizedBox(height: 10),
                if (attachments != null) _buildImageGallery(attachments),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(userName,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: theme.textTheme.bodyMedium?.color)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Cache for file sizes to avoid repeated requests
  final Map<String, String> _fileSizeCache = {};

  Future<String> _getFileSize(String url) async {
    // Check cache first
    if (_fileSizeCache.containsKey(url)) {
      return _fileSizeCache[url]!;
    }

    try {
      final apiClient = ApiClient();
      final response = await apiClient.dio.head(url);

      final contentLength = response.headers.value('content-length');
      if (contentLength != null) {
        final bytes = int.parse(contentLength);
        final sizeStr = _formatFileSize(bytes);
        _fileSizeCache[url] = sizeStr;
        return sizeStr;
      }
    } catch (e) {
      debugPrint('Error fetching file size: $e');
    }

    return '~400 KB'; // Fallback
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  Widget _buildImageGallery(dynamic attachments) {
    final theme = Theme.of(context);
    if (attachments == null) return const SizedBox();

    List<dynamic> attachmentList = [];
    if (attachments is List) {
      attachmentList = attachments;
    } else if (attachments is Map) {
      attachmentList = attachments.values.toList();
    }

    if (attachmentList.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: attachmentList.map((attachment) {
            String? imagePath;
            if (attachment is Map) {
              imagePath = attachment['image_path'];
            } else if (attachment is String) {
              imagePath = attachment;
            }

            if (imagePath == null || imagePath.isEmpty) {
              return const SizedBox();
            }

            // Clean up path: remove escaped slashes and normalize consecutive slashes
            String cleanPath = imagePath
                .replaceAll('\\/', '/') // Remove escaped slashes
                .replaceAllMapped(
                    RegExp(r'/+'),
                    (match) =>
                        '/'); // Replace multiple slashes with single slash
            final imageUrl = 'https://purtainet.com/$cleanPath';

            // Extract file info
            final fileName = cleanPath.split('/').last;
            final fileExtension = fileName.split('.').last.toLowerCase();

            return Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(right: 8, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!, width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image thumbnail - clickable to view
                  GestureDetector(
                    onTap: () => _viewImageFullScreen(imageUrl),
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.image,
                                color: Colors.grey[400], size: 40);
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  value: loadingProgress.expectedTotalBytes !=
                                          null
                                      ? loadingProgress.cumulativeBytesLoaded /
                                          loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Size - fetch actual file size
                  FutureBuilder<String>(
                    future: _getFileSize(imageUrl),
                    builder: (context, snapshot) {
                      return Text(
                        'Size : ${snapshot.data ?? 'Loading...'}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  // File type
                  Text(
                    'Type : $fileExtension',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Download button - separate action
                  GestureDetector(
                    onTap: () => _downloadImage(imageUrl, fileName),
                    child: Icon(
                      Icons.download,
                      color: Colors.blue[600],
                      size: 28,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _viewImageFullScreen(String imageUrl) async {
    try {
      debugPrint('🖼️ Opening image in native WebView: $imageUrl');

      // Get authentication cookies for the WebView
      final tokenStorage = TokenStorage();
      final apiClient = ApiClient();
      final jwtToken = await tokenStorage.getJwtToken();

      // Build cookie string
      String cookieString = '';
      dynamic cookiesRaw = apiClient.dio.options.headers['cookie'];

      if (cookiesRaw is List) {
        cookieString = cookiesRaw.join('; ');
      } else if (cookiesRaw != null) {
        cookieString = cookiesRaw.toString();
      }

      // Fallback to JWT if no cookies
      if (cookieString.isEmpty && jwtToken != null) {
        cookieString = 'ci_session=$jwtToken';
      }

      debugPrint('🍪 Using cookies for WebView authentication');

      // Try native WebView first (in-app viewing)
      final webViewSuccess = await NativeWebView.openUrl(
        url: imageUrl,
        cookies: cookieString,
        title: 'Image Viewer',
      );

      if (webViewSuccess) {
        debugPrint('✅ Opened in native WebView');
        return;
      }

      // Fallback to external browser if WebView fails
      debugPrint('⚠️ Native WebView failed, falling back to browser');
      final browserSuccess = await NativeLauncher.openUrl(imageUrl);

      if (!browserSuccess) {
        throw 'Failed to open URL';
      }
    } catch (e) {
      debugPrint('❌ Error opening image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text('Failed to open image. Link copied to clipboard.'),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
        // Copy URL to clipboard as fallback
        Clipboard.setData(ClipboardData(text: imageUrl));
      }
    }
  }

  Widget _buildInstructionStep(String number, String text) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: theme.colorScheme.surface,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text),
        ),
      ],
    );
  }

  Future<void> _downloadImage(String imageUrl, String fileName) async {
    try {
      debugPrint('📥 Opening image in browser for download: $imageUrl');

      // Show instructions dialog before opening browser
      if (mounted) {
        final shouldContinue = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue),
                SizedBox(width: 8),
                Text('Download Instructions'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'The image will open in your browser.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text('To download:'),
                const SizedBox(height: 8),
                _buildInstructionStep('1', 'Long-press on the image'),
                const SizedBox(height: 6),
                _buildInstructionStep('2', 'Select "Download image"'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_outline,
                          size: 16, color: Colors.blue[700]),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Image will be saved to Downloads folder',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.open_in_browser, size: 18),
                label: const Text('Open Browser'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );

        if (shouldContinue != true) {
          debugPrint('❌ User cancelled download');
          return;
        }
      }

      // Use browser to download (server allows full download in browser)
      // Direct download via Dio fails due to server anti-bot protection
      final result = await NativeLauncher.openUrl(imageUrl);

      if (!result) {
        throw Exception('Failed to open browser');
      }

      debugPrint('✅ Opened in browser for download');

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text('Opened in browser. Long-press to download!'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open browser: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
