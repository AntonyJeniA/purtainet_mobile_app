// lib/services/reminder_notification_service.dart

import 'package:flutter/material.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';

class ReminderNotificationService {
  static final ReminderNotificationService _instance = ReminderNotificationService._internal();
  factory ReminderNotificationService() => _instance;
  ReminderNotificationService._internal();

  /// Show a popup notification for a received reminder
  static void showReminderNotification({
    required BuildContext context,
    required ReminderDetailsModel reminder,
  }) {
    // Create an overlay entry for the notification
    OverlayState? overlay;
    try {
      overlay = Overlay.of(context);
    } catch (e) {
      debugPrint('Error finding overlay via Overlay.of: $e');
    }

    // Fallback: Try getting overlay from Navigator
    if (overlay == null) {
      try {
        overlay = Navigator.of(context).overlay;
      } catch (e) {
        debugPrint('Error finding overlay via Navigator: $e');
      }
    }

    if (overlay == null) {
      debugPrint('❌ Could not find OverlayState for notification');
      return;
    }

    late OverlayEntry overlayEntry;
    
    overlayEntry = OverlayEntry(
      builder: (context) => _ReminderNotificationOverlay(
        reminder: reminder,
        onDismiss: () {
          try {
            if (overlayEntry.mounted) {
              overlayEntry.remove();
            }
          } catch (e) {
            debugPrint('Error removing overlay entry on dismiss: $e');
          }
        },
      ),
    );

    // Insert the overlay
    try {
      overlay.insert(overlayEntry);
    } catch (e) {
      debugPrint('Error inserting overlay entry: $e');
      return;
    }

    // Auto-dismiss after 5 seconds
        Future.delayed(const Duration(seconds: 5), () {
          try {
            if (overlayEntry.mounted) {
              overlayEntry.remove();
            }
          } catch (e) {
            debugPrint('Error removing overlay entry: $e');
          }
        });
  }

  /// Show a snackbar notification
  static void showReminderSnackBar({
    required BuildContext context,
    required ReminderDetailsModel reminder,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🔔 New Reminder',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              reminder.titleName,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Text(
              reminder.description,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.blue.shade600,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }
}

class _ReminderNotificationOverlay extends StatefulWidget {
  final ReminderDetailsModel reminder;
  final VoidCallback onDismiss;

  const _ReminderNotificationOverlay({
    required this.reminder,
    required this.onDismiss,
  });

  @override
  State<_ReminderNotificationOverlay> createState() => _ReminderNotificationOverlayState();
}

class _ReminderNotificationOverlayState extends State<_ReminderNotificationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 100,
      right: 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 350,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.notifications_active,
                          color: Colors.blue.shade600,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'New Reminder',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.grey.shade600,
                        ),
                        onPressed: () {
                          _animationController.reverse().then((_) {
                            widget.onDismiss();
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.reminder.titleName,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey.shade900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.reminder.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Next: ${_formatDate(widget.reminder.nextReminderDate)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
