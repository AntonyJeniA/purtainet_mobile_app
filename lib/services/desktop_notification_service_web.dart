// lib/services/desktop_notification_service_web.dart

import 'package:flutter/foundation.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import 'dart:html' as html;

class DesktopNotificationService {
  static DesktopNotificationService? _instance;
  static DesktopNotificationService get instance => _instance ??= DesktopNotificationService._();
  DesktopNotificationService._();

  bool _isSupported = false;
  bool _permissionGranted = false;

  /// Initialize the desktop notification service
  Future<void> initialize() async {
    if (kIsWeb) {
      try {
        // Check if notifications are supported
        _isSupported = html.Notification.supported;
        debugPrint('🔔 Desktop Notifications: Supported: $_isSupported');
        
        if (_isSupported) {
          // Check current permission status
          final currentPermission = html.Notification.permission;
          debugPrint('🔔 Current permission status: $currentPermission');
          
          if (currentPermission == 'granted') {
            _permissionGranted = true;
            debugPrint('✅ Desktop Notifications: Permission already granted');
          } else if (currentPermission == 'denied') {
            _permissionGranted = false;
            debugPrint('❌ Desktop Notifications: Permission denied');
          } else {
            // Request permission
            _permissionGranted = await _requestPermission();
            debugPrint('🔔 Desktop Notifications: Permission requested: $_permissionGranted');
          }
        } else {
          debugPrint('❌ Desktop Notifications: Not supported in this browser');
        }
      } catch (e) {
        debugPrint('❌ Desktop Notifications initialization failed: $e');
      }
    }
  }

  /// Request permission for desktop notifications
  Future<bool> _requestPermission() async {
    try {
      final permission = await html.Notification.requestPermission();
      return permission == 'granted';
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Show a desktop notification for a reminder
  /// This will ALWAYS show desktop notification, even if tab is active
  Future<void> showReminderNotification(ReminderDetailsModel reminder) async {
    if (!_isSupported) {
      debugPrint('❌ Desktop notifications not supported in this browser');
      return;
    }

    if (!_permissionGranted) {
      debugPrint('❌ Desktop notification permission not granted. Requesting permission...');
      _permissionGranted = await _requestPermission();
      if (!_permissionGranted) {
        debugPrint('❌ Desktop notification permission denied by user');
        return;
      }
    }

    try {
      // Force notification to show even if tab is active
      // Using unique tag ensures it always displays
      final notification = html.Notification(
        reminder.titleName,
        body: reminder.description,
        icon: '/favicon.ico',
        tag: 'reminder_${reminder.id}_${DateTime.now().millisecondsSinceEpoch}', // Unique tag
      );

      debugPrint('🔔 Desktop notification created for: ${reminder.titleName}');
      debugPrint('   Tab visible: ${html.document.visibilityState}');

      // Auto-close after 15 seconds (increased from 10)
      Future.delayed(const Duration(seconds: 15), () {
        try {
          notification.close();
          debugPrint('🔕 Auto-closed notification for: ${reminder.titleName}');
        } catch (e) {
          debugPrint('Error closing notification: $e');
        }
      });

      // Handle click on notification
      notification.onClick.listen((event) {
        try {
          debugPrint('👆 User clicked notification: ${reminder.titleName}');
          // Navigate to reminders page in the same tab
          final currentHash = html.window.location.hash;
          if (!currentHash.contains('/reminders')) {
            html.window.location.hash = '#/reminders';
          }
          notification.close();
        } catch (e) {
          debugPrint('Error handling notification click: $e');
        }
      });

      // Handle notification shown event
      notification.onShow.listen((event) {
        debugPrint('✅ Desktop notification SHOWN for: ${reminder.titleName}');
      });

      // Handle notification error
      notification.onError.listen((event) {
        debugPrint('❌ Desktop notification ERROR for: ${reminder.titleName}');
      });

    } catch (e) {
      debugPrint('❌ Failed to show desktop notification: $e');
      debugPrint('   Stack trace: ${StackTrace.current}');
    }
  }

  /// Manually request permission for desktop notifications
  Future<bool> requestPermission() async {
    if (!_isSupported) {
      debugPrint('❌ Desktop notifications not supported in this browser');
      return false;
    }

    _permissionGranted = await _requestPermission();
    debugPrint('🔔 Desktop notification permission requested: $_permissionGranted');
    return _permissionGranted;
  }

  /// Get the current permission status
  bool get isPermissionGranted => _permissionGranted;
  
  /// Get if notifications are supported
  bool get isSupported => _isSupported;

  /// Test notification - shows immediately regardless of tab state
  Future<void> showTestNotification() async {
    if (!_isSupported) {
      debugPrint('❌ Desktop notifications not supported');
      return;
    }

    if (!_permissionGranted) {
      _permissionGranted = await _requestPermission();
      if (!_permissionGranted) {
        debugPrint('❌ Permission denied');
        return;
      }
    }

    try {
      final notification = html.Notification(
        '🔔 Test Notification',
        body: 'This is a test notification. Tab state: ${html.document.visibilityState}',
        icon: '/favicon.ico',
        tag: 'test_${DateTime.now().millisecondsSinceEpoch}',
      );

      debugPrint('🧪 Test notification created');
      debugPrint('   Permission: ${html.Notification.permission}');
      debugPrint('   Tab visible: ${html.document.visibilityState}');

      notification.onShow.listen((event) {
        debugPrint('✅ Test notification SHOWN successfully!');
      });

      notification.onError.listen((event) {
        debugPrint('❌ Test notification ERROR!');
      });

      notification.onClick.listen((event) {
        debugPrint('👆 Test notification clicked');
        // Navigate to reminders page in the same tab
        final currentHash = html.window.location.hash;
        if (!currentHash.contains('/reminders')) {
          html.window.location.hash = '#/reminders';
        }
        notification.close();
      });

      Future.delayed(const Duration(seconds: 10), () {
        try {
          notification.close();
        } catch (e) {
          debugPrint('Error closing test notification: $e');
        }
      });
    } catch (e) {
      debugPrint('❌ Test notification failed: $e');
    }
  }
}
