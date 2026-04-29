// lib/services/reminder_websocket_service.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import 'package:purta_i_net/services/token_validation_service.dart';

class ReminderWebSocketService {
  WebSocketChannel? _channel;
  String? _userCode;
  bool _isConnected = false;
  Timer? _keepAliveTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  bool _manuallyClosed = false;
  
  // Callback functions
  Function(ReminderDetailsModel)? onReminderReceived;
  Function()? onConnected;
  Function()? onDisconnected;
  Function(String)? onError;

  /// Connect to the reminder WebSocket
  Future<void> connect() async {
    try {
      // Check if user is logged in before attempting connection
      final isLoggedIn = await TokenValidationService().isLoggedIn();
      if (!isLoggedIn) {
        debugPrint('ℹ️ User not logged in, skipping WebSocket connection');
        return;
      }
      
      // Prevent parallel connects only if already connected
      if (_isConnected) {
        debugPrint('ℹ️ WebSocket already connected, skipping connect()');
        return;
      }
      _manuallyClosed = false;
      final tokenStorage = TokenStorage();
      final userCode = await tokenStorage.getUserId();
      final jwtToken = await tokenStorage.getJwtToken();
      final authKey = await tokenStorage.getAuthKey();
      
      if (userCode == null) {
        throw Exception('User ID not found. Please login again.');
      }
      
      _userCode = userCode;
      _isConnected = false; // Reset connection state
      
      // Reminder WebSocket URL format: wss://dev.mnserviceproviders.com/api/v2wss/?user_code=xxx
      String wsUrl = 'wss://$baseUrlWss/web-socket/reminders?user_code=$userCode';
      
      debugPrint('🔗 Connecting to reminder WebSocket: $wsUrl');
      debugPrint('🔑 JWT Token: ${jwtToken != null ? "Present" : "Missing"}');
      debugPrint('🔑 Auth Key: ${authKey != null ? "Present" : "Missing"}');
      
      try {
        _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
        
        // Listen for messages with proper error handling
        _channel!.stream.listen(
          _handleMessage,
          onError: (error) {
            debugPrint('WebSocket stream error: $error');
            _handleError(error);
          },
          onDone: _handleDisconnected,
          cancelOnError: false, // Don't cancel on error, let us handle it
        );
        
        // Wait a moment to check if connection is successful
        await Future.delayed(const Duration(milliseconds: 2000));
        
        // Only set connected if channel is still valid
        if (_channel != null) {
          _isConnected = true;
          // Cancel any pending reconnects
          _reconnectTimer?.cancel();
          _reconnectTimer = null;
          _reconnectAttempts = 0; // reset on success
          onConnected?.call();
          debugPrint('✅ WebSocket connected for userCode: $userCode');
          
          // Start keep-alive timer
          _startKeepAliveTimer();
          
          // Send a test message to verify connection
          try {
            final pingMessage = {
              "type": "ping",
              "user_code": userCode,
              "timestamp": DateTime.now().toIso8601String(),
            };
            _channel!.sink.add(jsonEncode(pingMessage));
            debugPrint('📤 Sent ping message to WebSocket server: ${jsonEncode(pingMessage)}');
          } catch (e) {
            debugPrint('❌ Failed to send ping message: $e');
          }
        } else {
          debugPrint('❌ WebSocket connection failed for userCode: $userCode');
          _handleError('Connection failed after timeout');
        }
        
      } catch (e) {
        debugPrint('❌ WebSocket connection failed: $e');
        _handleError('WebSocket connection failed: $e');
      }
      
    } catch (e) {
      debugPrint('❌ Failed to connect to reminder WebSocket: $e');
      _isConnected = false;
      onError?.call('Failed to connect: $e');
      // Don't rethrow to prevent blocking the login process
      _scheduleReconnect();
    }
  }

