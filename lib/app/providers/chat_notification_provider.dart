// lib/app/providers/chat_notification_provider.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:app_badger/app_badger.dart';
import '../models/notification_model.dart';

class ChatNotificationProvider extends ChangeNotifier {
  final List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => _notifications;
  int get notificationCount => _notifications.length;

  void addNotification({
    required String title,
    required String subtitle,
    String? uniqueIdString,
  }) {
    final int notificationId =
        uniqueIdString?.hashCode ?? DateTime.now().millisecondsSinceEpoch;

    if (_notifications.any((n) => n.id == notificationId)) return;

    final newNotification = NotificationModel(
      id: notificationId.toString(),
      name: "$title, $subtitle",
      link: '',
      color: 'blue',
      timeElapsed: 'Just now',
      readStatus: '0',
      type: 'chat',
      timestamp: DateTime.now(),
    );
    _notifications.insert(0, newNotification);

    print(
        "CHAT_BADGE_PROVIDER: Adding chat notification. New count: ${_notifications.length}");
    
    // Only update badge count on mobile platforms
    if (!kIsWeb) {
      AppBadger.updateBadgeCount(_notifications.length);
    }

    notifyListeners();
  }

  void addScheduledNotificationToList(NotificationModel notification) {
    if (_notifications.any((n) => n.id == notification.id)) return;

    _notifications.insert(0, notification);

    print(
        "CHAT_BADGE_PROVIDER: Adding scheduled chat notification. New count: ${_notifications.length}");
    
    // Only update badge count on mobile platforms
    if (!kIsWeb) {
      AppBadger.updateBadgeCount(_notifications.length);
    }

    notifyListeners();
  }

  void removeNotification(NotificationModel notification) {
    _notifications.removeWhere((n) => n.id == notification.id);

    print(
        "CHAT_BADGE_PROVIDER: Removing chat notification. New count: ${_notifications.length}");
    
    // Only update badge count on mobile platforms
    if (!kIsWeb) {
      AppBadger.updateBadgeCount(_notifications.length);
    }

    notifyListeners();
  }

  void clearAllNotifications() {
    _notifications.clear();
    print("CHAT_BADGE_PROVIDER: Cleared all chat notifications");
    
    // Only update badge count on mobile platforms
    if (!kIsWeb) {
      AppBadger.updateBadgeCount(0);
    }

    notifyListeners();
  }
}
