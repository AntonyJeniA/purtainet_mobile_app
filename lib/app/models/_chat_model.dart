// lib/app/models/_chat_model.dart

import 'dart:convert';
import 'dart:io';

// An enum to represent the status of a message
enum MessageStatus { pending, sent, delivered, read, failed }

// ===================================================================
// LIVE CHAT MODEL (This model is correct)
// ===================================================================
LiveChatModel liveChatModelFromJson(String str) =>
    LiveChatModel.fromJson(json.decode(str));

class LiveChatModel {
  final String id;
  final String chatId;
  final String senderId;
  final String recipientId;
  final String messageType;
  final String content;
  final DateTime timestamp;
  final bool isDelivered;
  final bool isRead;
  MessageStatus status;

  LiveChatModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.recipientId,
    required this.messageType,
    required this.content,
    required this.timestamp,
    required this.isDelivered,
    required this.isRead,
    this.status = MessageStatus.pending,
  });

  bool isSentByMe(String myUserId) => senderId == myUserId;

  factory LiveChatModel.fromJson(Map<String, dynamic> json) {
    MessageStatus getStatusFromJson(Map<String, dynamic> jsonData) {
      bool read = jsonData["IsRead"] ?? jsonData["is_read"] ?? false;
      bool delivered = jsonData["Delivered"] ?? jsonData["delivered"] ?? false;
      if (read) return MessageStatus.read;
      if (delivered) return MessageStatus.delivered;
      return MessageStatus.sent;
    }

    return LiveChatModel(
      id: (json["ID"] ?? json["id"])?.toString() ?? "",
      chatId: (json["ChatID"] ?? json["chat_id"])?.toString() ?? "",
      senderId:
          (json["SenderID"] ?? json["sender_id"] ?? json["from"])?.toString() ??
              "",
      recipientId: (json["RecipientID"] ??
                  json["receiver_id"] ??
                  (json['to'] is List ? json['to'][0] : json['to']))
              ?.toString() ??
          "",
      messageType: (json["MessageType"] ?? json["type"])?.toString() ?? "text",
      content: (json["Content"] ?? json["content"])?.toString() ?? "",
      timestamp: (json["Timestamp"] != null && json["Timestamp"].isNotEmpty)
          ? DateTime.parse(json["Timestamp"])
          : (json["timestamp"] != null && json["timestamp"].isNotEmpty)
              ? DateTime.parse(json["timestamp"])
              : DateTime.now(),
      isDelivered: json["Delivered"] ?? json["delivered"] ?? false,
      isRead: json["IsRead"] ?? json["is_read"] ?? false,
      status: getStatusFromJson(json),
    );
  }
}

// ===================================================================
// USER/CONVERSATION MODEL (MODIFIED TO SUPPORT GROUPS)
// ===================================================================
class UserModel {
  final String id;
  String? influencerImage;
  String influencerName;
  bool isGroup;
  bool isPublic;
  final String? email;
  final String? phoneNumber;
  final String? companyName;
  int unreadCount;
  String lastMessage;
  DateTime lastMessageTimestamp;

  UserModel({
    required this.id,
    this.influencerImage,
    required this.influencerName,
    this.isGroup = false,
    this.isPublic = false,
    this.email,
    this.phoneNumber,
    this.companyName,
    this.unreadCount = 0,
    this.lastMessage = 'Tap to start a conversation...',
    DateTime? lastMessageTimestamp,
  }) : this.lastMessageTimestamp =
            lastMessageTimestamp ?? DateTime.fromMillisecondsSinceEpoch(0);

  // MODIFIED: This factory can now create a UserModel from either a user or a group
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Check for a key that only groups have, like "group_id" or "GroupID" from your logs
    bool isGroup = json.containsKey('group_id') || json.containsKey('GroupID');

    if (isGroup) {
      // It's a group
      return UserModel(
        id: (json['group_id'] ?? json['GroupID'])?.toString() ?? '',
        influencerName: json['name'] ?? json['Name'] ?? 'Unnamed Group',
        isGroup: true,
      );
    } else {
      // It's a regular user
      return UserModel(
        id: json['user_id']?.toString() ?? '',
        influencerName:
            '${json['first_name'] ?? ''} ${json['last_name'] ?? ''}'.trim(),
        email: json['email'],
        influencerImage: null, // Using TextAvatars
      );
    }
  }
}

// --- The rest of the file remains unchanged ---
const (
  String,
  String,
  String,
  String,
  String,
  String,
  String,
  String,
  String,
  String
) _userProfile = (
  'assets/images/static_images/avatars/person_images/person_image_01.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_02.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_03.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_04.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_05.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_06.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_07.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_08.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_09.jpeg',
  'assets/images/static_images/avatars/person_images/person_image_10.jpeg'
);

class MaanDemoGig {
  static List<UserModel> usersList = [];
}

class DemoChat {
  static List<ChatModel> chatList = [];
}

class ChatModel {
  final File? file;
  final String? text;
  final DateTime date;
  final bool isSentByMe;
  final String? senderImage;
  ChatModel(
      {this.file,
      this.text,
      required this.date,
      required this.isSentByMe,
      this.senderImage});
}

class TaskUpdateModel {
  final String personName;
  final String updateTitle;
  final String category;
  final String timeAgo;
  final TaskStatus status;
  final TaskDetailsModel details;
  TaskUpdateModel(
      {required this.personName,
      required this.updateTitle,
      required this.category,
      required this.timeAgo,
      required this.status,
      required this.details});
}

class TaskDetailsModel {
  final String taskName;
  final String estimatedTime;
  final String startDate;
  final String endDate;
  final String createdBy;
  final String companyName;
  final String contactName;
  final String contactNo;
  final String contactMail;
  final List<TaskRemarkModel> remarks;
  TaskDetailsModel(
      {required this.taskName,
      required this.estimatedTime,
      required this.startDate,
      required this.endDate,
      required this.createdBy,
      required this.companyName,
      required this.contactName,
      required this.contactNo,
      required this.contactMail,
      required this.remarks});
}

class TaskRemarkModel {
  final String fromToTime;
  final String remarks;
  final String personName;
  TaskRemarkModel(
      {required this.fromToTime,
      required this.remarks,
      required this.personName});
}

enum TaskStatus { completed, notStarted, onGoing }

class SampleTaskData {
  static final TaskDetailsModel _mainTaskDetails = TaskDetailsModel(
      taskName: "Task",
      estimatedTime: "1 Hr",
      startDate: "12-Aug-2025",
      endDate: "12-Aug-2025",
      createdBy: "Jeni",
      companyName: "M N Service Providers",
      contactName: "Mr. Irudaya Raj John Y",
      contactNo: "9886027477",
      contactMail: "john@mnsp.co.in",
      remarks: []);
  static final List<TaskUpdateModel> taskUpdates = [
    TaskUpdateModel(
        personName: "Jeni",
        updateTitle: "Done setup",
        category: "Work / Completed",
        timeAgo: "1 day ago",
        status: TaskStatus.completed,
        details: _mainTaskDetails),
    TaskUpdateModel(
        personName: "Priya",
        updateTitle: "Started",
        category: "Work / Not Started",
        timeAgo: "1 day ago",
        status: TaskStatus.notStarted,
        details: _mainTaskDetails)
  ];
}
