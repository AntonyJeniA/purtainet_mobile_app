// lib/app/pages/email_page/pages/email_compose_window.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart'; // Removed - not needed for reminder app
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// import 'package:image_picker/image_picker.dart'; // Removed - not needed for reminder app
import 'package:flutter_dropzone/flutter_dropzone.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:native_context_menu/native_context_menu.dart';
import 'package:open_app_file/open_app_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:purta_i_net/allemailsfunctions.dart';

// Stub classes for removed packages (email feature not used in reminder app)
class FilePickerResult {
  List<PlatformFile> files = [];
}

class PlatformFile {
  String name = '';
  Uint8List? bytes;
}

class FilePicker {
  static FilePicker platform = FilePicker();
  Future<FilePickerResult?> pickFiles(
          {bool? allowMultiple, bool? withData}) async =>
      null;
}

class ImageSource {
  static const gallery = ImageSource();
  const ImageSource();
}

class XFile {
  Future<Uint8List> readAsBytes() async => Uint8List(0);
}

class ImagePicker {
  Future<XFile?> pickImage({ImageSource? source}) async => null;
}

class Attachment {
  final String name;
  final int sizeInKB;
  bool isUploading;
  Uint8List? bytes;
  String? serverPath;
  Attachment(
      {required this.name,
      required this.sizeInKB,
      this.isUploading = true,
      this.bytes,
      this.serverPath});
  Attachment copy() {
    return Attachment(
        name: name,
        sizeInKB: sizeInKB,
        isUploading: isUploading,
        bytes: bytes,
        serverPath: serverPath);
  }
}

class StyleRange {
  final int start;
  final int end;
  final String styleKey;
  StyleRange({required this.start, required this.end, required this.styleKey});
  StyleRange copyWith({int? start, int? end, String? styleKey}) {
    return StyleRange(
        start: start ?? this.start,
        end: end ?? this.end,
        styleKey: styleKey ?? this.styleKey);
  }
}

class StyledTextEditingController extends TextEditingController {
  final List<StyleRange> styles;
  final TextStyle baseTextStyle;
  final Map<String, TextStyle> styleMap;
  StyledTextEditingController({
    required this.styles,
    required this.baseTextStyle,
    required this.styleMap,
    super.text,
  });

  @override
  TextSpan buildTextSpan(
      {required BuildContext context,
      TextStyle? style,
      required bool withComposing}) {
    final List<TextSpan> children = [];
    if (text.isEmpty) {
      return TextSpan(text: "", style: style);
    }
    final Set<int> points = {0, text.length};
    for (final s in styles) {
      points.add(s.start);
      points.add(s.end);
    }
    final sortedPoints = points.toList()
      ..sort()
      ..removeWhere((p) => p > text.length);
    for (var i = 0; i < sortedPoints.length - 1; i++) {
      final start = sortedPoints[i];
      final end = sortedPoints[i + 1];
      if (start >= end) {
        continue;
      }
      TextStyle combinedStyle = baseTextStyle;
      for (final s in styles) {
        if (s.start <= start && s.end >= end) {
          if (s.styleKey.startsWith('size-')) {
            final size = double.tryParse(s.styleKey.split('-').last);
            if (size != null) {
              combinedStyle = combinedStyle.merge(TextStyle(fontSize: size));
            }
          } else if (styleMap.containsKey(s.styleKey)) {
            combinedStyle = combinedStyle.merge(styleMap[s.styleKey]);
          }
        }
      }
      if (combinedStyle.decoration != null &&
          combinedStyle.color != baseTextStyle.color) {
        combinedStyle = combinedStyle.copyWith(
          decorationColor: combinedStyle.color,
        );
      }
      children.add(
        TextSpan(text: text.substring(start, end), style: combinedStyle),
      );
    }
    return TextSpan(children: children, style: style);
  }
}

