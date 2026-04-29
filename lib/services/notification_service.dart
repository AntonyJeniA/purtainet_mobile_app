// lib/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:io';

class NotificationService {
  static final NotificationService _notificationService =
      NotificationService._internal();
  factory NotificationService() {
    return _notificationService;
  }
  NotificationService._internal();

  FirebaseMessaging get _firebaseMessaging => FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  Future<void> init() async {
    try {
      if (_isInitialized) return;
      
      // Initialize Firebase (Required for FCM)
      if (!kIsWeb) {
        await Firebase.initializeApp();
      }

      await _configureLocalTimezone();
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings();
      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      // Initialize with onDidReceiveNotificationResponse callback
      await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      _isInitialized = true;
      debugPrint('✅ Notification service initialized successfully');
    } catch (e) {
      debugPrint('❌ Error initializing notification service: $e');
    }
  }

  // Get FCM Token
  Future<String?> getDeviceToken() async {
    try {
      if (kIsWeb) return 'web_token';
      
      // Request permission for iOS
      if (Platform.isIOS) {
        NotificationSettings settings = await _firebaseMessaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        if (settings.authorizationStatus != AuthorizationStatus.authorized) {
          debugPrint('User declined or has not accepted permission');
          return null;
        }
      }

      String? token = await _firebaseMessaging.getToken();
      debugPrint('FCM Token: $token');
      return token;
    } catch (e) {
      debugPrint('❌ Error getting device token: $e');
      return null;
    }
  }

  Future<void> _configureLocalTimezone() async {
    try {
      tz.initializeTimeZones();
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('❌ Error configuring timezone: $e');
      // Use UTC as fallback
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  // Callback function to handle notification taps
  void _onNotificationTapped(NotificationResponse notificationResponse) {
    try {
      final String? payload = notificationResponse.payload;
      if (payload != null && payload.isNotEmpty) {
        _launchURL(payload);
      }
    } catch (e) {
      debugPrint('❌ Error handling notification tap: $e');
    }
  }

  // Function to launch URL
  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('❌ Error launching URL: $e');
    }
  }

  // Request notification permission with error handling
  Future<bool> requestPermission() async {
    try {
      final platformImplementation = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (platformImplementation != null) {
        final bool? granted = await platformImplementation
            .requestNotificationsPermission();
        return granted ?? false;
      }
      return false;
    } catch (e) {
      debugPrint('❌ Error requesting notification permission: $e');
      return false;
    }
  }

  // --- UPDATED METHOD WITH URL SUPPORT ---
  Future<void> showInstantNotification({
    required String title,
    required String body,
    String? url, // Optional URL parameter
  }) async {
    try {
      final id = DateTime.now().millisecondsSinceEpoch % 100000;

      // Use the correct AndroidNotificationDetails class
      const NotificationDetails notificationDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel', // Channel ID
          'Reminders', // Channel Name
          channelDescription:
              'Channel for instant notifications', // Add the description
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: url, // Pass URL as payload
      );
    } catch (e) {
      debugPrint('❌ Error showing instant notification: $e');
    }
  }

  // This method is your existing one for Reminders. It is unchanged and correct.
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDateTime,
  }) async {
    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDateTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'reminder_channel',
            'Reminders',
            channelDescription: 'Channel for scheduled reminders',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('❌ Error scheduling notification: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    try {
      await flutterLocalNotificationsPlugin.cancel(id);
    } catch (e) {
      debugPrint('❌ Error canceling notification: $e');
    }
  }

  Future<void> cancelAllNotifications() async {
    try {
      await flutterLocalNotificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('❌ Error canceling all notifications: $e');
    }
  }
}