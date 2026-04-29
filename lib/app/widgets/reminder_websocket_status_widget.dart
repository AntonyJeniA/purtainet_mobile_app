// lib/app/widgets/reminder_websocket_status_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/reminder_websocket_provider.dart';
import '../../services/desktop_notification_service.dart';

class ReminderWebSocketStatusWidget extends StatelessWidget {
  const ReminderWebSocketStatusWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ReminderWebSocketProvider>(
      builder: (context, provider, child) {
        return Card(
          margin: const EdgeInsets.all(8.0),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      provider.isConnected ? Icons.wifi : Icons.wifi_off,
                      color: provider.isConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Reminder Notifications',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    if (provider.isConnected)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Connected',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Disconnected',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                if (provider.userCode != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'User Code: ${provider.userCode}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                // Removed desktop notifications banner per request
                if (provider.lastError != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error, color: Colors.red.shade600, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            provider.lastError!,
                            style: TextStyle(color: Colors.red.shade600, fontSize: 12),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => provider.clearError(),
                        ),
                      ],
                    ),
                  ),
                ],
                if (provider.receivedReminders.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Recent Notifications (${provider.receivedReminders.length})',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  ...provider.receivedReminders.take(3).map((reminder) => 
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reminder.titleName,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reminder.description,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Next: ${_formatDate(reminder.nextReminderDate)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (provider.receivedReminders.length > 3)
                    TextButton(
                      onPressed: () => provider.clearReminders(),
                      child: const Text('Clear All'),
                    ),
                ],
                // Desktop notifications permission is now controlled from Profile page (web only)
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _requestDesktopNotificationPermission(BuildContext context) async {
    try {
      final result = await DesktopNotificationService.instance.requestPermission();
      
      if (result) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Desktop notifications enabled! 🔔 You will now receive browser notifications when reminders arrive.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        // Show detailed instructions for enabling notifications
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Desktop Notifications Blocked'),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your browser has blocked desktop notifications. To enable them:'),
                SizedBox(height: 12),
                Text('1. Click the lock icon 🔒 next to the URL'),
                Text('2. Find "Notifications" and change to "Allow"'),
                Text('3. Refresh the page'),
                SizedBox(height: 12),
                Text('Or go to browser settings and remove this site from blocked notifications.'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error requesting desktop notification permission: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

}
