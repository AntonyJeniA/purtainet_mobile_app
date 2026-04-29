// Example of how to use the success screen when creating a reminder

import 'package:flutter/material.dart';
import 'success_screen.dart';
import '../../allreminderfunctions.dart';

// Example usage in your reminder creation function:
class ReminderCreationExample {
  // Replace your current reminder creation logic with this pattern:
  static Future<void> createReminderWithSuccess({
    required BuildContext context,
    required String reminderTypeCode,
    required String reminderForCode,
    required String title,
    required String description,
    required DateTime fromDate,
    required DateTime? toDate,
    required DateTime nextReminderDate,
    required TimeOfDay reminderTime,
    required int remindMeOn,
    required bool isSmsNotify,
    required bool isEmailNotify,
    required bool isWebNotify,
  }) async {
    try {
      // Call your existing reminder service
      final reminderService = ReminderService();
      reminderService.setContext(context);

      final success = await reminderService.addReminder(
        reminderTypeCode: reminderTypeCode,
        reminderForCode: reminderForCode,
        title: title,
        description: description,
        fromDate: fromDate,
        toDate: toDate,
        nextReminderDate: nextReminderDate,
        reminderTime: reminderTime,
        remindMeOn: remindMeOn,
        isSmsNotify: isSmsNotify,
        isEmailNotify: isEmailNotify,
        isWebNotify: isWebNotify,
      );

      if (success) {
        // Instead of showing a simple snackbar, show the success screen
        await showSuccessScreen(
          context: context,
          title: 'Reminder Created!',
          subtitle: 'Your reminder has been set successfully',
          displayDuration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF00A86B), // Green color
          onComplete: () {
            // Optional: Navigate back or refresh the list
            // Navigator.of(context).pop();
          },
        );
      }
    } catch (e) {
      // Handle error
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create reminder: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

/* 
USAGE INSTRUCTIONS:
===================

1. Import the success_screen.dart in your reminder creation file:
   import 'package:purta_i_net/app/widgets/success_screen.dart';
   import 'package:intl/intl.dart'; // For date formatting

2. EXAMPLE 1: CREATE REMINDER with details
   
   await showSuccessScreen(
     context: context,
     title: 'Reminder Created!',
     subtitle: 'Your reminder has been set successfully',
     details: [
       'Date: ${DateFormat('MMM dd, yyyy').format(nextReminderDate)}',
       'Time: ${reminderTime.format(context)}',
       'Title: $title',
     ],
   );

3. EXAMPLE 2: UPDATE REMINDER with what changed
   
   await showSuccessScreen(
     context: context,
     title: 'Reminder Updated!',
     subtitle: 'Changes saved successfully',
     details: [
       'New Date: ${DateFormat('MMM dd, yyyy').format(nextReminderDate)}',
       'New Time: ${reminderTime.format(context)}',
       'Updated: ${DateTime.now().toString().split('.')[0]}',
     ],
   );

4. EXAMPLE 3: DELETE REMINDER
   
   await showSuccessScreen(
     context: context,
     title: 'Reminder Deleted!',
     subtitle: 'The reminder has been removed',
     backgroundColor: Colors.red.shade400,
     icon: Icons.delete_outline,
   );

5. COMPLETE EXAMPLES:

// ===== CREATE REMINDER =====
Future<void> createReminder() async {
  try {
    final reminderService = ReminderService();
    reminderService.setContext(context);
    
    final success = await reminderService.addReminder(
      reminderTypeCode: reminderTypeCode,
      reminderForCode: reminderForCode,
      title: title,
      description: description,
      fromDate: fromDate,
      toDate: toDate,
      nextReminderDate: nextReminderDate,
      reminderTime: reminderTime,
      remindMeOn: remindMeOn,
      isSmsNotify: isSmsNotify,
      isEmailNotify: isEmailNotify,
      isWebNotify: isWebNotify,
    );

    if (success) {
      await showSuccessScreen(
        context: context,
        title: 'Reminder Created!',
        subtitle: 'Your reminder has been set',
        details: [
          'Date: ${DateFormat('MMM dd, yyyy').format(nextReminderDate)}',
          'Time: ${reminderTime.format(context)}',
          'Title: $title',
        ],
        backgroundColor: const Color(0xFF00A86B), // Green
      );
      
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create reminder: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ===== UPDATE REMINDER =====
Future<void> updateReminder() async {
  try {
    final reminderService = ReminderService();
    reminderService.setContext(context);
    
    final success = await reminderService.editReminder(
      id: reminderId,
      reminderTypeCode: reminderTypeCode,
      reminderForCode: reminderForCode,
      title: title,
      description: description,
      fromDate: fromDate,
      toDate: toDate,
      nextReminderDate: nextReminderDate,
      reminderTime: reminderTime,
      remindMeOn: remindMeOn,
      isSmsNotify: isSmsNotify,
      isEmailNotify: isEmailNotify,
      isWebNotify: isWebNotify,
    );

    if (success) {
      await showSuccessScreen(
        context: context,
        title: 'Reminder Updated!',
        subtitle: 'Changes saved successfully',
        details: [
          'New Date: ${DateFormat('MMM dd, yyyy').format(nextReminderDate)}',
          'New Time: ${reminderTime.format(context)}',
          'Title: $title',
        ],
        backgroundColor: Colors.blue, // Blue for update
      );
      
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update reminder: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ===== DELETE REMINDER =====
Future<void> deleteReminder(int reminderId, String reminderTitle) async {
  try {
    final reminderService = ReminderService();
    reminderService.setContext(context);
    
    final success = await reminderService.deleteReminder(reminderId);

    if (success) {
      await showSuccessScreen(
        context: context,
        title: 'Reminder Deleted!',
        subtitle: 'The reminder has been removed',
        details: [
          'Deleted: $reminderTitle',
          'Time: ${DateFormat('hh:mm a').format(DateTime.now())}',
        ],
        backgroundColor: Colors.red.shade400, // Red for delete
        icon: Icons.delete_outline, // Delete icon
      );
      
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete reminder: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ===== QUICK REFERENCE =====

// Simple success (no details)
await showSuccessScreen(
  context: context,
  title: 'Success!',
);

// With subtitle
await showSuccessScreen(
  context: context,
  title: 'Reminder Created!',
  subtitle: 'Your reminder has been set',
);

// With details (date, time, etc.)
await showSuccessScreen(
  context: context,
  title: 'Reminder Created!',
  subtitle: 'Your reminder has been set',
  details: [
    'Date: ${DateFormat('MMM dd, yyyy').format(date)}',
    'Time: ${time.format(context)}',
    'Title: $title',
  ],
);

// Custom color and icon
await showSuccessScreen(
  context: context,
  title: 'Deleted!',
  backgroundColor: Colors.red,
  icon: Icons.delete_outline,
);

// Longer display duration
await showSuccessScreen(
  context: context,
  title: 'Success!',
  displayDuration: const Duration(seconds: 3),
);
*/
