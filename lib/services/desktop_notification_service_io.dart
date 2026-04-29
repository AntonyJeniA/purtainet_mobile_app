// lib/services/desktop_notification_service_io.dart
// Non-web (Android/iOS/desktop) stub to avoid importing dart:html on mobile builds.

import 'package:flutter/foundation.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';

class DesktopNotificationService {
  static DesktopNotificationService? _instance;
  static DesktopNotificationService get instance => _instance ??= DesktopNotificationService._();
  DesktopNotificationService._();

  bool _isSupported = false;
  bool _permissionGranted = false;

  Future<void> initialize() async {
    // No-op on non-web platforms
    _isSupported = false;
    _permissionGranted = false;
    debugPrint('DesktopNotificationService (IO): no-op initialize');
  }

  Future<void> showReminderNotification(ReminderDetailsModel reminder) async {
    // No-op on non-web platforms
    debugPrint('DesktopNotificationService (IO): no-op showReminderNotification for ${reminder.titleName}');
  }

  Future<bool> requestPermission() async {
    // No-op on non-web platforms
    return false;
  }

  bool get isPermissionGranted => _permissionGranted;
  bool get isSupported => _isSupported;
}
