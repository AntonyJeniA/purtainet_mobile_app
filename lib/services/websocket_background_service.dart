// lib/services/websocket_background_service.dart

import 'dart:async';
import 'dart:ui';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/notification_service.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';

class WebSocketBackgroundService {
  static final WebSocketBackgroundService _instance = WebSocketBackgroundService._internal();
  factory WebSocketBackgroundService() => _instance;
  WebSocketBackgroundService._internal();

  static WebSocketChannel? _channel;
  static Timer? _heartbeatTimer;
  static Timer? _reconnectTimer;
  static bool _isConnected = false;
  static int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 5;

  /// Initialize the background service
  static Future<void> initialize() async {
    // Only run on mobile platforms
    if (kIsWeb) return;

    try {
      final service = FlutterBackgroundService();
      
      // Check if service is already configured by trying to configure it
      // The configure method will not reconfigure if already configured
      await service.configure(
        androidConfiguration: AndroidConfiguration(
          onStart: onStart,
          autoStart: true,
          isForegroundMode: true,
          notificationChannelId: 'websocket_service_silent',
          initialNotificationTitle: 'Connected',
          initialNotificationContent: 'Listening for reminders',
          foregroundServiceNotificationId: 888,
          // Make notification silent and low priority
          autoStartOnBoot: true,
        ),
        iosConfiguration: IosConfiguration(
          autoStart: false,
          onForeground: onStart,
          onBackground: onIosBackground,
        ),
      );
      debugPrint('✅ WebSocket background service configured successfully');
    } catch (e) {
      debugPrint('❌ Error configuring WebSocket background service: $e');
    }
  }

