// // 🐦 Flutter imports:
// import 'package:flutter/material.dart';

// // 📦 Package imports:
// import 'package:feather_icons/feather_icons.dart';
// import 'package:iconly/iconly.dart';
// import 'package:responsive_grid/responsive_grid.dart';

// // 🌎 Project imports:
// import '../../../../generated/l10n.dart' as l;
// import '../../../widgets/widgets.dart';

// class EmailDetailsView extends StatelessWidget {
//   const EmailDetailsView({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final _appbarIconColor = _theme.colorScheme.onTertiary;
//     final lang = l.S.of(context);
//     final _padding = responsiveValue<double>(context, xs: 16, md: 24);

//     final _actionButtonStyle = OutlinedButton.styleFrom(
//       padding: responsiveValue<EdgeInsetsGeometry?>(
//         context,
//         xs: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//         md: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
//       ),
//       side: BorderSide(color: _theme.colorScheme.onTertiary),
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(24),
//       ),
//       foregroundColor: _theme.colorScheme.onTertiary,
//       textStyle: _theme.textTheme.bodyLarge?.copyWith(
//         fontSize: responsiveValue<double?>(
//           context,
//           xs: 14,
//           md: null,
//         ),
//       ),
//     );

//     return Scaffold(
//       backgroundColor: _theme.colorScheme.primaryContainer,
//       appBar: AppBar(
//         surfaceTintColor: Colors.transparent,
//         actions: [
//           IconButton(
//             onPressed: () {},
//             icon: const Icon(IconlyLight.star),
//             color: _appbarIconColor,
//           ),
//           IconButton(
//             onPressed: () {},
//             icon: const Icon(FeatherIcons.trash2),
//             color: _appbarIconColor,
//           ),
//           IconButton(
//             onPressed: () {},
//             icon: const Icon(FeatherIcons.printer),
//             color: _appbarIconColor,
//           ),
//         ],
//         flexibleSpace: Container(
//           alignment: Alignment.bottomCenter,
//           margin: const EdgeInsets.only(top: kToolbarHeight),
//           child: Divider(color: _theme.colorScheme.outline),
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: EdgeInsets.all(_padding),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Subject
//             Text(
//               lang.whimsicalWeddingGraphicsToDesignYour,
//               // 'Whimsical Wedding Graphics to Design Your',
//               style: _theme.textTheme.titleMedium?.copyWith(
//                 fontWeight: FontWeight.w600,
//               ),
//             ),

//             // Sender Info
//             Row(
//               children: [
//                 Expanded(
//                   child: ListTile(
//                     contentPadding: const EdgeInsets.symmetric(horizontal: 0),
//                     leading: const AvatarWidget(
//                       imagePath:
//                           'assets/images/static_images/avatars/person_images/person_image_06.jpeg',
//                     ),
//                     // title: const Text('Devon Lane'),
//                     title: Text(lang.devonLane),
//                     titleTextStyle: _theme.textTheme.bodyLarge?.copyWith(
//                       fontWeight: FontWeight.w600,
//                     ),
//                     subtitle: const Text('random@gmail.com'),
//                     subtitleTextStyle: _theme.textTheme.bodyMedium?.copyWith(
//                       fontWeight: FontWeight.normal,
//                       color: _theme.colorScheme.onTertiary,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             SizedBox(height: _padding),
//             Text(
//               _emailBody,
//               style: _theme.textTheme.bodyLarge?.copyWith(
//                 color: _theme.colorScheme.onTertiary,
//               ),
//             ),
//             SizedBox(height: (_padding * 2) * 0.75),

//             // Images
//             Wrap(
//               children: List.generate(
//                 _images.length,
//                 (index) {
//                   final _image = _images[index];
//                   return Container(
//                     constraints: const BoxConstraints.tightFor(
//                       height: 150,
//                       width: 200,
//                     ),
//                     margin: EdgeInsets.only(
//                       right: index + 1 == _image.length ? 0 : 20,
//                       bottom: index + 1 == _image.length ? 0 : 16,
//                     ),
//                     clipBehavior: Clip.antiAlias,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: DownloadableImageCard(
//                       imagePath: _image,
//                       action: const [DownloadableImageCardAction.download],
//                     ),
//                   );
//                 },
//               ),
//             ),
//             SizedBox(height: (_padding * 3)),

