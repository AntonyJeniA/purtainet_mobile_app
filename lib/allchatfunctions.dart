// lib/allchatfunctions.dart

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/endpoint.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/auth_interceptor.dart';
import 'package:purta_i_net/app/models/_chat_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  final Dio _dio = Dio();
  bool _isInterceptorAdded = false;

  factory ChatService() => _instance;

  ChatService._internal() {
    _dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      error: true,
      logPrint: (obj) => debugPrint(obj.toString()),
    ));
    // Note: AuthInterceptor is added in setContext method
  }

  // Method to set context for the interceptor when needed
  void setContext(BuildContext context) {
    // Only add interceptor once
    if (!_isInterceptorAdded) {
      _dio.interceptors.add(AuthInterceptor(context: context));
      _isInterceptorAdded = true;
      debugPrint('ChatService: Added AuthInterceptor');
    }
  }

  // MODIFIED: This function now fetches BOTH users and groups and combines them.
  Future<List<UserModel>> getConversations() async {
    try {
      final List<UserModel> users = await _getAllUsers();
      final List<UserModel> groups = await getGroups();
      return [...users, ...groups]; // Combine them into one list
    } catch (e) {
      debugPrint("Error getting combined conversations: $e");
      // Return an empty list or rethrow the error as needed
      return [];
    }
  }

  Future<List<UserModel>> _getAllUsers() async {
    final String url = '$baseUrlUsers$getAllUsersApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) {
      throw Exception('Authentication tokens are missing.');
    }
    try {
      final response = await _dio.get(url,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json',
          }));
      if (response.statusCode == 200) {
        final List<dynamic> userData = response.data['data'] ?? [];
        return userData.map((json) => UserModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load users');
      }
    } on DioException catch (e) {
      throw Exception('Network error while fetching users: ${e.message}');
    }
  }

  Future<List<UserModel>> getGroups() async {
    final String url = '$baseUrl$getGroupsApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null) return [];

    try {
      final response = await _dio.get(url,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey'
          }));
      if (response.statusCode == 200 && response.data['status'] == true) {
        final List<dynamic> groupsData = response.data['groups'] ?? [];
        return groupsData.map((json) => UserModel.fromJson(json)).toList();
      } else {
        return [];
      }
    } on DioException catch (e) {
      debugPrint("❌ Error fetching groups: ${e.message}");
      return [];
    }
  }

  Future<void> sendGroupMessage(
      {required String messageText, required String groupId}) async {
    final String url = '$baseUrl$sendGroupMessageApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens missing.');

    final Map<String, dynamic> payload = {
      "group_id": groupId,
      "content": messageText,
      "type": "text"
    };

    try {
      final response = await _dio.post(url,
          data: payload,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json'
          }));
      if (response.statusCode != 200 || response.data['status'] != true) {
        throw Exception('Server failed to send group message');
      }
    } on DioException catch (e) {
      throw Exception('Network error sending group message: ${e.message}');
    }
  }

  Future<List<LiveChatModel>> getGroupMessages(String groupId) async {
    final String url = '$baseUrl$getGroupMessagesHistoryApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();

    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens missing.');


    try {
      final response = await _dio.get(url,
          queryParameters: {'group_id': groupId},
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey'
          }));
      if (response.statusCode == 200) {
        final List<dynamic> messageData = response.data['messages'] ?? [];
        return messageData.map((json) => LiveChatModel.fromJson(json)).toList();
      } else {
        throw Exception('Failed to load group messages');
      }
    } on DioException catch (e) {
      throw Exception('Network error fetching group messages: ${e.message}');
    }
  }

  Future<String?> createGroup(
      {required String groupName, required List<String> memberIds}) async {
    final String url = '$baseUrl$createGroupApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();
    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens are missing.');
    final Map<String, dynamic> payload = {
      "name": groupName,
      "member_ids": memberIds,
    };
    try {
      final response = await _dio.post(url,
          data: payload,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json'
          }));
      if (response.statusCode == 201 && response.data['status'] == true) {
        return response.data['group_id'];
      } else {
        throw Exception(
            'Server failed to create group: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      throw Exception('Network error while creating group: ${e.message}');
    }
  }

  Future<WebSocketChannel> connectToChat() async {
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();
    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens not found.');
    try {
      final String finalUrl =
          "wss://$baseUrlWss/$getWssConnectionApi?jwt=$jwtToken&project_auth=$projectAuthKey";
      final channel = WebSocketChannel.connect(Uri.parse(finalUrl));
      return channel;
    } catch (e) {
      throw Exception('Failed to connect to chat service: $e');
    }
  }

  Future<String> sendMessage(
      {required String messageText, required String receiverId}) async {
    final String url = '$baseUrl$sendMessageApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();
    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens missing.');
    final Map<String, dynamic> payload = {
      "to": [receiverId],
      "type": "text",
      "content": messageText
    };
    try {
      final response = await _dio.post(url,
          data: payload,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json'
          }));
      if (response.statusCode == 200 && response.data['status'] == true) {
        if (response.data['results'] != null &&
            response.data['results'].isNotEmpty) {
          return response.data['results'][0]['status'] ?? 'offline';
        }
        return 'sent';
      } else {
        throw Exception(
            'Server failed to send message: ${response.data['message'] ?? 'Unknown error'}');
      }
    } on DioException catch (e) {
      throw Exception('Network error while sending message: ${e.message}');
    }
  }

  Future<List<LiveChatModel>> getMessages(String peerId) async {
    final String url = '$baseUrl$getMessagesApi';
    final tokenStorage = TokenStorage();
    final jwtToken = await tokenStorage.getJwtToken();
    final projectAuthKey = await tokenStorage.getAuthKey();
    if (jwtToken == null || projectAuthKey == null)
      throw Exception('Auth tokens missing.');
    try {
      final response = await _dio.get(url,
          queryParameters: {'peer': peerId},
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey',
            'Content-Type': 'application/json'
          }));
      if (response.statusCode == 200) {
        final List<dynamic> messageData = response.data['messages'] ?? [];
        return messageData.map((json) => LiveChatModel.fromJson(json)).toList();
      } else {
        throw Exception(
            'Failed to load messages: Server returned status code ${response.statusCode}');
      }
    } on DioException catch (e) {
      final errorData = e.response?.data ?? e.message;
      throw Exception('Network error while fetching messages: $errorData');
    }
  }
}
