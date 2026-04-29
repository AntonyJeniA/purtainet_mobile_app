// lib/app/models/user_list_model.dart

import 'dart:convert';

UserListResponse userListResponseFromJson(String str) => UserListResponse.fromJson(json.decode(str));

class UserListResponse {
    final int count;
    final List<ReminderUser> data;
    final String message;

    UserListResponse({
        required this.count,
        required this.data,
        required this.message,
    });

    factory UserListResponse.fromJson(Map<String, dynamic> json) => UserListResponse(
        count: json["count"],
        data: List<ReminderUser>.from(json["data"].map((x) => ReminderUser.fromJson(x))),
        message: json["message"],
    );
}

class ReminderUser {
    final String userId;
    final String userName;

    ReminderUser({
        required this.userId,
        required this.userName,
    });

    // This factory is the key to fixing the payload.
    // It ensures user_id is always converted to a String.
    factory ReminderUser.fromJson(Map<String, dynamic> json) => ReminderUser(
        userId: json["user_id"].toString(), // <-- THE CRITICAL FIX IS HERE
        userName: json["user_name"],
    );

    @override
    bool operator ==(Object other) =>
        identical(this, other) ||
        other is ReminderUser &&
            runtimeType == other.runtimeType &&
            userId == other.userId;

    @override
    int get hashCode => userId.hashCode;
}