//             // Action Buttons
//             Align(
//               alignment: Alignment.bottomLeft,
//               child: Row(
//                 children: [
//                   Flexible(
//                     child: OutlinedButton.icon(
//                       onPressed: () {},
//                       //label: const Text('Reply'),
//                       label: Text(lang.reply),
//                       icon: Icon(
//                         FeatherIcons.cornerUpLeft,
//                         size: responsiveValue<double?>(
//                           context,
//                           xs: 18,
//                           md: null,
//                         ),
//                       ),
//                       style: _actionButtonStyle,
//                     ),
//                   ),
//                   const SizedBox(width: 16),
//                   Flexible(
//                     child: OutlinedButton.icon(
//                       onPressed: () {},
//                       // label: const Text('Forward'),
//                       label: Text(lang.forward),
//                       icon: Icon(
//                         FeatherIcons.cornerUpRight,
//                         size: responsiveValue<double?>(
//                           context,
//                           xs: 18,
//                           md: null,
//                         ),
//                       ),
//                       style: _actionButtonStyle,
//                     ),
//                   ),
//                 ],
//               ),
//             )
//           ],
//         ),
//       ),
//     );
//   }
// }

// // const _emailBody = '''
// // Hello Acnoo,\n
// // Lorem Ipsum is simply dummy text of the printing and typesetting industry. Lorem Ipsum has been the industry's standard dummy text ever since the 1500s, when an unknown printer took a galley of type and scrambled it to make a type specimen book. It has survived not only five centuries, but also the leap into electronic typesetting, remaining essentially unchanged. It was popularised in the 1960s with the release of Letraset sheets containing Lorem Ipsum passages, and more recently with desktop publishing software like Aldus PageMaker including versions of Lorem Ipsum.
// // \nBest Regards\nAcnoo
// // ''';
// String get _emailBody => '''
// ${l.S.current.helloAcnoo},\n

// ${l.S.current.loremIpsumIsSimplyDummyTextOfThePrintingAndTypesettingIndustry}
// \n${l.S.current.bestRegards}\n${l.S.current.acnoo}
// ''';
// const _images = [
//   'assets/images/static_images/background_images/background_image_09.png',
//   'assets/images/static_images/background_images/background_image_10.png',
//   'assets/images/static_images/background_images/background_image_11.png',
// ];
// ========== COPY FROM HERE ==========

import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';
import 'dart:math' as math;

// --- ADDED: Imports for mobile-safe functionality ---
import 'dart:io';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
// --- END ADDED ---

import 'package:purta_i_net/app/models/_attachment_model.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:iconly/iconly.dart';
import 'package:purta_i_net/allemailsfunctions.dart';
import '../../../../generated/l10n.dart' as l;
import '../../../widgets/widgets.dart';

// --- REMOVED: The 'dart:html' import that caused the error ---

class EmailDetailsView extends StatefulWidget {
  final String folderName;
  final String emailId;

  const EmailDetailsView({
    super.key,
    required this.folderName,
    required this.emailId,
  });

  @override
  State<EmailDetailsView> createState() => _EmailDetailsViewState();
}

