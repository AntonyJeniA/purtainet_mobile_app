import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:app_badger/app_badger.dart';
import '../models/notification_model.dart';
import '../services/notification_api_service.dart';
import '../../services/browser_title_service.dart'
    if (dart.library.io) '../../services/browser_title_service_io.dart';

class NotificationProvider extends ChangeNotifier {
  final List<NotificationModel> _notifications = [];
  List<NotificationModel> get notifications => _notifications;
  
  int _unreadCount = 0;
  int get notificationCount => _notifications.length;
  int get unreadCount => _unreadCount;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  final NotificationApiService _apiService = NotificationApiService();

  bool _hasShownLoginToast = false;

  /// Fetches notifications from the API.
  /// Returns the latest notification message if found, otherwise null.
  Future<String?> fetchNotifications({bool isInitialLoad = false}) async {
    // If it's shell initialization and we've already shown the toast this session, skip
    if (isInitialLoad && _hasShownLoginToast) return null;

    _isLoading = true;
    notifyListeners();

    try {
      final result = await _apiService.fetchNotifications();
      if (result['success'] == true) {
        final List list = result['list'];
        
        // We no longer populate _notifications with these API items
        // as per user request: "dont show in the topbar notification symbol"
        
        if (list.isNotEmpty) {
          final latest = list.first;
          String name = latest['name'] ?? '';
          
          // Clean up the message as per user request
          if (name.contains('tagged')) {
            name = name.split('tagged').first + 'tagged';
          }
          
          if (isInitialLoad) _hasShownLoginToast = true;
          
          return name;
        }
      }
    } catch (e) {
      debugPrint("Error in NotificationProvider.fetchNotifications: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  void _updateBadgeCount() {
    final count = _unreadCount > 0 ? _unreadCount : _notifications.length;
    if (!kIsWeb) {
      AppBadger.updateBadgeCount(count);
    } else {
      BrowserTitleService.updateTitle(count);
    }
  }

  void addNotification({
    required String title,
    required String subtitle,
    String? uniqueIdString,
  }) {
    final String notificationId = uniqueIdString ?? DateTime.now().millisecondsSinceEpoch.toString();

    if (_notifications.any((n) => n.id == notificationId)) return;

    final newNotification = NotificationModel(
      id: notificationId,
      name: "$title, $subtitle",
      link: '',
      color: 'blue',
      timeElapsed: 'Just now',
      readStatus: '0',
      type: 'i',
      timestamp: DateTime.now(),
    );
    _notifications.insert(0, newNotification);
    _unreadCount++;
    _updateBadgeCount();
    notifyListeners();
  }

  void addScheduledNotificationToList(NotificationModel notification) {
    if (_notifications.any((n) => n.id == notification.id)) return;

    _notifications.insert(0, notification);
    _unreadCount++;
    _updateBadgeCount();
    notifyListeners();
  }

  void removeNotification(NotificationModel notification) {
    final index = _notifications.indexWhere((n) => n.id == notification.id);
    if (index != -1) {
      if (_notifications[index].readStatus == '0') {
        _unreadCount = (_unreadCount > 0) ? _unreadCount - 1 : 0;
      }
      _notifications.removeAt(index);
      _updateBadgeCount();
      notifyListeners();
    }
  }
}
