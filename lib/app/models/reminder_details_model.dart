// lib/app/models/reminder_details_model.dart

import 'dart:convert';

ReminderListResponse reminderListResponseFromJson(String str) => ReminderListResponse.fromJson(json.decode(str));

class ReminderListResponse {
    final int count;
    final List<ReminderDetailsModel> data;
    final String message;
    final String status;

    ReminderListResponse({
        required this.count,
        required this.data,
        required this.message,
        required this.status,
    });

    factory ReminderListResponse.fromJson(Map<String, dynamic> json) => ReminderListResponse(
        count: json["count"],
        data: List<ReminderDetailsModel>.from(json["data"].map((x) => ReminderDetailsModel.fromJson(x))),
        message: json["message"],
        status: json["status"],
    );
}

class ReminderDetailsModel {
    final int id;
    final String code;
    final String reminderType;
    final String? reminderTypeName;
    final String reminderForType;
    final String reminderForCode;
    final String? reminderForName;
    final String titleName;
    final String description;
    final DateTime fromDate;
    final DateTime toDate;
    final DateTime nextReminderDate;
    final String reminderTime;
    final int remindMeOn;
    final bool isCompleted;
    // --- ADD THESE THREE NEW FIELDS ---
    final bool isSmsNotify;
    final bool isEmailNotify;
    final bool isWebNotify;

    ReminderDetailsModel({
        required this.id,
        required this.code,
        required this.reminderType,
        this.reminderTypeName,
        required this.reminderForType,
        required this.reminderForCode,
        this.reminderForName,
        required this.titleName,
        required this.description,
        required this.fromDate,
        required this.toDate,
        required this.nextReminderDate,
        required this.reminderTime,
        required this.remindMeOn,
        required this.isCompleted,
        // --- ADD TO CONSTRUCTOR ---
        required this.isSmsNotify,
        required this.isEmailNotify,
        required this.isWebNotify,
    });

    factory ReminderDetailsModel.fromJson(Map<String, dynamic> json) => ReminderDetailsModel(
        id: json["id"] ?? 0,
        code: json["code"] ?? "",
        reminderType: json["reminder_type"] ?? "",
        reminderTypeName: json["reminder_type_name"],
        reminderForType: json["reminder_for_type"] ?? "",
        reminderForCode: json["reminder_for_code"] ?? "",
        reminderForName: json["reminder_for_name"],
        titleName: json["title_name"] ?? "",
        description: json["description"] ?? "",
        fromDate: DateTime.parse(json["from_date"]),
        toDate: DateTime.parse(json["to_date"]),
        nextReminderDate: DateTime.parse(json["next_reminder_date"]),
        reminderTime: json["reminder_time"] ?? "",
        remindMeOn: json["remind_me_on"] ?? 0,
        isCompleted: json["is_completed"] == 1 || json["is_completed"] == true,
        // --- READ FROM JSON ---
        // Provide a default of 'false' if the API doesn't send the value.
        isSmsNotify: json["is_sms_notify"] ?? false,
        isEmailNotify: json["is_email_notify"] ?? false,
        isWebNotify: json["is_web_notify"] ?? false,
    );
}












// // lib/app/models/reminder_details_model.dart

// import 'dart:convert';

// // Helper function to decode the main API response
// ReminderListResponse reminderListResponseFromJson(String str) => ReminderListResponse.fromJson(json.decode(str));

// // Main response class that contains the list of reminders
// class ReminderListResponse {
//     final int count;
//     final List<ReminderDetailsModel> data;
//     final String message;
//     final String status;

//     ReminderListResponse({
//         required this.count,
//         required this.data,
//         required this.message,
//         required this.status,
//     });

//     factory ReminderListResponse.fromJson(Map<String, dynamic> json) => ReminderListResponse(
//         count: json["count"],
//         data: List<ReminderDetailsModel>.from(json["data"].map((x) => ReminderDetailsModel.fromJson(x))),
//         message: json["message"],
//         status: json["status"],
//     );
// }

// // Class for a single, detailed reminder object from the API
// class ReminderDetailsModel {
//     final int id;
//     final String code;
//     final String reminderType;
//     final String reminderForType;
//     final String reminderForCode;
//     final String titleName;
//     final String description;
//     final DateTime fromDate;
//     final DateTime toDate;
//     final DateTime nextReminderDate;
//     final String reminderTime;
//     final int remindMeOn;
//     final bool isCompleted;

//     ReminderDetailsModel({
//         required this.id,
//         required this.code,
//         required this.reminderType,
//         required this.reminderForType,
//         required this.reminderForCode,
//         required this.titleName,
//         required this.description,
//         required this.fromDate,
//         required this.toDate,
//         required this.nextReminderDate,
//         required this.reminderTime,
//         required this.remindMeOn,
//         required this.isCompleted,
//     });

//     factory ReminderDetailsModel.fromJson(Map<String, dynamic> json) => ReminderDetailsModel(
//         id: json["id"],
//         code: json["code"],
//         reminderType: json["reminder_type"],
//         reminderForType: json["reminder_for_type"],
//         reminderForCode: json["reminder_for_code"],
//         titleName: json["title_name"],
//         description: json["description"],
//         // Safely parse date strings into DateTime objects
//         fromDate: DateTime.parse(json["from_date"]),
//         toDate: DateTime.parse(json["to_date"]),
//         nextReminderDate: DateTime.parse(json["next_reminder_date"]),
//         reminderTime: json["reminder_time"],
//         remindMeOn: json["remind_me_on"],
//         isCompleted: json["is_completed"],
//     );
// }