class _EmailDetailsViewState extends State<EmailDetailsView> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _emailData;
  List<Attachment> _attachments = [];
  bool _contextSet = false;

  @override
  void initState() {
    super.initState();
    _fetchEmailDetails();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set context for AuthService to enable 401 error handling (only once)
    if (!_contextSet) {
      _authService.setContext(context);
      _contextSet = true;
    }
  }

  Future<void> _fetchEmailDetails() async {
    final String apiFolderName = _getApiFolderName(widget.folderName);
    final response =
        await _authService.getEmailContent(widget.emailId, apiFolderName);

    if (!mounted) return;

    if (response['success'] == true) {
      final data = response['data'];
      final rawAttachments = data['attachments'] as List<dynamic>? ?? [];

      setState(() {
        _emailData = data;
        _attachments =
            rawAttachments.map((e) => Attachment.fromJson(e)).toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = response['message'];
        _isLoading = false;
      });
    }
  }

  String _getApiFolderName(String cleanFolderName) {
    switch (cleanFolderName.toLowerCase()) {
      case 'inbox':
        return 'INBOX';
      case 'sent':
        return '[Gmail]/Sent Mail';
      case 'starred':
        return '[Gmail]/Starred';
      case 'drafts':
        return '[Gmail]/Drafts';
      case 'spam':
        return '[Gmail]/Spam';
      case 'trash':
        return '[Gmail]/Bin';
      case 'all':
        return '[Gmail]/All Mail';
      case 'important':
        return '[Gmail]/Important';
      default:
        return 'INBOX';
    }
  }

  T responsiveValue<T>(BuildContext context, {required T xs, T? md}) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 600) {
      return xs;
    } else {
      return md ?? xs;
    }
  }

  // --- REPLACED: This function now uses 'url_launcher' to work on all platforms ---
  Future<void> _openLink(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      log('Could not launch $urlString');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open link: $urlString')),
        );
      }
    }
  }

  Widget _buildTextWithLinks(String text, TextStyle? style) {
    final List<TextSpan> children = [];
    final RegExp urlRegex = RegExp(
      r'(https?://[^\s/$.?#].[^\s]*)',
      caseSensitive: false,
    );

    text.splitMapJoin(
      urlRegex,
      onMatch: (Match match) {
        final String url = match.group(0)!;
        children.add(
          TextSpan(
            text: url,
            style: style?.copyWith(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            ),
            // Updated to call the new _openLink function
            recognizer: TapGestureRecognizer()..onTap = () => _openLink(url),
          ),
        );
        return '';
      },
      onNonMatch: (String nonMatch) {
        children.add(TextSpan(text: nonMatch, style: style));
        return '';
      },
    );

    return RichText(text: TextSpan(children: children));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appbarIconColor = theme.colorScheme.onTertiary;
    final lang = l.S.of(context);
    final padding = responsiveValue<double>(context, xs: 16, md: 24);

    return Scaffold(
      backgroundColor: theme.colorScheme.primaryContainer,
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
              onPressed: () {},
              icon: const Icon(IconlyLight.star),
              color: appbarIconColor),
          IconButton(
              onPressed: () {},
              icon: const Icon(FeatherIcons.trash2),
              color: appbarIconColor),
          IconButton(
              onPressed: () {},
              icon: const Icon(FeatherIcons.printer),
              color: appbarIconColor),
        ],
        flexibleSpace: Container(
          alignment: Alignment.bottomCenter,
          margin: const EdgeInsets.only(top: kToolbarHeight),
          child: Divider(color: theme.colorScheme.outline),
        ),
      ),
      body: _buildBody(padding, theme, lang),
    );
  }

  Widget _buildAttachments(ThemeData theme, double padding) {
    if (_attachments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: padding),
        const Divider(),
        SizedBox(height: padding),
        Text(
          'Attachments (${_attachments.length})',
          style:
              theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16.0,
          runSpacing: 16.0,
          children: _attachments.map((attachment) {
            return AttachmentCard(attachment: attachment);
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBody(double padding, ThemeData theme, l.S lang) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) return Center(child: Text(_errorMessage!));
    if (_emailData == null) {
      return const Center(child: Text("No email content available."));
    }

    final actionButtonStyle = OutlinedButton.styleFrom(
      padding: responsiveValue<EdgeInsetsGeometry>(context,
          xs: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          md: const EdgeInsets.symmetric(horizontal: 20, vertical: 8)),
      side: BorderSide(color: theme.colorScheme.onTertiary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      foregroundColor: theme.colorScheme.onTertiary,
      textStyle: theme.textTheme.bodyLarge?.copyWith(
          fontSize: responsiveValue<double>(context, xs: 14, md: 16)),
    );

    final String plainBody =
        (_emailData!['plain_body'] as String? ?? '').replaceAll(r'\r\n', '\n');

    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_emailData!['subject'] ?? 'No Subject',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const AvatarWidget(),
            title: Text(_emailData!['from'] ?? 'Unknown Sender'),
            titleTextStyle: theme.textTheme.bodyLarge
                ?.copyWith(fontWeight: FontWeight.w600),
            subtitle: Text(_emailData!['date'] ?? ''),
            subtitleTextStyle: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.normal,
                color: theme.colorScheme.onTertiary),
          ),
          SizedBox(height: padding),
          _buildTextWithLinks(
              plainBody,
              theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onTertiary)),
          _buildAttachments(theme, padding),
          SizedBox(height: (padding * 2)),
          Align(
            alignment: Alignment.bottomLeft,
            child: Wrap(
              spacing: 16.0,
              runSpacing: 12.0,
              children: [
                OutlinedButton.icon(
                    onPressed: () {},
                    label: Text(lang.reply),
                    icon: Icon(FeatherIcons.cornerUpLeft,
                        size: responsiveValue<double>(context, xs: 18, md: 20)),
                    style: actionButtonStyle),
                OutlinedButton.icon(
                    onPressed: () {},
                    label: Text(lang.forward),
                    icon: Icon(FeatherIcons.cornerUpRight,
                        size: responsiveValue<double>(context, xs: 18, md: 20)),
                    style: actionButtonStyle),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class AttachmentCard extends StatelessWidget {
  final Attachment attachment;

  const AttachmentCard({
    super.key,
    required this.attachment,
  });

  String _formatBytes(int bytes, {int decimals = 1}) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    var i = (math.log(bytes) / math.log(1024)).floor();
    return '${(bytes / math.pow(1024, i)).toStringAsFixed(decimals)} ${suffixes[i]}';
  }

  IconData _getFileIcon(String filename) {
    final lowerCaseFilename = filename.toLowerCase();
    if (lowerCaseFilename.endsWith('.pdf')) return FeatherIcons.fileText;
    if (lowerCaseFilename.endsWith('.jpg') ||
        lowerCaseFilename.endsWith('.png')) return FeatherIcons.image;
    if (lowerCaseFilename.endsWith('.zip') ||
        lowerCaseFilename.endsWith('.rar')) return FeatherIcons.archive;
    if (lowerCaseFilename.endsWith('.pptx') ||
        lowerCaseFilename.endsWith('.ppsx')) return FeatherIcons.airplay;
    return FeatherIcons.file;
  }

  // --- REPLACED: This function now uses mobile-safe packages to save and open files ---
  Future<void> _handleAttachmentTap(BuildContext context) async {
    if (attachment.content.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Attachment has no content.')),
        );
      }
      return;
    }

    try {
      final String base64String = attachment.content;
      final String normalizedBase64String = base64.normalize(base64String);
      final Uint8List fileBytes = base64Decode(normalizedBase64String);

      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/${attachment.filename}';

      final file = File(filePath);
      await file.writeAsBytes(fileBytes);

      final result = await OpenFilex.open(filePath);

      if (result.type != ResultType.done) {
        log('Could not open file: ${result.message}');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open file: ${result.message}')),
          );
        }
      }
    } catch (e) {
      log('DECODING FAILED or File Error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not process attachment. Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String fileSize = '...';
    try {
      final normalizedContent = base64.normalize(attachment.content);
      fileSize = _formatBytes(base64Decode(normalizedContent).length);
    } catch (_) {
      fileSize = 'Invalid Data';
    }

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () => _handleAttachmentTap(context),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 240,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(_getFileIcon(attachment.filename),
                  color: theme.colorScheme.primary, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      attachment.filename,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fileSize,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ========== STOP COPYING HERE ==========