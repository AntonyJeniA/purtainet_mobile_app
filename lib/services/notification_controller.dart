// // lib/services/notification_controller.dart

// import 'package:awesome_notifications/awesome_notifications.dart';

// ///  ****************************************************************************************************************
// ///     NOTIFICATION CONTROLLER
// ///  ****************************************************************************************************************
// ///
// ///    This class is the initial bridge between the awesome_notifications plugin and your application.
// ///    It is responsible for handling all notification events, such as creation, display, and user actions.
// ///
// ///  ****************************************************************************************************************
// class NotificationController {
//   /// Use this method to detect when a new notification or a schedule is created
//   @pragma("vm:entry-point")
//   static Future<void> onNotificationCreatedMethod(
//       ReceivedNotification receivedNotification) async {
//     // This is just for debugging. You can leave it empty or add a print statement.
//     print('Notification created: ${receivedNotification.id}');
//   }

//   /// Use this method to detect every time that a new notification is displayed
//   @pragma("vm:entry-point")
//   static Future<void> onNotificationDisplayedMethod(
//       ReceivedNotification receivedNotification) async {
//     // This is just for debugging. You can leave it empty or add a print statement.
//     print('Notification displayed: ${receivedNotification.id}');
//   }

//   /// Use this method to detect if the user dismissed a notification
//   @pragma("vm:entry-point")
//   static Future<void> onDismissActionReceivedMethod(
//       ReceivedAction receivedAction) async {
//     // This is just for debugging. You can leave it empty or add a print statement.
//     print('Notification dismissed: ${receivedAction.id}');
//   }

//   /// Use this method to detect when the user taps on a notification or action button
//   @pragma("vm:entry-point")
//   static Future<void> onActionReceivedMethod(
//       ReceivedAction receivedAction) async {
//     // This is where you would handle what happens when a user taps the notification.
//     // For example, you could navigate to a specific page. For now, we can leave it empty.
//     print('Action received on notification: ${receivedAction.id}');
//   }
// }