class QuotePainter extends CustomPainter {
  final TextPainter textPainter;
  final Set<int> quoteLines;
  final Paint quoteBackgroundPaint;
  final Paint quoteBarPaint;
  QuotePainter({required this.textPainter, required this.quoteLines})
      : quoteBackgroundPaint = Paint()..color = Colors.grey.shade100,
        quoteBarPaint = Paint()..color = Colors.grey.shade400;
  @override
  void paint(Canvas canvas, Size size) {
    textPainter.layout(minWidth: size.width, maxWidth: size.width);
    for (final lineStart in quoteLines) {
      final boxes = textPainter.getBoxesForSelection(
        TextSelection(baseOffset: lineStart, extentOffset: lineStart + 1),
      );
      if (boxes.isNotEmpty) {
        final rect = boxes.first.toRect();
        final fullWidthRect =
            Rect.fromLTRB(0, rect.top, size.width, rect.bottom);
        canvas.drawRect(fullWidthRect, quoteBackgroundPaint);
        canvas.drawRect(
            Rect.fromLTWH(0, rect.top, 3, rect.height), quoteBarPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant QuotePainter oldDelegate) {
    return oldDelegate.textPainter.text?.toPlainText() !=
            textPainter.text?.toPlainText() ||
        !setEquals(oldDelegate.quoteLines, quoteLines);
  }
}

enum ContentBlockType { text, image }

class ContentBlock {
  final ContentBlockType type;
  dynamic content;
  final StyledTextEditingController? controller;
  final FocusNode? focusNode;
  final List<StyleRange> styles;
  TextAlign alignment;
  final Set<int> quoteLines;
  bool isQuoted;
  double? width;
  double? height;
  double? aspectRatio;

  ContentBlock({
    required this.type,
    required this.content,
    this.controller,
    this.focusNode,
    this.width,
    this.height,
    this.aspectRatio,
    this.alignment = TextAlign.left,
    this.isQuoted = false,
    List<StyleRange>? styles,
    Set<int>? quoteLines,
  })  : styles = styles ?? [],
        quoteLines = quoteLines ?? {};
}

class _EmailState {
  final String to;
  final String cc;
  final String bcc;
  final String subject;
  final List<ContentBlock> bodyContent;
  final List<Attachment> attachments;
  final int focusedBlockIndex;
  final TextSelection? selection;
  _EmailState(
      {required this.to,
      required this.cc,
      required this.bcc,
      required this.subject,
      required this.bodyContent,
      required this.attachments,
      required this.focusedBlockIndex,
      this.selection});
}

class _UndoRedoManager {
  final List<_EmailState> _undoStack = [];
  final List<_EmailState> _redoStack = [];
  static const int _maxHistory = 100;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  void saveState(_EmailState state) {
    if (_undoStack.length >= _maxHistory) {
      _undoStack.removeAt(0);
    }
    _undoStack.add(state);
    _redoStack.clear();
  }

  _EmailState? undo(_EmailState currentState) {
    if (!canUndo) return null;
    _redoStack.add(currentState);
    return _undoStack.removeLast();
  }

  _EmailState? redo(_EmailState currentState) {
    if (!canRedo) return null;
    _undoStack.add(currentState);
    return _redoStack.removeLast();
  }
}

enum HandlePosition {
  topLeft,
  topCenter,
  topRight,
  centerLeft,
  centerRight,
  bottomLeft,
  bottomCenter,
  bottomRight,
}

class EmailComposeWindow extends StatefulWidget {
  final VoidCallback onClose;
  final BoxConstraints? parentConstraints;
  final bool isMobileLayout;
  const EmailComposeWindow(
      {super.key,
      required this.onClose,
      this.parentConstraints,
      this.isMobileLayout = false});
  @override
  State<EmailComposeWindow> createState() => _EmailComposeWindowState();
}

class _EmailComposeWindowState extends State<EmailComposeWindow>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();

  bool _isSending = false;
  bool _isSentSuccessfully = false;

  late Offset _position;
  late Size _size;
  bool _isMaximized = false;
  final Size _minSize = const Size(830, 650);
  final _toController = TextEditingController();
  final _ccController = TextEditingController();
  final _bccController = TextEditingController();
  final _subjectController = TextEditingController();
  final FocusNode _subjectFocusNode = FocusNode();
  final FocusNode _editorAreaFocusNode = FocusNode();
  final List<ContentBlock> _bodyContent = [];
  final List<Attachment> _attachments = [];
  final Map<Attachment, AnimationController> _uploadControllers = {};
  final Map<String, bool> _activeStyles = {
    'bold': false,
    'italic': false,
    'underline': false,
    'strikethrough': false,
  };
  String _currentFontFamily = 'Roboto';
  double _currentFontSize = 16.0;
  TextAlign _alignment = TextAlign.left;
  bool _isNumberedListActive = false;
  bool _isBulletedListActive = false;
  bool _isQuoteActive = false;
  bool _showFormatToolbar = false;
  final List<String> _fontFamilies = [
    'Roboto',
    'Lora',
    'Pacifico',
    'Space_Grotesk'
  ];
  final List<double> _fontSizes = [12.0, 16.0, 18.0, 24.0, 32.0, 48.0];
  int _currentFocusedBlockIndex = -1;
  int _selectedBlockIndex = -1;
  int _hoveredImageIndex = -1;
  int? _hoveredAttachmentIndex;
  bool _showCcField = false;
  bool _showBccField = false;
  bool _isDragging = false;
  bool _isAllSelected = false;
  bool _contextSet = false;
  final TextStyle _baseTextStyle = const TextStyle(
      fontSize: 16, height: 1.5, color: Colors.black, fontFamily: 'Roboto');
  final Map<String, TextStyle> _styleMap = {
    'bold': const TextStyle(fontWeight: FontWeight.bold),
    'italic': const TextStyle(fontStyle: FontStyle.italic),
    'underline': const TextStyle(decoration: TextDecoration.underline),
    'strikethrough': const TextStyle(decoration: TextDecoration.lineThrough),
    'font-Roboto': const TextStyle(fontFamily: 'Roboto'),
    'font-Lora': const TextStyle(fontFamily: 'Lora'),
    'font-Pacifico': const TextStyle(fontFamily: 'Pacifico'),
    'font-Space_Grotesk': const TextStyle(fontFamily: 'Space_Grotesk'),
  };
  final _undoRedoManager = _UndoRedoManager();
  Timer? _debounce;
  bool _isRestoringState = false;
  TextEditingValue? _lastKnownTextEditingValue;

  DropzoneViewController? _dropzoneController;

  @override
  void initState() {
    super.initState();
    if (widget.isMobileLayout) {
      _size = Size.zero;
    } else if (widget.parentConstraints != null) {
      _size = _minSize;
      _position = Offset(
        widget.parentConstraints!.maxWidth - _size.width - 60,
        widget.parentConstraints!.maxHeight - _size.height,
      );
    }
    if (_bodyContent.isEmpty) {
      _addTextBlock(atIndex: 0, saveState: false);
    }
    _subjectFocusNode.addListener(_handleOutOfRecipientFocus);
    _toController.addListener(_debouncedSaveState);
    _ccController.addListener(_debouncedSaveState);
    _bccController.addListener(_debouncedSaveState);
    _subjectController.addListener(_debouncedSaveState);
    WidgetsBinding.instance.addPostFrameCallback((_) => _saveState());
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

  @override
  void dispose() {
    _debounce?.cancel();
    _subjectFocusNode.removeListener(_handleOutOfRecipientFocus);
    _toController.dispose();
    _ccController.dispose();
    _bccController.dispose();
    _subjectController.dispose();
    _subjectFocusNode.dispose();
    for (var block in _bodyContent) {
      block.controller?.removeListener(_debouncedSaveState);
      block.controller?.dispose();
      block.focusNode?.dispose();
    }
    for (final controller in _uploadControllers.values) {
      controller.dispose();
    }
    _editorAreaFocusNode.dispose();
    super.dispose();
  }

  void _showErrorToast(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.0)),
        margin: const EdgeInsets.all(16.0),
      ),
    );
  }

  Future<String?> _buildHtmlBody({bool isPreview = false}) async {
    if (!mounted) return null;
    final List<String> htmlParts = [];
    for (final block in _bodyContent) {
      if (block.type == ContentBlockType.text) {
        String textContent = block.controller?.text ?? '';
        textContent = textContent
            .replaceAll('&', '&')
            .replaceAll('<', '<')
            .replaceAll('>', '>');
        htmlParts.add(
            '<div style="text-align: ${block.alignment.toString().split('.').last};">${textContent.replaceAll('\n', '<br>')}</div>');
      } else if (block.type == ContentBlockType.image) {
        if (isPreview) {
          htmlParts.add(
              '<p><b>[PREVIEW ONLY: An embedded image would be here]</b></p>');
        } else {
          final imageBytes = block.content as Uint8List;
          final String base64String = base64Encode(imageBytes);
          final String dataUrl = "data:image/png;base64,$base64String";

          final imageTag =
              "<img src='$dataUrl' width='${block.width}' style='max-width: 100%; height: auto; display: block;'>";
          htmlParts.add(imageTag);
        }
      }
    }
    return htmlParts.join('');
  }

  Future<void> _showRawBodyPreview() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    final String? htmlBody = await _buildHtmlBody(isPreview: false);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (htmlBody == null) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generated HTML Body (For Debugging)'),
        content: SingleChildScrollView(
          child: SelectableText(htmlBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSendEmail() async {
    final List<String> recipientList = _toController.text
        .split(',')
        .map((email) => email.trim())
        .where((email) => email.isNotEmpty)
        .toList();

    final List<String> ccList = _ccController.text
        .split(',')
        .map((email) => email.trim())
        .where((email) => email.isNotEmpty)
        .toList();

    final List<String> bccList = _bccController.text
        .split(',')
        .map((email) => email.trim())
        .where((email) => email.isNotEmpty)
        .toList();

    if (recipientList.isEmpty) {
      _showErrorToast('Please enter at least one recipient.');
      return;
    }

    setState(() {
      _isSending = true;
    });

    final String? htmlBody = await _buildHtmlBody(isPreview: false);
    if (htmlBody == null) {
      if (mounted) setState(() => _isSending = false);
      return;
    }

    List<String> attachmentPaths = _attachments
        .where((att) => att.serverPath != null && !att.isUploading)
        .map((att) => att.serverPath!)
        .toList();

    final response = await _authService.sendEmail(
      toEmails: recipientList,
      ccEmails: ccList,
      bccEmails: bccList,
      subject: _subjectController.text.trim(),
      message: htmlBody,
      filePaths: attachmentPaths,
    );

    if (!mounted) return;

    if (response['success'] == true) {
      setState(() {
        _isSending = false;
        _isSentSuccessfully = true;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          widget.onClose();
        }
      });
    } else {
      setState(() {
        _isSending = false;
      });
      _showErrorToast(response['message'] ?? 'An unknown error occurred.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isMobileLayout) {
      _size = MediaQuery.of(context).size;
    }
    if (widget.isMobileLayout) {
      return _buildMobileLayout();
    } else {
      return _buildDesktopLayout();
    }
  }

  Widget _buildMobileLayout() {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onClose,
          // onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Compose'),
        backgroundColor: Theme.of(context).cardColor,
        elevation: 1,
      ),
      body: Column(
        children: [
          _buildRecipientsSection(),
          _buildSubjectField(),
          Expanded(
            child: _buildEditorArea(),
          ),
          if (_attachments.isNotEmpty) _buildAttachmentsSection(),
        ],
      ),
      bottomNavigationBar: _buildBottomToolbar(),
    );
  }

  Widget _buildDesktopLayout() {
    if (widget.parentConstraints == null) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: SizedBox(
        width: _size.width,
        height: _size.height,
        child: Card(
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(8),
              topRight: Radius.circular(8),
            ),
          ),
          margin: EdgeInsets.zero,
          elevation: 12,
          child: Column(
            children: [
              GestureDetector(
                onPanUpdate: (details) {
                  if (_isMaximized || widget.parentConstraints == null) return;
                  setState(() {
                    final parent = widget.parentConstraints!;
                    double newDx = _position.dx + details.delta.dx;
                    double newDy = _position.dy + details.delta.dy;
                    final maxDx = max(0.0, parent.maxWidth - _size.width);
                    final maxDy = max(0.0, parent.maxHeight - 40.0);
                    newDx = newDx.clamp(0.0, maxDx);
                    newDy = newDy.clamp(0.0, maxDy);
                    _position = Offset(newDx, newDy);
                  });
                },
                child: _buildHeader(),
              ),
              _buildRecipientsSection(),
              _buildSubjectField(),
              Expanded(
                child: _buildEditorArea(),
              ),
              if (_attachments.isNotEmpty) _buildAttachmentsSection(),
              _buildBottomToolbar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditorArea() {
    final editorStack = Stack(
      children: [
        FocusScope(
          autofocus: true,
          child: ListView.builder(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            itemCount: _bodyContent.length,
            itemBuilder: (context, index) {
              final block = _bodyContent[index];
              final focusNode = block.focusNode!;
              return Container(
                color: _isAllSelected
                    ? Colors.blue.withOpacity(0.2)
                    : Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Focus(
                  focusNode: focusNode,
                  onFocusChange: (hasFocus) {
                    if (hasFocus) {
                      _deselectAll();
                      setState(() {
                        _currentFocusedBlockIndex = index;
                        _selectedBlockIndex =
                            (block.type == ContentBlockType.image) ? index : -1;
                        _updateToolbarState();
                        if (block.type == ContentBlockType.text) {
                          _lastKnownTextEditingValue = block.controller!.value;
                        }
                      });
                    } else {
                      if (_currentFocusedBlockIndex == index) {
                        _lastKnownTextEditingValue = null;
                      }
                    }
                  },
                  onKeyEvent: (node, event) {
                    _onBlockKeyEvent(event, index);
                    return KeyEventResult.ignored;
                  },
                  child: (block.type == ContentBlockType.image)
                      ? _buildResizableImage(context, index)
                      : CustomPaint(
                          painter: QuotePainter(
                            textPainter: TextPainter(
                                text: block.controller!.buildTextSpan(
                                    context: context,
                                    style: _baseTextStyle,
                                    withComposing: false),
                                textAlign: block.alignment,
                                textDirection: TextDirection.ltr),
                            quoteLines: block.quoteLines,
                          ),
                          child: TextField(
                              controller: block.controller,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              cursorColor: Colors.black,
                              textAlign: block.alignment,
                              decoration: const InputDecoration(
                                hintText: '',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                              onTap: () =>
                                  setState(() => _updateToolbarState()),
                              onChanged: (_) => _onTextBlockChanged(index)),
                        ),
                ),
              );
            },
          ),
        ),
        if (_isDragging)
          Positioned.fill(
              child: Container(
                  color: Colors.blue.withOpacity(0.2),
                  child: Center(
                      child: Icon(Icons.add_photo_alternate,
                          size: 80, color: Colors.blue[800])))),
      ],
    );

    final editorWithDropzone = Stack(
      children: [
        editorStack,
        IgnorePointer(
          ignoring: !_isDragging,
          child: DropzoneView(
            operation: DragOperation.copy,
            onCreated: (controller) => _dropzoneController = controller,
            onHover: () => setState(() => _isDragging = true),

            // --- THE FINAL CORRECT IMPLEMENTATION ---
            onDropFile: (dynamic file) async {
              try {
                _saveState();
                if (_dropzoneController == null) return;

                // 1. Get the filename directly from the file object.
                final String fileName = file.name;

                // 2. CORRECT WAY: Pass the file object back to the controller to read its data.
                final Uint8List bytes =
                    await _dropzoneController!.getFileData(file);

                // The rest of the logic is correct.
                final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp']
                    .any((ext) => fileName.toLowerCase().endsWith('.$ext'));

                if (isImage) {
                  await _insertImageFromBytes(bytes, saveState: false);
                } else {
                  await _attachDroppedFile(fileName, bytes);
                }
              } catch (e) {
                _showErrorToast('Error processing dropped file: $e');
              } finally {
                if (mounted) {
                  setState(() => _isDragging = false);
                }
              }
            },
          ),
        ),
      ],
    );

    return Material(
      color: Theme.of(context).cardColor,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (_bodyContent.isNotEmpty && _bodyContent.last.focusNode != null) {
            FocusScope.of(context).requestFocus(_bodyContent.last.focusNode);
          }
        },
        child: KeyboardListener(
          focusNode: _editorAreaFocusNode,
          onKeyEvent: _handleGlobalShortcuts,
          child: widget.isMobileLayout ? editorStack : editorWithDropzone,
        ),
      ),
    );
  }

  void _onTextBlockChanged(int index) {
    final block = _bodyContent[index];
    if (block.type != ContentBlockType.text || _isRestoringState) return;
    final controller = block.controller!;
    final currentValue = controller.value;
    final lastValue = _lastKnownTextEditingValue;
    if (lastValue == null) {
      _lastKnownTextEditingValue = currentValue;
      _updateToolbarState();
      return;
    }
    final oldSelection = lastValue.selection;
    final newText = currentValue.text;
    final oldText = lastValue.text;
    if (newText.length > oldText.length && oldSelection.isCollapsed) {
      final start = oldSelection.start;
      final end = start + (newText.length - oldText.length);
      _activeStyles.forEach((key, isActive) {
        if (isActive) {
          block.styles.add(StyleRange(start: start, end: end, styleKey: key));
        }
      });
      block.styles.add(StyleRange(
          start: start, end: end, styleKey: 'font-$_currentFontFamily'));
      block.styles.add(StyleRange(
          start: start, end: end, styleKey: 'size-$_currentFontSize'));
    }
    _lastKnownTextEditingValue = currentValue;
    _updateToolbarState();
  }

  void _toggleMaximize() {
    if (widget.parentConstraints == null) return;
    setState(() {
      _isMaximized = !_isMaximized;
      if (_isMaximized) {
        _size = Size(
          min(widget.parentConstraints!.maxWidth, 1200),
          widget.parentConstraints!.maxHeight,
        );
        _position = Offset(
          (widget.parentConstraints!.maxWidth - _size.width) / 2,
          0,
        );
      } else {
        _size = _minSize;
        _position = Offset(
          widget.parentConstraints!.maxWidth - _size.width - 60,
          widget.parentConstraints!.maxHeight - _size.height,
        );
      }
    });
  }

  Widget _buildHeader() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8), topRight: Radius.circular(8)),
      ),
      child: Row(
        children: [
          const Text("New Message",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.black54)),
          const Spacer(),
          _buildWindowControlButton(
            icon: _isMaximized
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
            onPressed: _toggleMaximize,
          ),
          const SizedBox(width: 4),
          _buildWindowControlButton(
              icon: Icons.close_rounded, onPressed: widget.onClose),
        ],
      ),
    );
  }

  Widget _buildWindowControlButton(
      {required IconData icon, required VoidCallback onPressed}) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        icon: Icon(icon, color: Colors.grey[700], size: 18),
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        splashRadius: 16,
      ),
    );
  }

  Widget _buildRecipientsSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _toController,
                  decoration: InputDecoration(
                    hintText: "To",
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintStyle: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),
              if (!_showCcField)
                _buildLabelButton(
                  "Cc",
                  () => setState(() => _showCcField = true),
                ),
              if (!_showBccField)
                _buildLabelButton(
                  "Bcc",
                  () => setState(() => _showBccField = true),
                ),
            ],
          ),
        ),
        if (_showCcField) _buildSimpleRecipientField("Cc", _ccController),
        if (_showBccField) _buildSimpleRecipientField("Bcc", _bccController),
      ],
    );
  }

  Widget _buildSimpleRecipientField(
    String hint,
    TextEditingController controller,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          hintStyle: TextStyle(color: Colors.grey[600]),
        ),
      ),
    );
  }

  Widget _buildSubjectField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: TextField(
        controller: _subjectController,
        focusNode: _subjectFocusNode,
        decoration: InputDecoration(
          hintText: "Subject",
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          hintStyle: TextStyle(color: Colors.grey[600]),
        ),
      ),
    );
  }

  _EmailState _captureState() {
    final newBodyContent = _bodyContent.map((block) {
      if (block.type == ContentBlockType.text) {
        final newStyles = block.styles.map((s) => s.copyWith()).toList();
        final controller = block.controller!;
        return ContentBlock(
          type: block.type,
          content: controller.text,
          styles: newStyles,
          alignment: block.alignment,
          quoteLines: Set.from(block.quoteLines),
          isQuoted: block.isQuoted,
        );
      } else {
        return ContentBlock(
          type: block.type,
          content: block.content,
          width: block.width,
          height: block.height,
          aspectRatio: block.aspectRatio,
        );
      }
    }).toList();
    TextSelection? selection;
    if (_currentFocusedBlockIndex >= 0 &&
        _currentFocusedBlockIndex < _bodyContent.length &&
        _bodyContent[_currentFocusedBlockIndex].type == ContentBlockType.text) {
      selection = _bodyContent[_currentFocusedBlockIndex].controller?.selection;
    }
    return _EmailState(
      to: _toController.text,
      cc: _ccController.text,
      bcc: _bccController.text,
      subject: _subjectController.text,
      bodyContent: newBodyContent,
      attachments: _attachments.map((a) => a.copy()).toList(),
      focusedBlockIndex: _currentFocusedBlockIndex,
      selection: selection,
    );
  }

  void _restoreState(_EmailState state) {
    _isRestoringState = true;
    for (var block in _bodyContent) {
      block.controller?.removeListener(_debouncedSaveState);
      block.controller?.dispose();
      block.focusNode?.dispose();
    }
    setState(() {
      _toController.text = state.to;
      _ccController.text = state.cc;
      _bccController.text = state.bcc;
      _subjectController.text = state.subject;
      _attachments.clear();
      _attachments.addAll(state.attachments);
      _bodyContent.clear();
      for (final blockState in state.bodyContent) {
        if (blockState.type == ContentBlockType.text) {
          final styles = blockState.styles;
          final controller = StyledTextEditingController(
            text: blockState.content,
            styles: styles,
            baseTextStyle: _baseTextStyle,
            styleMap: _styleMap,
          )..addListener(_debouncedSaveState);
          _bodyContent.add(
            ContentBlock(
              type: ContentBlockType.text,
              content: blockState.content,
              controller: controller,
              focusNode: FocusNode(),
              styles: styles,
              alignment: blockState.alignment,
              quoteLines: blockState.quoteLines,
              isQuoted: blockState.isQuoted,
            ),
          );
        } else {
          _bodyContent.add(
            ContentBlock(
              type: ContentBlockType.image,
              content: blockState.content,
              width: blockState.width,
              height: blockState.height,
              aspectRatio: blockState.aspectRatio,
              focusNode: FocusNode(),
            ),
          );
        }
      }
      _currentFocusedBlockIndex = -1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final focusIndex = state.focusedBlockIndex;
        if (focusIndex >= 0 && focusIndex < _bodyContent.length) {
          final blockToFocus = _bodyContent[focusIndex];
          FocusScope.of(context).requestFocus(blockToFocus.focusNode);
          if (blockToFocus.type == ContentBlockType.text &&
              state.selection != null) {
            blockToFocus.controller?.selection = state.selection!;
          }
        }
        _updateToolbarState();
        _isRestoringState = false;
      }
    });
  }

  void _saveState() {
    if (_isRestoringState) return;
    final state = _captureState();
    _undoRedoManager.saveState(state);
    if (mounted) setState(() {});
  }

  void _debouncedSaveState() {
    if (_isRestoringState) return;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _saveState);
  }

  void _undo() {
    _debounce?.cancel();
    final currentState = _captureState();
    final stateToRestore = _undoRedoManager.undo(currentState);
    if (stateToRestore != null) {
      _restoreState(stateToRestore);
    }
    if (mounted) setState(() {});
  }

  void _redo() {
    _debounce?.cancel();
    final currentState = _captureState();
    final stateToRestore = _undoRedoManager.redo(currentState);
    if (stateToRestore != null) {
      _restoreState(stateToRestore);
    }
    if (mounted) setState(() {});
  }

  void _handleOutOfRecipientFocus() {
    if (_subjectFocusNode.hasFocus) {
      setState(() {
        if (_ccController.text.isEmpty) _showCcField = false;
        if (_bccController.text.isEmpty) _showBccField = false;
      });
    }
  }

  ContentBlock? get _currentBlock => (_currentFocusedBlockIndex >= 0 &&
          _currentFocusedBlockIndex < _bodyContent.length)
      ? _bodyContent[_currentFocusedBlockIndex]
      : null;

  bool _isFormatActive(String styleKey) {
    if (_activeStyles[styleKey] == true) {
      return true;
    }
    final block = _currentBlock;
    if (block == null || block.type != ContentBlockType.text) {
      return false;
    }
    final controller = block.controller!;
    final styles = block.styles;
    final selection = controller.selection;
    if (!selection.isValid) return false;
    if (selection.isCollapsed) {
      if (selection.start == 0) return false;
      final checkPos = selection.start - 1;
      return styles.any(
        (s) =>
            s.styleKey == styleKey && s.start <= checkPos && s.end > checkPos,
      );
    } else {
      return styles.any(
        (s) =>
            s.styleKey == styleKey &&
            s.start <= selection.start &&
            s.end >= selection.end,
      );
    }
  }

  void _updateToolbarState() {
    setState(() {
      final block = _currentBlock;
      if (block == null || block.type != ContentBlockType.text) {
        _alignment = TextAlign.left;
        _isNumberedListActive = false;
        _isBulletedListActive = false;
        _isQuoteActive = false;
        return;
      }
      final controller = block.controller!;
      final text = controller.text;
      final selection = controller.selection;
      _alignment = block.alignment;
      if (selection.isValid) {
        final lineStart =
            text.lastIndexOf('\n', max(0, selection.start - 1)) + 1;
        _isQuoteActive = block.quoteLines.contains(lineStart);
        if (text.isNotEmpty) {
          final lineEnd = text.indexOf('\n', lineStart);
          final currentLine = text.substring(
            lineStart,
            lineEnd == -1 ? text.length : lineEnd,
          );
          _isNumberedListActive = RegExp(r'^\d+\.\s').hasMatch(currentLine);
          _isBulletedListActive = RegExp(r'^•\s').hasMatch(currentLine);
        } else {
          _isNumberedListActive = false;
          _isBulletedListActive = false;
        }
      } else {
        _isQuoteActive = false;
        _isNumberedListActive = false;
        _isBulletedListActive = false;
      }
    });
  }

  void _toggleStyle(String styleKey) {
    _saveState();
    final block = _currentBlock;
    if (block == null || block.type != ContentBlockType.text) return;
    final controller = block.controller!;
    final selection = controller.selection;
    if (selection.isCollapsed) {
      setState(() {
        _activeStyles[styleKey] = !_activeStyles[styleKey]!;
      });
    } else {
      _applyStyleToSelection(styleKey);
    }
  }

  void _applyStyleToSelection(String styleKey) {
    final block = _currentBlock;
    if (block == null || block.type != ContentBlockType.text) return;
    final controller = block.controller!;
    final styles = block.styles;
    final selection = controller.selection;
    if (selection.isCollapsed) return;
    const fontPrefix = 'font-';
    const sizePrefix = 'size-';
    bool isReplacementStyle =
        styleKey.startsWith(fontPrefix) || styleKey.startsWith(sizePrefix);
    if (isReplacementStyle) {
      if (styleKey.startsWith(fontPrefix)) {
        styles.removeWhere(
          (s) =>
              s.styleKey.startsWith(fontPrefix) &&
              max(s.start, selection.start) < min(s.end, selection.end),
        );
      } else if (styleKey.startsWith(sizePrefix)) {
        styles.removeWhere(
          (s) =>
              s.styleKey.startsWith(sizePrefix) &&
              max(s.start, selection.start) < min(s.end, selection.end),
        );
      }
      styles.add(
        StyleRange(
          start: selection.start,
          end: selection.end,
          styleKey: styleKey,
        ),
      );
    } else {
      final isApplied = styles.any(
        (s) =>
            s.styleKey == styleKey &&
            s.start <= selection.start &&
            s.end >= selection.end,
      );
      styles.removeWhere(
        (s) =>
            s.styleKey == styleKey &&
            max(s.start, selection.start) < min(s.end, selection.end),
      );
      if (!isApplied) {
        styles.add(
          StyleRange(
            start: selection.start,
            end: selection.end,
            styleKey: styleKey,
          ),
        );
      }
    }
    setState(() {
      controller.value = controller.value.copyWith();
      _updateToolbarState();
    });
  }

  void _changeFont(String? newFontFamily) {
    _saveState();
    if (newFontFamily == null) return;
    setState(() {
      _currentFontFamily = newFontFamily;
    });
    if (_currentBlock?.controller?.selection.isCollapsed == false) {
      _applyStyleToSelection('font-$newFontFamily');
    }
  }

  void _changeFontSize(double? newSize) {
    _saveState();
    if (newSize == null) return;
    setState(() {
      _currentFontSize = newSize;
    });
    if (_currentBlock?.controller?.selection.isCollapsed == false) {
      _applyStyleToSelection('size-$newSize');
    }
  }

  void _changeAlignment(TextAlign newAlignment) {
    _saveState();
    setState(() {
      for (final block in _bodyContent) {
        if (block.type == ContentBlockType.text) {
          block.alignment = newAlignment;
        }
      }
    });
    _updateToolbarState();
  }

  void _toggleListStyle(String type) {
    _saveState();
    bool shouldTurnOff = false;
    final firstTextBlock = _bodyContent.firstWhere(
        (b) =>
            b.type == ContentBlockType.text &&
            b.controller != null &&
            b.controller!.text.isNotEmpty,
        orElse: () => ContentBlock(type: ContentBlockType.text, content: ''));
    if (firstTextBlock.controller != null) {
      final firstLine = firstTextBlock.controller!.text.split('\n').first;
      if (type == 'numbered') {
        shouldTurnOff = RegExp(r'^\d+\.\s').hasMatch(firstLine);
      } else {
        shouldTurnOff = RegExp(r'^•\s').hasMatch(firstLine);
      }
    }
    int listCounter = 1;
    final numRegex = RegExp(r'^(\d+)\.\s');
    const bulletMarker = '• ';
    final bulletRegex = RegExp(r'^' + bulletMarker);
    setState(() {
      for (final block in _bodyContent) {
        if (block.type == ContentBlockType.text && block.controller != null) {
          final controller = block.controller!;
          final originalText = controller.text;
          final lines = originalText.split('\n');
          final newLines = <String>[];
          for (String currentLine in lines) {
            String cleanLine = currentLine
                .replaceFirst(numRegex, '')
                .replaceFirst(bulletRegex, '');
            if (shouldTurnOff) {
              newLines.add(cleanLine);
            } else {
              if (cleanLine.trim().isEmpty) {
                newLines.add(cleanLine);
                continue;
              }
              if (type == 'numbered') {
                newLines.add('${listCounter++}. $cleanLine');
              } else {
                newLines.add('$bulletMarker$cleanLine');
              }
            }
          }
          controller.text = newLines.join('\n');
        }
      }
    });
    _updateToolbarState();
  }

  void _toggleQuoteBlock() {
    _saveState();
    final block = _currentBlock;
    if (block == null || block.type != ContentBlockType.text) return;
    final controller = block.controller!;
    final selection = controller.selection;
    final text = controller.text;
    final firstLineStart =
        text.lastIndexOf('\n', max(0, selection.start - 1)) + 1;
    final isAdding = !block.quoteLines.contains(firstLineStart);
    final startLineIndex =
        text.substring(0, selection.start).split('\n').length - 1;
    final endLineIndex =
        text.substring(0, selection.end).split('\n').length - 1;
    final lines = text.split('\n');
    final affectedLineStarts = <int>{};
    int currentPos = 0;
    for (int i = 0; i < lines.length; i++) {
      if (i >= startLineIndex && i <= endLineIndex) {
        affectedLineStarts.add(currentPos);
      }
      currentPos += lines[i].length + 1;
    }
    setState(() {
      if (isAdding) {
        block.quoteLines.addAll(affectedLineStarts);
      } else {
        block.quoteLines.removeAll(affectedLineStarts);
      }
    });
    _updateToolbarState();
  }

  void _changeIndent({required bool increase}) {
    _saveState();
    final block = _currentBlock;
    if (block == null || block.type != ContentBlockType.text) return;
    final controller = block.controller!;
    final selection = controller.selection;
    final originalText = controller.text;
    const indent = '    ';
    final lines = originalText.split('\n');
    final selectionStartLine =
        originalText.substring(0, selection.start).split('\n').length - 1;
    final selectionEndLine =
        originalText.substring(0, selection.end).split('\n').length - 1;
    int charsChanged = 0;
    for (int i = selectionStartLine; i <= selectionEndLine; i++) {
      if (increase) {
        lines[i] = indent + lines[i];
        charsChanged += indent.length;
      } else {
        if (lines[i].startsWith(indent)) {
          lines[i] = lines[i].substring(indent.length);
          charsChanged -= indent.length;
        }
      }
    }
    final newText = lines.join('\n');
    final newSelection = TextSelection(
      baseOffset: selection.start,
      extentOffset: selection.end + charsChanged,
    );
    controller.text = newText;
    controller.selection = newSelection;
  }

  void _clearFormatting() {
    _saveState();
    setState(() {
      for (final block in _bodyContent) {
        if (block.type == ContentBlockType.text) {
          _clearFormattingForBlock(block);
        }
      }
      _activeStyles.updateAll((key, value) => false);
    });
    _deselectAll();
    _updateToolbarState();
  }

  void _clearFormattingForBlock(ContentBlock block) {
    final controller = block.controller!;
    if (controller.text.isEmpty &&
        block.styles.isEmpty &&
        block.quoteLines.isEmpty &&
        block.alignment == TextAlign.left) return;
    String newText = controller.text;
    final lines = newText.split('\n');
    final numRegex = RegExp(r'^\d+\.\s');
    final bulletRegex = RegExp(r'^•\s');
    for (int i = 0; i < lines.length; i++) {
      lines[i] = lines[i]
          .replaceFirst(numRegex, '')
          .replaceFirst(bulletRegex, '')
          .trimLeft();
    }
    newText = lines.join('\n');
    final originalSelection = controller.selection;
    final lengthDifference = controller.text.length - newText.length;
    controller.text = newText;
    block.styles.clear();
    block.quoteLines.clear();
    block.isQuoted = false;
    block.alignment = TextAlign.left;
    controller.selection = TextSelection(
      baseOffset: max(0, originalSelection.baseOffset - lengthDifference),
      extentOffset: max(0, originalSelection.extentOffset - lengthDifference),
    );
    controller.value = controller.value.copyWith();
  }

  void _addTextBlock({
    required int atIndex,
    String initialText = '',
    bool saveState = true,
  }) {
    if (saveState) {
      _saveState();
    }
    final styles = <StyleRange>[];
    final controller = StyledTextEditingController(
      styles: styles,
      baseTextStyle: _baseTextStyle,
      styleMap: _styleMap,
      text: initialText,
    )..addListener(_debouncedSaveState);
    final focusNode = FocusNode();
    final textBlock = ContentBlock(
      type: ContentBlockType.text,
      content: initialText,
      controller: controller,
      focusNode: focusNode,
      styles: styles,
    );
    setState(() {
      _bodyContent.insert(atIndex, textBlock);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(focusNode);
        _currentFocusedBlockIndex = atIndex;
        _updateToolbarState();
      }
    });
  }

  void _handleGlobalShortcuts(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return;
    }

    final isUndo = (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed) &&
        event.logicalKey == LogicalKeyboardKey.keyZ;
    final isRedo = (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed) &&
        (event.logicalKey == LogicalKeyboardKey.keyY ||
            (HardwareKeyboard.instance.isShiftPressed &&
                event.logicalKey == LogicalKeyboardKey.keyZ));

    if (isUndo) {
      _undo();
      return;
    }
    if (isRedo) {
      _redo();
      return;
    }
    if (_isSelectAllShortcut(event)) {
      _handleSelectAll();
      return;
    }
    if (_isAllSelected &&
        (event.logicalKey == LogicalKeyboardKey.delete ||
            event.logicalKey == LogicalKeyboardKey.backspace)) {
      _handleDeleteAll();
      return;
    }
    if (_isPasteShortcut(event)) {
      _handlePaste();
      return;
    }
  }

  void _onBlockKeyEvent(KeyEvent event, int index) {
    if (event is! KeyDownEvent) return;

    final Set<LogicalKeyboardKey> modifierKeys = {
      LogicalKeyboardKey.shift,
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.shiftRight,
      LogicalKeyboardKey.control,
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
      LogicalKeyboardKey.alt,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
      LogicalKeyboardKey.meta,
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.metaRight,
      LogicalKeyboardKey.capsLock,
    };
    if (modifierKeys.contains(event.logicalKey)) {
      return;
    }

    final block = _bodyContent[index];
    if (block.type == ContentBlockType.image) {
      if (event.logicalKey == LogicalKeyboardKey.backspace ||
          event.logicalKey == LogicalKeyboardKey.delete) {
        _deleteBlock(index);
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _moveFocus(index, forward: false);
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _moveFocus(index, forward: true);
        return;
      }
      return;
    }
    if (block.type == ContentBlockType.text) {
      final controller = block.controller!;
      final selection = controller.selection;
      bool shouldSaveState = false;
      if (event.logicalKey == LogicalKeyboardKey.enter &&
          !HardwareKeyboard.instance.isControlPressed &&
          !HardwareKeyboard.instance.isMetaPressed) {
        shouldSaveState = true;
      }
      if (event.logicalKey == LogicalKeyboardKey.backspace &&
          selection.isCollapsed &&
          selection.start == 0 &&
          index > 0) {
        shouldSaveState = true;
      }
      if (shouldSaveState) _saveState();

      if (event.logicalKey == LogicalKeyboardKey.enter &&
          !HardwareKeyboard.instance.isControlPressed &&
          !HardwareKeyboard.instance.isMetaPressed) {
        final text = controller.text;
        if (!selection.isValid) return;
        final textBefore = text.substring(0, selection.start);
        final textAfter = text.substring(selection.end);

        setState(() {
          controller.text = textBefore;

          final styles = <StyleRange>[];
          final newController = StyledTextEditingController(
            styles: styles,
            baseTextStyle: _baseTextStyle,
            styleMap: _styleMap,
            text: textAfter,
          )..addListener(_debouncedSaveState);
          final focusNode = FocusNode();
          final newBlock = ContentBlock(
            type: ContentBlockType.text,
            content: textAfter,
            controller: newController,
            focusNode: focusNode,
            styles: styles,
          );

          final newBlockIndex = index + 1;
          _bodyContent.insert(newBlockIndex, newBlock);

          final currentLineStart =
              text.lastIndexOf('\n', max(0, selection.start - 1)) + 1;
          if (block.quoteLines.contains(currentLineStart)) {
            newBlock.quoteLines.add(0);
          }
          newBlock.alignment = block.alignment;
          final lastLine = textBefore.split('\n').last;
          final numRegex = RegExp(r'^\d+\.\s');
          final bulletRegex = RegExp(r'^•\s');
          final numMatch = numRegex.firstMatch(lastLine);
          final bulletMatch = bulletRegex.firstMatch(lastLine);
          String prefix = '';
          if (lastLine.trim().isEmpty &&
              (numMatch != null || bulletMatch != null)) {
            final lineStart = textBefore.lastIndexOf(lastLine);
            controller.text = textBefore.substring(0, lineStart);
            newBlock.controller!.text = textAfter;
          } else if (numMatch != null) {
            prefix = '${int.parse(numMatch.group(1)!) + 1}. ';
          } else if (bulletMatch != null) {
            prefix = '• ';
          }
          if (prefix.isNotEmpty) {
            newBlock.controller!.text = prefix + newBlock.controller!.text;
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              FocusScope.of(context).requestFocus(focusNode);
              if (prefix.isNotEmpty) {
                newController.selection = TextSelection.fromPosition(
                  TextPosition(offset: prefix.length),
                );
              }
            }
          });
        });
        return;
      }
      if (event.logicalKey == LogicalKeyboardKey.backspace &&
          selection.baseOffset == 0 &&
          selection.extentOffset == 0 &&
          index > 0) {
        final previousBlock = _bodyContent[index - 1];
        if (previousBlock.type == ContentBlockType.text) {
          final prevController = previousBlock.controller!;
          final cursorPosition = prevController.text.length;
          setState(() {
            prevController.text += controller.text;
            _bodyContent.removeAt(index);
            FocusScope.of(context).requestFocus(previousBlock.focusNode);
            prevController.selection = TextSelection.fromPosition(
              TextPosition(offset: cursorPosition),
            );
          });
        } else if (previousBlock.type == ContentBlockType.image) {
          _deleteBlock(index - 1);
        }
        return;
      }
      if (selection.isCollapsed) {
        final text = controller.text;
        final cursorPosition = selection.start;
        final currentLine =
            text.substring(0, cursorPosition).split('\n').length - 1;
        if (event.logicalKey == LogicalKeyboardKey.arrowUp &&
            currentLine == 0) {
          _moveFocus(index, forward: false);
        } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
          final totalLines = text.split('\n').length;
          if (currentLine == totalLines - 1) {
            _moveFocus(index, forward: true);
          }
        }
      }
    }
  }

  void _moveFocus(int currentIndex, {required bool forward}) {
    if (currentIndex < 0 || currentIndex >= _bodyContent.length) return;
    final int nextIndex = forward ? currentIndex + 1 : currentIndex - 1;
    if (nextIndex >= 0 && nextIndex < _bodyContent.length) {
      final nextBlock = _bodyContent[nextIndex];
      if (nextBlock.focusNode != null) {
        FocusScope.of(context).requestFocus(nextBlock.focusNode);
        if (nextBlock.type == ContentBlockType.text) {
          final offset = forward ? 0 : nextBlock.controller!.text.length;
          nextBlock.controller!.selection = TextSelection.fromPosition(
            TextPosition(offset: offset),
          );
        }
      }
    }
  }

  Future<void> _attachFile() async {
    _saveState();
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      for (final file in result.files) {
        if (file.bytes == null) continue;
        await _attachDroppedFile(file.name, file.bytes!);
      }
      setState(() {});
    }
  }

  Future<void> _attachDroppedFile(String fileName, Uint8List fileBytes) async {
    _saveState();
    final attachment = Attachment(
      name: fileName,
      sizeInKB: (fileBytes.lengthInBytes / 1024).round(),
      isUploading: true,
      bytes: fileBytes,
    );

    // This function now just modifies the local list.
    // The final setState is the caller's responsibility.
    _attachments.add(attachment);

    _authService
        .uploadAttachment(
      fileName: fileName,
      fileBytes: fileBytes,
    )
        .then((uploadResponse) {
      if (!mounted) return;
      final int attachmentIndex = _attachments.indexOf(attachment);
      if (attachmentIndex != -1) {
        if (uploadResponse['success'] == true) {
          final List<dynamic> filePaths = uploadResponse['data']['FilePaths'];
          if (filePaths.isNotEmpty) {
            final String relativePath = filePaths.first;
            if (mounted) {
              setState(() {
                _attachments[attachmentIndex].serverPath = relativePath;
                _attachments[attachmentIndex].isUploading = false;
              });
            }
          }
        } else {
          _showErrorToast(
              "Failed to upload ${fileName}: ${uploadResponse['message']}");
          if (mounted) {
            setState(() {
              _attachments.removeAt(attachmentIndex);
            });
          }
        }
      }
    });
  }

  void _removeAttachment(int index) {
    _saveState();
    setState(() {
      final attachment = _attachments[index];
      _uploadControllers[attachment]?.dispose();
      _uploadControllers.remove(attachment);
      _attachments.removeAt(index);
    });
  }

  MimeType _getMimeTypeFromName(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return MimeType.jpeg;
      case 'png':
        return MimeType.png;
      case 'pdf':
        return MimeType.pdf;
      case 'txt':
        return MimeType.text;
      default:
        return MimeType.other;
    }
  }

  Future<void> _openAttachment(int index) async {
    final attachment = _attachments[index];
    if (attachment.isUploading || attachment.bytes == null) return;

    try {
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: attachment.name,
          bytes: attachment.bytes!,
          mimeType: _getMimeTypeFromName(attachment.name),
        );
      } else {
        final dir = await getTemporaryDirectory();
        final filePath = '${dir.path}/${attachment.name}';
        final file = File(filePath);
        await file.writeAsBytes(attachment.bytes!);

        await OpenAppFile.open(filePath);
      }
    } catch (e) {
      if (mounted) {
        _showErrorToast('Could not open or save file: $e');
      }
    }
  }

  Future<void> _insertImageFromBytes(
    Uint8List imageBytes, {
    bool saveState = true,
  }) async {
    if (saveState) {
      _saveState();
    }
    _deselectAll();

    final decodedImage = await decodeImageFromList(imageBytes);
    double initialWidth = decodedImage.width.toDouble();
    double initialHeight = decodedImage.height.toDouble();
    if (initialWidth > _size.width - 32) {
      final scale = (_size.width - 32) / initialWidth;
      initialWidth = _size.width - 32;
      initialHeight = initialHeight * scale;
    }

    final imageBlock = ContentBlock(
      type: ContentBlockType.image,
      content: imageBytes,
      width: initialWidth,
      height: initialHeight,
      aspectRatio: initialWidth / initialHeight,
      focusNode: FocusNode(),
    );

    int targetIndex = _currentFocusedBlockIndex;
    if (targetIndex < 0 ||
        targetIndex >= _bodyContent.length ||
        _bodyContent.isEmpty) {
      targetIndex = 0;
      _bodyContent.insert(0, imageBlock);
      _addTextBlockAfterImage(1);
    } else {
      final currentBlock = _bodyContent[targetIndex];
      if (currentBlock.type != ContentBlockType.text) {
        targetIndex++;
        _bodyContent.insert(targetIndex, imageBlock);
        _addTextBlockAfterImage(targetIndex + 1);
      } else {
        final controller = currentBlock.controller!;
        final selection = controller.selection;
        final textBeforeCursor =
            controller.text.substring(0, selection.baseOffset);
        final textAfterCursor = controller.text.substring(selection.baseOffset);

        if (textBeforeCursor.isEmpty && textAfterCursor.isEmpty) {
          _bodyContent[targetIndex] = imageBlock;
          _addTextBlockAfterImage(targetIndex + 1);
        } else {
          currentBlock.controller!.text = textBeforeCursor;
          targetIndex++;
          _bodyContent.insert(targetIndex, imageBlock);
          _addTextBlockAfterImage(targetIndex + 1,
              initialText: textAfterCursor);
        }
      }
    }
  }

  void _addTextBlockAfterImage(int atIndex, {String initialText = ''}) {
    final styles = <StyleRange>[];
    final controller = StyledTextEditingController(
      styles: styles,
      baseTextStyle: _baseTextStyle,
      styleMap: _styleMap,
      text: initialText,
    )..addListener(_debouncedSaveState);
    final focusNode = FocusNode();
    final textBlock = ContentBlock(
      type: ContentBlockType.text,
      content: initialText,
      controller: controller,
      focusNode: focusNode,
      styles: styles,
    );
    _bodyContent.insert(atIndex, textBlock);

    // Request focus after the frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(focusNode);
        _currentFocusedBlockIndex = atIndex;
        _updateToolbarState();
      }
    });
  }

  void _deleteBlock(int index, {bool saveState = true}) {
    if (index < 0 || index >= _bodyContent.length) return;
    if (saveState) _saveState();

    final block = _bodyContent.removeAt(index);
    block.controller?.removeListener(_debouncedSaveState);
    block.controller?.dispose();
    block.focusNode?.dispose();
    _selectedBlockIndex = -1;
    if (_bodyContent.isEmpty) {
      _addTextBlock(atIndex: 0, saveState: false);
    } else {
      final newFocusIndex = (index > 0) ? index - 1 : 0;
      if (newFocusIndex < _bodyContent.length) {
        _moveFocus(newFocusIndex + 1, forward: false);
      }
    }
    setState(() {});
  }

  void _handleDeleteAll() {
    _saveState();
    setState(() {
      for (final block in _bodyContent) {
        block.controller?.removeListener(_debouncedSaveState);
        block.controller?.dispose();
        block.focusNode?.dispose();
      }
      _bodyContent.clear();
      for (final controller in _uploadControllers.values) {
        controller.dispose();
      }
      _uploadControllers.clear();
      _attachments.clear();
      _isAllSelected = false;
      _selectedBlockIndex = -1;
    });
    _addTextBlock(atIndex: 0, saveState: false);
  }

  bool _isSelectAllShortcut(KeyEvent event) {
    return (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed) &&
        event.logicalKey == LogicalKeyboardKey.keyA;
  }

  bool _isPasteShortcut(KeyEvent event) {
    return (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed) &&
        event.logicalKey == LogicalKeyboardKey.keyV;
  }

  void _handleSelectAll() {
    setState(() {
      for (final block in _bodyContent) {
        if (block.type == ContentBlockType.text) {
          block.controller?.selection = TextSelection(
            baseOffset: 0,
            extentOffset: block.controller!.text.length,
          );
        }
      }
      _isAllSelected = true;
      _selectedBlockIndex = -1;
    });
    FocusScope.of(context).requestFocus(_editorAreaFocusNode);
  }

  void _deselectAll() {
    if (_isAllSelected) {
      setState(() {
        _isAllSelected = false;
        for (final block in _bodyContent) {
          if (block.type == ContentBlockType.text) {
            final controller = block.controller;
            if (controller != null &&
                controller.selection.baseOffset !=
                    controller.selection.extentOffset) {
              controller.selection = TextSelection.fromPosition(
                TextPosition(offset: controller.selection.baseOffset),
              );
            }
          }
        }
      });
    }
  }

  Future<void> _handlePaste() async {
    _saveState();
    _deselectAll();
    final imageBytes = await Pasteboard.image;
    if (imageBytes != null && mounted) {
      await _insertImageFromBytes(imageBytes, saveState: false);
      setState(() {});
      return;
    }
    final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clipboardData?.text;
    if (text != null && text.isNotEmpty) {
      final currentBlock = _currentBlock;
      if (currentBlock?.type == ContentBlockType.text) {
        final controller = currentBlock!.controller!;
        final selection = controller.selection;
        controller.text = controller.text.replaceRange(
          selection.start,
          selection.end,
          text,
        );
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: selection.start + text.length),
        );
      }
    }
  }

  Future<void> _handleImageCopy(int index) async {
    final imageBlock = _bodyContent[index];
    await Pasteboard.writeImage(imageBlock.content as Uint8List);
    if (mounted) {
      _showErrorToast('Image copied to clipboard.');
    }
  }

  void _handleResize(
    DragUpdateDetails details,
    ContentBlock block,
    HandlePosition handle,
  ) {
    setState(() {
      double newWidth = block.width!;
      double newHeight = block.height!;
      final bool isCorner = [
        HandlePosition.topLeft,
        HandlePosition.topRight,
        HandlePosition.bottomLeft,
        HandlePosition.bottomRight,
      ].contains(handle);
      if (handle == HandlePosition.topLeft ||
          handle == HandlePosition.centerLeft ||
          handle == HandlePosition.bottomLeft) {
        newWidth -= details.delta.dx;
      } else if (handle == HandlePosition.topRight ||
          handle == HandlePosition.centerRight ||
          handle == HandlePosition.bottomRight) {
        newWidth += details.delta.dx;
      }
      if (handle == HandlePosition.topLeft ||
          handle == HandlePosition.topCenter ||
          handle == HandlePosition.topRight) {
        newHeight -= details.delta.dy;
      } else if (handle == HandlePosition.bottomLeft ||
          handle == HandlePosition.bottomCenter ||
          handle == HandlePosition.bottomRight) {
        newHeight += details.delta.dy;
      }
      newWidth = newWidth.clamp(50.0, _size.width - 32.0);
      newHeight = newHeight.clamp(50.0, double.infinity);
      if (isCorner && block.aspectRatio != null) {
        if (details.delta.dx.abs() > details.delta.dy.abs()) {
          newHeight = newWidth / block.aspectRatio!;
        } else {
          newWidth = newHeight * block.aspectRatio!;
        }
        newWidth = newWidth.clamp(50.0, _size.width - 32.0);
        newHeight = newHeight.clamp(50.0, double.infinity);
      }
      block.width = newWidth;
      block.height = newHeight;
      if (!isCorner) {
        block.aspectRatio = newWidth / newHeight;
      }
    });
  }

  Widget _buildResizeHandle({
    required ContentBlock block,
    required HandlePosition handle,
    required SystemMouseCursor cursor,
    double? top,
    double? bottom,
    double? left,
    double? right,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: MouseRegion(
        cursor: cursor,
        child: GestureDetector(
          onPanStart: (_) => _saveState(),
          onPanUpdate: (details) => _handleResize(details, block, handle),
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResizableImage(BuildContext context, int index) {
    final block = _bodyContent[index];
    bool isSelected = !_isAllSelected && _selectedBlockIndex == index;
    bool isHovered = !widget.isMobileLayout && _hoveredImageIndex == index;

    final imageWidget = Container(
      margin: const EdgeInsets.symmetric(vertical: 16.0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: block.width,
              height: block.height,
              padding: const EdgeInsets.all(2.0),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSelected || _isAllSelected
                      ? Colors.blue
                      : Colors.transparent,
                  width: 2.0,
                ),
              ),
              child: Image.memory(
                block.content as Uint8List,
                fit: BoxFit.fill,
              ),
            ),
            if (isSelected || isHovered)
              Positioned(
                top: -10,
                right: -10,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _deleteBlock(index),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
              ),
            if (isSelected && !widget.isMobileLayout) ...[
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.topLeft,
                cursor: SystemMouseCursors.resizeUpLeft,
                top: 0,
                left: 0,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.topRight,
                cursor: SystemMouseCursors.resizeUpRight,
                top: 0,
                right: 0,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.bottomLeft,
                cursor: SystemMouseCursors.resizeDownLeft,
                bottom: 0,
                left: 0,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.bottomRight,
                cursor: SystemMouseCursors.resizeDownRight,
                bottom: 0,
                right: 0,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.topCenter,
                cursor: SystemMouseCursors.resizeUpDown,
                top: 0,
                left: block.width! / 2 - 6,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.bottomCenter,
                cursor: SystemMouseCursors.resizeUpDown,
                bottom: 0,
                left: block.width! / 2 - 6,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.centerLeft,
                cursor: SystemMouseCursors.resizeLeftRight,
                top: block.height! / 2 - 6,
                left: 0,
              ),
              _buildResizeHandle(
                block: block,
                handle: HandlePosition.centerRight,
                cursor: SystemMouseCursors.resizeLeftRight,
                top: block.height! / 2 - 6,
                right: 0,
              ),
            ],
          ],
        ),
      ),
    );

    final mainGestureDetector = GestureDetector(
      onTap: () {
        _deselectAll();
        setState(() {
          _selectedBlockIndex = index;
          _currentFocusedBlockIndex = index;
          _updateToolbarState();
          FocusScope.of(context).requestFocus(block.focusNode);
        });
      },
      child: imageWidget,
    );

    if (widget.isMobileLayout) {
      return GestureDetector(
        onLongPress: () {
          showModalBottomSheet(
            context: context,
            builder: (context) => SafeArea(
              child: Wrap(
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.copy),
                    title: const Text('Copy Image'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _handleImageCopy(index);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete),
                    title: const Text('Delete Image'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _deleteBlock(index);
                    },
                  ),
                ],
              ),
            ),
          );
        },
        child: mainGestureDetector,
      );
    } else {
      return ContextMenuRegion(
        onItemSelected: (item) => item.onSelected?.call(),
        menuItems: [
          MenuItem(
            title: 'Copy Image',
            onSelected: () => _handleImageCopy(index),
          ),
          MenuItem(
              title: 'Delete Image', onSelected: () => _deleteBlock(index)),
        ],
        child: MouseRegion(
          onEnter: (_) => setState(() => _hoveredImageIndex = index),
          onExit: (_) => setState(() => _hoveredImageIndex = -1),
          child: mainGestureDetector,
        ),
      );
    }
  }

  Widget _buildAttachmentsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(color: Theme.of(context).cardColor),
      child: Wrap(
        spacing: 8.0,
        runSpacing: 4.0,
        children: List.generate(_attachments.length, (index) {
          final attachment = _attachments[index];
          Widget chipContent;

          if (attachment.isUploading) {
            chipContent = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Uploading ${attachment.name}...',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            );
          } else {
            final bool isHovered =
                !widget.isMobileLayout && _hoveredAttachmentIndex == index;
            final bool isLinkStyle = isHovered || widget.isMobileLayout;

            chipContent = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    attachment.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          isLinkStyle ? Colors.blue.shade700 : Colors.black87,
                      decoration: isLinkStyle ? TextDecoration.underline : null,
                      decorationColor: Colors.blue.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '(${attachment.sizeInKB} KB)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          }
          final Widget chip = Chip(
            label: chipContent,
            labelPadding: const EdgeInsets.symmetric(horizontal: 8),
            onDeleted: () => _removeAttachment(index),
            deleteIcon: const Icon(Icons.close, size: 18),
            backgroundColor: Colors.grey[100],
            padding: const EdgeInsets.all(8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: Colors.grey[400]!),
            ),
          );

          if (attachment.isUploading) {
            return chip;
          }

          final tappableChip = GestureDetector(
            onTap: () => _openAttachment(index),
            behavior: HitTestBehavior.opaque,
            child: chip,
          );

          if (widget.isMobileLayout) {
            return tappableChip;
          } else {
            return MouseRegion(
              onEnter: (_) => setState(() => _hoveredAttachmentIndex = index),
              onExit: (_) => setState(() => _hoveredAttachmentIndex = null),
              cursor: SystemMouseCursors.click,
              child: tappableChip,
            );
          }
        }),
      ),
    );
  }

  Widget _buildLabelButton(String label, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12.0),
        child: Text(
          label,
          style: TextStyle(color: Colors.grey[700], fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildBottomToolbar() {
    return Container(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      color: Theme.of(context).cardColor,
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Colors.grey[300]!)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_showFormatToolbar) _buildFullFormatToolbar(),
              Row(
                children: [
                  if (!widget.isMobileLayout) ...[
                    ElevatedButton(
                      onPressed: _isSending || _isSentSuccessfully
                          ? null
                          : _handleSendEmail,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSentSuccessfully
                            ? Colors.green.shade600
                            : Colors.blue[700],
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            _isSentSuccessfully ? Colors.green.shade600 : null,
                        disabledForegroundColor:
                            _isSentSuccessfully ? Colors.white : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: _isSending
                            ? const SizedBox(
                                key: ValueKey('loader'),
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : _isSentSuccessfully
                                ? const Row(
                                    key: ValueKey('success'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check, size: 20),
                                      SizedBox(width: 8),
                                      Text("Sent"),
                                    ],
                                  )
                                : const Text("Send", key: ValueKey('send')),
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Tooltip(
                    message: 'Formatting options',
                    child: IconButton(
                      icon: const Icon(Icons.format_color_text),
                      color: _showFormatToolbar
                          ? Theme.of(context).primaryColor
                          : Colors.black54,
                      onPressed: () => setState(
                          () => _showFormatToolbar = !_showFormatToolbar),
                    ),
                  ),
                  Tooltip(
                    message: 'Insert Image',
                    child: IconButton(
                      icon: const Icon(Icons.image_outlined),
                      color: Colors.black54,
                      onPressed: () async {
                        _saveState();
                        final picker = ImagePicker();
                        final imageFile = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (imageFile == null) return;
                        final imageBytes = await imageFile.readAsBytes();
                        await _insertImageFromBytes(imageBytes,
                            saveState: false);
                        setState(() {});
                      },
                    ),
                  ),
                  Tooltip(
                    message: 'Attach file',
                    child: IconButton(
                      icon: const Icon(Icons.attach_file),
                      color: Colors.black54,
                      onPressed: _attachFile,
                    ),
                  ),
                  if (kDebugMode)
                    Tooltip(
                      message: 'Show Raw Body HTML (Debug)',
                      child: IconButton(
                        icon: const Icon(Icons.code),
                        color: Colors.red.shade700,
                        onPressed: _showRawBodyPreview,
                      ),
                    ),
                  if (widget.isMobileLayout) const Spacer(),
                  if (widget.isMobileLayout)
                    TextButton(
                      onPressed: _isSending ? null : _handleSendEmail,
                      child: const Text(
                        "SEND",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFullFormatToolbar() {
    const double iconSize = 20.0;
    const EdgeInsets padding = EdgeInsets.all(6.0);
    const BoxConstraints constraints = BoxConstraints();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Wrap(
        spacing: 2.0,
        runSpacing: 4.0,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Tooltip(
            message: 'Undo (Ctrl+Z)',
            child: IconButton(
              icon: const Icon(Icons.undo),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _undoRedoManager.canUndo ? Colors.black54 : Colors.grey,
              onPressed: _undoRedoManager.canUndo ? _undo : null,
            ),
          ),
          Tooltip(
            message: 'Redo (Ctrl+Y)',
            child: IconButton(
              icon: const Icon(Icons.redo),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _undoRedoManager.canRedo ? Colors.black54 : Colors.grey,
              onPressed: _undoRedoManager.canRedo ? _redo : null,
            ),
          ),
          const VerticalDivider(indent: 8, endIndent: 8),
          Tooltip(
            message: 'Font',
            child: DropdownButton<String>(
              value: _currentFontFamily,
              underline: const SizedBox.shrink(),
              onChanged: _changeFont,
              items: _fontFamilies
                  .map(
                    (f) => DropdownMenuItem(
                      value: f,
                      child: Text(f, style: TextStyle(fontFamily: f)),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Font size',
            child: DropdownButton<double>(
              value: _currentFontSize,
              underline: const SizedBox.shrink(),
              onChanged: _changeFontSize,
              items: _fontSizes
                  .map(
                    (s) => DropdownMenuItem(
                      value: s,
                      child: Text(s.toInt().toString()),
                    ),
                  )
                  .toList(),
            ),
          ),
          const VerticalDivider(indent: 8, endIndent: 8),
          Tooltip(
            message: 'Bold',
            child: IconButton(
              icon: const Icon(Icons.format_bold),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isFormatActive('bold')
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleStyle('bold'),
            ),
          ),
          Tooltip(
            message: 'Italic',
            child: IconButton(
              icon: const Icon(Icons.format_italic),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isFormatActive('italic')
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleStyle('italic'),
            ),
          ),
          Tooltip(
            message: 'Underline',
            child: IconButton(
              icon: const Icon(Icons.format_underline),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isFormatActive('underline')
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleStyle('underline'),
            ),
          ),
          Tooltip(
            message: 'Strikethrough',
            child: IconButton(
              icon: const Icon(Icons.format_strikethrough),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isFormatActive('strikethrough')
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleStyle('strikethrough'),
            ),
          ),
          const VerticalDivider(indent: 8, endIndent: 8),
          Tooltip(
            message: 'Align left',
            child: IconButton(
              icon: const Icon(Icons.format_align_left),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _alignment == TextAlign.left
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _changeAlignment(TextAlign.left),
            ),
          ),
          Tooltip(
            message: 'Align center',
            child: IconButton(
              icon: const Icon(Icons.format_align_center),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _alignment == TextAlign.center
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _changeAlignment(TextAlign.center),
            ),
          ),
          Tooltip(
            message: 'Align right',
            child: IconButton(
              icon: const Icon(Icons.format_align_right),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _alignment == TextAlign.right
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _changeAlignment(TextAlign.right),
            ),
          ),
          const VerticalDivider(indent: 8, endIndent: 8),
          Tooltip(
            message: 'Numbered list',
            child: IconButton(
              icon: const Icon(Icons.format_list_numbered),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isNumberedListActive
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleListStyle('numbered'),
            ),
          ),
          Tooltip(
            message: 'Bulleted list',
            child: IconButton(
              icon: const Icon(Icons.format_list_bulleted),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isBulletedListActive
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: () => _toggleListStyle('bullet'),
            ),
          ),
          Tooltip(
            message: 'Quote',
            child: IconButton(
              icon: const Icon(Icons.format_quote),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: _isQuoteActive
                  ? Theme.of(context).primaryColor
                  : Colors.black54,
              onPressed: _toggleQuoteBlock,
            ),
          ),
          Tooltip(
            message: 'Decrease indent',
            child: IconButton(
              icon: const Icon(Icons.format_indent_decrease),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: Colors.black54,
              onPressed: () => _changeIndent(increase: false),
            ),
          ),
          Tooltip(
            message: 'Increase indent',
            child: IconButton(
              icon: const Icon(Icons.format_indent_increase),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: Colors.black54,
              onPressed: () => _changeIndent(increase: true),
            ),
          ),
          Tooltip(
            message: 'Clear formatting',
            child: IconButton(
              icon: const Icon(Icons.format_clear),
              iconSize: iconSize,
              padding: padding,
              constraints: constraints,
              color: Colors.black54,
              onPressed: _clearFormatting,
            ),
          ),
        ],
      ),
    );
  }
}