  /// Handle incoming WebSocket messages
  void _handleMessage(dynamic message) {
    try {
      debugPrint('Reminder WebSocket message received: $message');
      
      // Parse the JSON message
      final Map<String, dynamic> data = jsonDecode(message);
      
      // Handle the server's JSON format - prioritize the simple format from your HTML test
      final now = DateTime.now();
      final defaultDate = now.toIso8601String().split('.')[0] + 'Z';
      
      final Map<String, dynamic> reminderData = {
        'id': data['id'] ?? 0,
        'code': data['code'] ?? 'WS' + (data['id']?.toString() ?? '999'),
        'reminder_type': data['reminder_type'] ?? 'gBxcQk', // Default to Daily
        'reminder_type_name': data['reminder_type_name'] ?? 'Daily',
        'reminder_for_type': data['reminder_for_type'] ?? 'Axic9J',
        'reminder_for_code': data['userCode'] ?? data['reminder_for_code'] ?? _userCode ?? '',
        'reminder_for_name': data['reminder_for_name'] ?? 'User',
        'title_name': data['title'] ?? data['titleName'] ?? '',
        'description': data['body'] ?? data['description'] ?? '',
        'from_date': _extractDateString(data['fromDate']) ?? data['from_date'] ?? defaultDate,
        'to_date': _extractDateString(data['toDate']) ?? data['to_date'] ?? now.add(const Duration(days: 1)).toIso8601String().split('.')[0] + 'Z',
        'next_reminder_date': _extractDateString(data['nextDate']) ?? data['next_reminder_date'] ?? defaultDate,
        'reminder_time': _extractTimeString(data['reminderTime']) ?? data['reminder_time'] ?? '12:00 PM',
        'remind_me_on': data['remind_me_on'] ?? 0,
        'is_completed': data['is_completed'] ?? false,
        'is_onhold': data['is_onhold'] ?? false,
        'is_sms_notify': data['is_sms_notify'] ?? false,
        'is_email_notify': data['emailNotify'] ?? data['is_email_notify'] ?? true,
        'is_web_notify': data['is_web_notify'] ?? true,
        'is_make_private': data['is_make_private'] ?? false,
        'created_by': data['createdBy'] ?? data['created_by'] ?? 0,
        'updated_by': data['updated_by'] ?? 0,
        'created_at': data['created_at'] ?? defaultDate,
        'updated_at': data['updated_at'] ?? defaultDate,
      };
      
      debugPrint('Parsed reminder data: $reminderData');
      
      // Create ReminderDetailsModel from the parsed data
      final reminder = ReminderDetailsModel.fromJson(reminderData);
      
      debugPrint('New reminder received: ${reminder.titleName} - ${reminder.description}');
      
      // Call the callback
      onReminderReceived?.call(reminder);
      
    } catch (e) {
      debugPrint('Error parsing reminder message: $e');
      onError?.call('Error parsing message: $e');
    }
  }

  /// Handle WebSocket errors
  void _handleError(dynamic error) {
    debugPrint('❌ Reminder WebSocket error: $error');
    _isConnected = false;
    try { _channel?.sink.close(); } catch (_) {}
    _channel = null;
    
    String errorMessage = 'WebSocket connection failed';
    String errorStr = error.toString();
    
    if (errorStr.contains('ERR_CONNECTION_REFUSED')) {
      errorMessage = 'WebSocket server not running on port 40102. Please start your backend server.';
    } else if (errorStr.contains('Failed to connect') || errorStr.contains('WebSocketException')) {
      errorMessage = 'Unable to connect to WebSocket server. Please check if the server is running.';
    } else if (errorStr.contains('WebSocketChannelException')) {
      errorMessage = 'WebSocket connection failed. Server may be unavailable.';
    } else if (errorStr.contains('401') || errorStr.contains('Unauthorized') || errorStr.contains('Invalid token')) {
      // Handle authentication errors specifically
      errorMessage = 'Authentication failed. Redirecting to login page.';
      debugPrint('❌ WebSocket authentication error detected, triggering logout');
      _handleAuthError();
    }
    
    // Call error callback safely
    try {
      onError?.call(errorMessage);
    } catch (e) {
      debugPrint('Error calling onError callback: $e');
    }
    _scheduleReconnect();
  }
  
  /// Handle authentication errors by triggering logout
  Future<void> _handleAuthError() async {
    try {
      // Mark as manually closed to prevent reconnect attempts
      _manuallyClosed = true;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      
      // The main app should handle the actual logout and redirect
      debugPrint('❌ WebSocket authentication error - app should redirect to login');
    } catch (e) {
      debugPrint('❌ Error handling authentication error: $e');
    }
  }

  /// Handle WebSocket disconnection
  void _handleDisconnected() {
    debugPrint('❌ Reminder WebSocket disconnected');
    debugPrint('❌ Disconnection reason: Connection closed by server or network issue');
    _isConnected = false;
    try { _channel?.sink.close(); } catch (_) {}
    _channel = null;
    onDisconnected?.call();
    
    // Check if disconnection is due to authentication issues
    _checkAuthAndRedirectIfInvalid();
    
    // Auto-reconnect unless manually closed
    if (!_manuallyClosed) {
      _scheduleReconnect();
    }
  }
  
  /// Check if disconnection is due to authentication issues and redirect if needed
  Future<void> _checkAuthAndRedirectIfInvalid() async {
    try {
      // Check if user is still logged in
      final isLoggedIn = await TokenValidationService().isLoggedIn();
      if (!isLoggedIn) {
        debugPrint('❌ WebSocket disconnected due to invalid authentication, tokens have expired');
        // Don't try to reconnect, let the main app handle logout
        _manuallyClosed = true;
        _reconnectTimer?.cancel();
        _reconnectTimer = null;
      }
    } catch (e) {
      debugPrint('❌ Error checking authentication status after WebSocket disconnection: $e');
    }
  }

