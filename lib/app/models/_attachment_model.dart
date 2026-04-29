// lib/app/models/_attachment_model.dart

class Attachment {
  final String filename;
  final String mimeType;
  final String content; // Base64 content

  Attachment({
    required this.filename,
    required this.mimeType,
    required this.content,
  });

  factory Attachment.fromJson(Map<String, dynamic> json) {
    return Attachment(
      filename: json['filename'] ?? 'unknown_file',
      mimeType: json['mime_type'] ?? 'application/octet-stream',
      content: json['content'] ?? '',
    );
  }
}
