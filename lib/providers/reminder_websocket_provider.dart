// lib/providers/reminder_websocket_provider.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/services/reminder_websocket_service.dart';
import 'package:purta_i_net/services/reminder_notification_service.dart';
import 'package:purta_i_net/services/desktop_notification_service.dart';
import 'package:purta_i_net/services/notification_service.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import 'package:purta_i_net/app/providers/notification_provider.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/services/token_validation_service.dart';
import 'package:purta_i_net/app/routes/app_routes.dart';

class ReminderWebSocketProvider with ChangeNotifier {
  final ReminderWebSocketService _webSocketService = ReminderWebSocketService();
  
  // Getter to access the WebSocket service for testing
  ReminderWebSocketService get webSocketService => _webSocketService;
  
  bool _isConnected = false;
  String? _userCode;
  List<ReminderDetailsModel> _receivedReminders = [];
  String? _lastError;
  // BuildContext? _context; // Removed to prevent holding stale context
  NotificationProvider? _notificationProvider;

  // Getters
  bool get isConnected => _isConnected;
  String? get userCode => _userCode;
  List<ReminderDetailsModel> get receivedReminders => _receivedReminders;
  String? get lastError => _lastError;

  ReminderWebSocketProvider() {
    _setupWebSocketCallbacks();
  }

  // No scheduling helpers needed: backend decides when to push reminders.

  void _setupWebSocketCallbacks() {
    _webSocketService.onConnected = () {
      _isConnected = true;
      _userCode = _webSocketService.userCode;
      _lastError = null;
      debugPrint('✅ Reminder WebSocket Provider: Connected');
      notifyListeners();
    };

    _webSocketService.onDisconnected = () {
      _isConnected = false;
      debugPrint('❌ Reminder WebSocket Provider: Disconnected');
      
      // Check if disconnection is due to token expiration
      _checkTokenAndRedirectIfInvalid();
      
      notifyListeners();
    };

    _webSocketService.onError = (String error) {
      _isConnected = false; // Ensure we're marked as disconnected on error
      _lastError = error;
      debugPrint('❌ Reminder WebSocket Provider: Error - $error');
      
      // Check if error is due to token expiration
      _checkTokenAndRedirectIfInvalid();
      
      notifyListeners();
    };

    _webSocketService.onReminderReceived = (ReminderDetailsModel reminder) async {
      _receivedReminders.insert(0, reminder); // Add to beginning of list
      debugPrint('📨 Reminder WebSocket Provider: New reminder received - ${reminder.titleName}');
      
      // Add to notification provider for top bar display (BADGE)
      if (_notificationProvider != null) {
        try {
          debugPrint('📛 Adding badge notification to top bar for: ${reminder.titleName}');
          _notificationProvider!.addNotification(
            title: reminder.titleName,
            subtitle: reminder.description,
            uniqueIdString: 'reminder_${reminder.id}',
          );
          debugPrint('✅ Badge notification added successfully. Total count: ${_notificationProvider!.notifications.length}');
        } catch (e, stackTrace) {
          debugPrint('❌ Error adding reminder to notification provider: $e');
          debugPrint('Stack trace: $stackTrace');
        }
      } else {
        debugPrint('⚠️ NotificationProvider is NULL, cannot add reminder to top bar badge');
      }
      
      // Also show popup and snackbar notifications if context is available
      final context = AcnooAppRoutes.routerConfig.routerDelegate.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        try {
          debugPrint('🔔 Context is available and mounted. Showing popup notification for: ${reminder.titleName}');
          ReminderNotificationService.showReminderNotification(
            context: context,
            reminder: reminder,
          );
          debugPrint('✅ Popup notification called successfully');
        } catch (e, stackTrace) {
          debugPrint('❌ Error showing popup notification: $e');
          debugPrint('Stack trace: $stackTrace');
        }
        
        try {
          debugPrint('🔔 Showing snackbar notification for: ${reminder.titleName}');
          ReminderNotificationService.showReminderSnackBar(
            context: context,
            reminder: reminder,
          );
          debugPrint('✅ Snackbar notification called successfully');
        } catch (e, stackTrace) {
          debugPrint('❌ Error showing snackbar notification: $e');
          debugPrint('Stack trace: $stackTrace');
        }
      } else {
        debugPrint('⚠️ Context not available for showing notifications.');
      }

      // Show native local notification on mobile (Android/iOS) immediately
      if (!kIsWeb) {
        try {
          debugPrint('📱 Attempting to show mobile notification for: ${reminder.titleName}');
          await NotificationService().showInstantNotification(
            title: reminder.titleName,
            body: reminder.description,
          );
          debugPrint('✅ Mobile notification shown successfully for: ${reminder.titleName}');
        } catch (e) {
          debugPrint('❌ Error showing mobile local notification: $e');
        }
      }

      // Show desktop notification (web) immediately
      if (kIsWeb) {
        try {
          debugPrint('🖥️ Attempting to show web notification for: ${reminder.titleName}');
          await DesktopNotificationService.instance.showReminderNotification(reminder);
          debugPrint('✅ Web notification shown successfully for: ${reminder.titleName}');
        } catch (e) {
          debugPrint('❌ Error showing desktop notification: $e');
        }
      }
      
      notifyListeners();
    };
  }

  /// Set the context for showing notifications
  // void setContext(BuildContext context) {
  //   _context = context;
  // }

  /// Set the notification provider for adding notifications to the top bar
  void setNotificationProvider(NotificationProvider notificationProvider) {
    _notificationProvider = notificationProvider;
  }

  /// Connect to the reminder WebSocket
  Future<void> connect() async {
    try {
      await _webSocketService.connect();
    } catch (e) {
      _lastError = 'Failed to connect: $e';
      debugPrint('Reminder WebSocket Provider: Connection failed - $e');
      notifyListeners();
      // Don't rethrow to prevent blocking the login process
    }
  }

  /// Disconnect from the WebSocket
  void disconnect() {
    _webSocketService.disconnect();
    _isConnected = false;
    debugPrint('Reminder WebSocket Provider: Disconnected manually');
    notifyListeners();
  }

  /// Clear received reminders
  void clearReminders() {
    _receivedReminders.clear();
    notifyListeners();
  }

  /// Clear the last error
  void clearError() {
    _lastError = null;
    notifyListeners();
  }

  /// Check if token is valid and redirect to login if invalid
  Future<void> _checkTokenAndRedirectIfInvalid() async {
    try {
      // Only check if we have a context
      final context = AcnooAppRoutes.routerConfig.routerDelegate.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final isLoggedIn = await TokenValidationService().isLoggedIn();
        if (!isLoggedIn) {
          debugPrint('❌ Token invalid after WebSocket disconnection, redirecting to login');
          await TokenValidationService().logoutAndRedirect(context);
        }
      }
    } catch (e) {
      debugPrint('❌ Error checking token after WebSocket disconnection: $e');
    }
  }

  @override
  void dispose() {
    _webSocketService.dispose();
    super.dispose();
  }
}