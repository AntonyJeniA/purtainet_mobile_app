// lib/app/models/reminder_type_model.dart

import 'dart:convert';

// Helper function to decode the main API response
ReminderTypeResponse reminderTypeResponseFromJson(String str) => ReminderTypeResponse.fromJson(json.decode(str));

// Main response class
class ReminderTypeResponse {
    final int count;
    final List<ReminderType> data;

    ReminderTypeResponse({
        required this.count,
        required this.data,
    });

    factory ReminderTypeResponse.fromJson(Map<String, dynamic> json) => ReminderTypeResponse(
        count: json["count"],
        data: List<ReminderType>.from(json["data"].map((x) => ReminderType.fromJson(x))),
    );
}

// Class for a single reminder type object
class ReminderType {
    final int id;
    final String code;
    final String name;
    final int tDays;

    ReminderType({
        required this.id,
        required this.code,
        required this.name,
        required this.tDays,
    });

    factory ReminderType.fromJson(Map<String, dynamic> json) => ReminderType(
        id: json["id"] ?? 0,
        code: json["code"] ?? "",
        name: json["name"] ?? "",
        tDays: json["t_days"] ?? 0,
    );
}