  /// Start the background service
  static Future<void> start() async {
    if (kIsWeb) return;
    
    try {
      final service = FlutterBackgroundService();
      var isRunning = await service.isRunning();
      if (!isRunning) {
        // Add additional error handling and timeout
        await service.startService().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            debugPrint('⚠️ WebSocket background service start timed out');
            return Future.value(); // Return a completed future
          },
        );
        debugPrint('✅ WebSocket background service started');
      } else {
        debugPrint('ℹ️ WebSocket background service already running');
      }
    } catch (e) {
      debugPrint('❌ Error starting WebSocket background service: $e');
    }
  }

  /// Stop the background service
  static Future<void> stop() async {
    if (kIsWeb) return;
    
    try {
      _disconnect();
      final service = FlutterBackgroundService();
      var isRunning = await service.isRunning();
      if (isRunning) {
        service.invoke('stopService');
        debugPrint('🛑 WebSocket background service stopped');
      }
    } catch (e) {
      debugPrint('❌ Error stopping WebSocket background service: $e');
    }
  }

  /// Disconnect WebSocket
  static void _disconnect() {
    try {
      _heartbeatTimer?.cancel();
      _reconnectTimer?.cancel();
      _channel?.sink.close(status.goingAway);
      _isConnected = false;
      _reconnectAttempts = 0;
      debugPrint('🔌 WebSocket background service disconnected');
    } catch (e) {
      debugPrint('❌ Error disconnecting WebSocket: $e');
    }
  }

  /// Background service entry point
  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    try {
      DartPluginRegistrant.ensureInitialized();
      debugPrint('✅ WebSocket background service DartPluginRegistrant initialized');
    } catch (e) {
      debugPrint('❌ Error initializing DartPluginRegistrant: $e');
      return;
    }

    try {
      if (service is AndroidServiceInstance) {
        service.on('setAsForeground').listen((event) {
          service.setAsForegroundService();
        });

        service.on('setAsBackground').listen((event) {
          service.setAsBackgroundService();
        });
      }

      service.on('stopService').listen((event) {
        _disconnect();
        service.stopSelf();
      });

      // Connect to WebSocket and keep connection alive
      await _connectToWebSocket();
      
      // Keep the service alive with periodic updates (but don't update notification frequently)
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(minutes: 1), (timer) async {
        try {
          if (service is AndroidServiceInstance) {
            if (await service.isForegroundService()) {
              // Update notification less frequently to reduce battery usage
              service.setForegroundNotificationInfo(
                title: "Connected",
                content: "Listening for reminders",
              );
            }
          }

          debugPrint('💓 WebSocket background service heartbeat');
          
          // Reconnect if needed
          if (!_isConnected) {
            await _connectToWebSocket();
          }
        } catch (e) {
          debugPrint('❌ Error in WebSocket background service heartbeat: $e');
          // Schedule a reconnect attempt
          _scheduleReconnect();
        }
      });
      debugPrint('✅ WebSocket background service started successfully');
    } catch (e) {
      debugPrint('❌ Error in WebSocket background service onStart: $e');
      // Schedule a reconnect attempt
      _scheduleReconnect();
    }
  }
  
  /// Schedule a reconnect attempt with exponential backoff
  static void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    if (_reconnectAttempts < _maxReconnectAttempts) {
      _reconnectAttempts++;
      final delay = Duration(seconds: (2 ^ _reconnectAttempts).toInt());
      _reconnectTimer = Timer(delay, _connectToWebSocket);
      debugPrint('⏰ Scheduled reconnect attempt #$_reconnectAttempts in ${delay.inSeconds} seconds');
    } else {
      debugPrint('❌ Max reconnect attempts reached. Giving up.');
    }
  }
  
  /// Connect to WebSocket in background
  @pragma('vm:entry-point')
  static Future<void> _connectToWebSocket() async {
    try {
      // Close existing connection if any
      _disconnect();
      
      // Import here to avoid issues with background service
      final tokenStorage = TokenStorage();
      final userCode = await tokenStorage.getUserId();
      final jwtToken = await tokenStorage.getJwtToken();
      final authKey = await tokenStorage.getAuthKey();
      
      if (userCode == null) {
        debugPrint('⚠️ Background service: User not logged in');
        _scheduleReconnect();
        return;
      }
      
      debugPrint('🔗 Background service: Attempting to connect WebSocket for user: $userCode');
      
      // Connect to WebSocket
      String wsUrl = '$reminderWebSocketUrl?user_code=$userCode';
      if (jwtToken != null) {
        wsUrl += '&jwt_token=$jwtToken';
      }
      if (authKey != null) {
        wsUrl += '&auth_key=$authKey';
      }
      
      debugPrint('🔗 Background service: Connecting to WebSocket: $wsUrl');
      
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _isConnected = true;
      _reconnectAttempts = 0; // Reset reconnect attempts on successful connection
      
      // Listen for messages
      _channel!.stream.listen(
        (message) async {
          debugPrint('📨 Background service: Message received: $message');
          
          try {
            final Map<String, dynamic> data = jsonDecode(message);
            
            // Parse reminder data
            final now = DateTime.now();
            final defaultDate = now.toIso8601String().split('.')[0] + 'Z';
            
            final Map<String, dynamic> reminderData = {
              'id': data['id'] ?? 0,
              'code': data['code'] ?? 'WS${data['id'] ?? '999'}',
              'reminder_type': data['reminder_type'] ?? 'gBxcQk',
              'reminder_type_name': data['reminder_type_name'] ?? 'Daily',
              'reminder_for_type': data['reminder_for_type'] ?? 'Axic9J',
              'reminder_for_code': data['userCode'] ?? data['reminder_for_code'] ?? userCode,
              'reminder_for_name': data['reminder_for_name'] ?? 'User',
              'title_name': data['title'] ?? data['titleName'] ?? '',
              'description': data['body'] ?? data['description'] ?? '',
              'from_date': data['from_date'] ?? defaultDate,
              'to_date': data['to_date'] ?? now.add(const Duration(days: 1)).toIso8601String().split('.')[0] + 'Z',
              'next_reminder_date': data['next_reminder_date'] ?? defaultDate,
              'reminder_time': data['reminder_time'] ?? '12:00 PM',
              'remind_me_on': data['remind_me_on'] ?? 0,
              'is_completed': data['is_completed'] ?? false,
              'is_onhold': data['is_onhold'] ?? false,
              'is_sms_notify': data['is_sms_notify'] ?? false,
              'is_email_notify': data['is_email_notify'] ?? true,
              'is_web_notify': data['is_web_notify'] ?? true,
              'is_make_private': data['is_make_private'] ?? false,
              'created_by': data['created_by'] ?? 0,
              'updated_by': data['updated_by'] ?? 0,
              'created_at': data['created_at'] ?? defaultDate,
              'updated_at': data['updated_at'] ?? defaultDate,
            };
            
            final reminder = ReminderDetailsModel.fromJson(reminderData);
            
            debugPrint('🔔 Background service: Showing notification for: ${reminder.titleName}');
            
            // Show system notification
            await NotificationService().showInstantNotification(
              title: reminder.titleName,
              body: reminder.description,
            );
            
            debugPrint('✅ Background service: Notification shown successfully');
            
          } catch (e) {
            debugPrint('❌ Background service: Error parsing message - $e');
          }
        },
        onError: (error) {
          _isConnected = false;
          debugPrint('❌ Background service: WebSocket error - $error');
          _scheduleReconnect();
        },
        onDone: () {
          _isConnected = false;
          debugPrint('✅ Background service: WebSocket connection closed');
          _scheduleReconnect();
        },
      );
      
      // Send ping message
      try {
        final pingMessage = {
          "type": "ping",
          "user_code": userCode,
          "timestamp": DateTime.now().toIso8601String(),
        };
        _channel!.sink.add(jsonEncode(pingMessage));
        debugPrint('📤 Background service: Sent ping message');
      } catch (e) {
        debugPrint('❌ Background service: Failed to send ping - $e');
      }
      
      debugPrint('✅ Background service: WebSocket connection established');
    } catch (e) {
      _isConnected = false;
      debugPrint('❌ Background service: WebSocket connection error: $e');
      _scheduleReconnect();
    }
  }

  /// iOS background handler
  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      DartPluginRegistrant.ensureInitialized();
      return true;
    } catch (e) {
      debugPrint('❌ Error in iOS background handler: $e');
      return false;
    }
  }
}