  /// Start keep-alive timer to prevent connection timeout
  void _startKeepAliveTimer() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_isConnected && _channel != null && _userCode != null) {
        try {
          final keepAliveMessage = {
            "type": "keepalive",
            "user_code": _userCode,
            "timestamp": DateTime.now().toIso8601String(),
          };
          _channel!.sink.add(jsonEncode(keepAliveMessage));
          debugPrint('💓 Sent keep-alive message: ${jsonEncode(keepAliveMessage)}');
        } catch (e) {
          debugPrint('❌ Failed to send keep-alive message: $e');
          timer.cancel();
          _handleError('Keep-alive failed: $e');
        }
      } else {
        timer.cancel();
      }
    });
  }

  /// Stop keep-alive timer
  void _stopKeepAliveTimer() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
  }

  /// Disconnect from the WebSocket
  void disconnect() {
    _manuallyClosed = true;
    _stopKeepAliveTimer();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempts = 0;
    if (_channel != null) {
      _channel!.sink.close();
      _channel = null;
      _isConnected = false;
      debugPrint('Reminder WebSocket disconnected manually');
    }
  }

  /// Check if WebSocket is connected
  bool get isConnected => _isConnected;

  /// Get the current user code
  String? get userCode => _userCode;

  // Reconnect with exponential backoff (2s, 4s, 8s, max 30s)
  void _scheduleReconnect() {
    if (_manuallyClosed) return;
    if (_isConnected) return;
    _reconnectTimer?.cancel();
    _reconnectAttempts = (_reconnectAttempts + 1).clamp(1, 1000);
    final delaySeconds = [2, 4, 8, 15, 30][
      _reconnectAttempts < 3 ? _reconnectAttempts - 1 : (_reconnectAttempts < 5 ? 2 : 4)
    ];
    debugPrint('🔄 Scheduling reconnect in ${delaySeconds}s (attempt: $_reconnectAttempts)');
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () async {
      // Before reconnecting, ensure user is still logged in. Only userId is strictly required
      try {
        final tokenStorage = TokenStorage();
        final userCode = await tokenStorage.getUserId();
        if (userCode == null) {
          debugPrint('🛑 Reconnect aborted: tokens missing (likely logged out).');
          _reconnectTimer?.cancel();
          _reconnectTimer = null;
          
          // Trigger logout if we have a context
          // The main app should handle this, but we can notify
          try {
            final isLoggedIn = await TokenValidationService().isLoggedIn();
            if (!isLoggedIn) {
              debugPrint('❌ Tokens missing, authentication likely expired');
            }
          } catch (e) {
            debugPrint('❌ Error checking authentication status: $e');
          }
          
          return;
        }
      } catch (e) {
        debugPrint('🛑 Reconnect token check failed: $e');
        return;
      }

      // Close any existing channel before reconnect
      try { _channel?.sink.close(); } catch (_) {}
      _channel = null;
      _isConnected = false;
      await connect();
    });
  }

  /// Helper method to extract date string from nested object format
  String? _extractDateString(dynamic dateValue) {
    if (dateValue == null) return null;
    
    if (dateValue is String) {
      return dateValue;
    } else if (dateValue is Map<String, dynamic>) {
      return dateValue['String'] as String?;
    }
    
    return null;
  }

  /// Helper method to extract time string from nested object format
  String? _extractTimeString(dynamic timeValue) {
    if (timeValue == null) return null;
    
    if (timeValue is String) {
      return timeValue;
    } else if (timeValue is Map<String, dynamic>) {
      return timeValue['String'] as String?;
    }
    
    return null;
  }

  /// Test method to simulate receiving a reminder message (for testing notifications)
  void simulateReminderMessage() {
    // Only allow simulation when connected to reflect real behavior
    if (!_isConnected || _userCode == null) {
      final reason = !_isConnected
          ? 'Cannot simulate: WebSocket is disconnected.'
          : 'Cannot simulate: userCode is not available.';
      debugPrint('🧪 $reason');
      onError?.call(reason);
      return;
    }

    final now = DateTime.now();
    final testMessage = {
      'id': 999,
      'title': 'Test WebSocket Notification',
      'body': 'This is a test reminder message from WebSocket',
      'userCode': _userCode,
      'nextDate': now.add(const Duration(minutes: 5)).toIso8601String().split('.')[0] + 'Z',
    };

    debugPrint('🧪 Simulating WebSocket reminder message: $testMessage');
    _handleMessage(jsonEncode(testMessage));
  }

  /// Dispose resources
  void dispose() {
    _stopKeepAliveTimer();
    disconnect();
    onReminderReceived = null;
    onConnected = null;
    onDisconnected = null;
    onError = null;
  }
}
