// lib/app/models/_email_model.dart

import 'dart:convert';
import 'dart:typed_data';

// This model is for the list of emails (e.g., in the inbox)
class EmailModel {
  final String id;
  bool isStarred;
  bool hasRead;
  final String from;
  final String subject;
  final String body;
  final DateTime timestamp;
  final String sender;

  EmailModel({
    required this.id,
    this.isStarred = false,
    this.hasRead = false,
    required this.from,
    required this.subject,
    required this.sender,
    required this.body,
    required this.timestamp,
  });

  factory EmailModel.fromJson(Map<String, dynamic> json) {
    return EmailModel(
      id: json['uid'].toString(),
      from: json['from'] ?? 'Unknown Sender',
      subject: json['subject'] ?? 'No Subject',
      sender: json['sender'] ?? json['from'] ?? 'Unknown Sender',
      body: json['body'] ?? '',
      timestamp: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      hasRead: false,
      isStarred: false,
    );
  }
}

// --- NEW MODELS FOR EMAIL DETAIL VIEW ---

// This class holds the decoded attachment data
class Attachment {
  final String filename;
  final String mimeType;
  final Uint8List fileBytes; // This will hold the decoded binary data

  Attachment({
    required this.filename,
    required this.mimeType,
    required this.fileBytes,
  });

  // A factory constructor to create an Attachment from the JSON response
  factory Attachment.fromJson(Map<String, dynamic> json) {
    // This is the key part: it decodes the Base64 string from 'filecontent'
    String base64String = json['filecontent'] ?? '';
    Uint8List decodedBytes = base64Decode(base64String);

    return Attachment(
      filename: json['filename'] ?? 'unknown_file',
      mimeType: json['mime_type'] ?? 'application/octet-stream',
      fileBytes: decodedBytes,
    );
  }
}

// This class holds the entire email body content, including attachments
class EmailContent {
  final String from;
  final String date;
  final String subject;
  final String body;
  final List<Attachment> attachments;

  EmailContent({
    required this.from,
    required this.date,
    required this.subject,
    required this.body,
    required this.attachments,
  });

// <<< FIX IS HERE: It now parses the top-level JSON object directly >>>
  factory EmailContent.fromJson(Map<String, dynamic> json) {
    // It parses the list of attachments from the JSON
    var attachmentsList = json['attachments'] as List? ?? [];
    List<Attachment> parsedAttachments = attachmentsList
        .map((i) => Attachment.fromJson(i as Map<String, dynamic>))
        .toList();

    return EmailContent(
      from: json['from'] ?? 'Unknown Sender',
      date: json['date'] ?? '',
      subject: json['subject'] ?? 'No Subject',
      body: json['body'] ?? '',
      attachments: parsedAttachments,
    );
  }
}

// The old hard-coded emailList is correctly removed from this file.
// <<< CHANGE 3: REMOVED THE OLD HARD-CODED DUMMY LIST >>>
// The `final emailList = <EmailModel>[...];` block has been deleted.

// First code
// class EmailModel {
//   bool isStarred;
//   bool hasRead;
//   final String sender;
//   final String subject;
//   final String body;
//   final DateTime timestamp;

//   EmailModel({
//     this.isStarred = false,
//     this.hasRead = false,
//     required this.sender,
//     required this.subject,
//     required this.body,
//     required this.timestamp,
//   });
// }

// final emailList = <EmailModel>[
//   EmailModel(
//     sender: "Albert Flores Store",
//     subject: "Whimsical Wedding Graphics to Design Your",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime.now().subtract(const Duration(hours: 2, minutes: 10)),
//   ),
//   EmailModel(
//     sender: "Albert Flores Store",
//     subject: "Graphics Design ",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime.now().subtract(const Duration(hours: 2, minutes: 30)),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "lorem ipsum Email subject ",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 12, 12, 20),
//     hasRead: true,
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 10, 12, 36),
//     isStarred: true,
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 07, 12, 36),
//     isStarred: true,
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 07, 12, 36),
//     hasRead: true,
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 06, 12, 36),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 06, 12, 36),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 05, 12, 36),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 04, 12, 36),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 04, 12, 36),
//   ),
//   EmailModel(
//     sender: "Jane Cooper Store",
//     subject: "Email subject lorem ipsum",
//     body: "Lorem Ipsum is simply dummy text of the printing and",
//     timestamp: DateTime(2025, 07, 03, 12, 36),
//   ),
// ];
