// lib/app/providers/task_provider.dart

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:purta_i_net/allreminderfunctions.dart';
import 'package:purta_i_net/app/models/reminder_type_model.dart';
import 'package:purta_i_net/app/models/user_list_model.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import 'package:purta_i_net/services/notification_service.dart';
// Note: NotificationProvider is not used in this file, so its import is removed for cleanliness.

class TaskProvider extends ChangeNotifier {
  // Create an instance of ReminderService
  final ReminderService _reminderService = ReminderService();
  
  TaskProvider() {
    // Initialize notification scheduling
    _initNotificationScheduling();
  }
  
  /// Set context for the reminder service to enable token expiration handling
  void setContext(BuildContext context) {
    _reminderService.setContext(context);
  }
  
  Future<void> _initNotificationScheduling() async {
    // Small delay to ensure everything is initialized
    await Future.delayed(const Duration(seconds: 2));
    if (!kIsWeb) {
      try {
        await fetchReminders();
        debugPrint('✅ Notification scheduling initialized');
      } catch (e) {
        debugPrint('❌ Error initializing notification scheduling: $e');
      }
    }
  }
  
  List<ReminderDetailsModel> _reminders = [];
  List<ReminderDetailsModel> get reminders => _reminders;
  bool _isLoadingReminders = false;
  bool get isLoadingReminders => _isLoadingReminders;
  
  // Debounce variables
  DateTime _lastFetchTime = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _minFetchInterval = Duration(seconds: 2);
  bool _fetchInProgress = false;

  List<ReminderType> _reminderTypes = [];
  List<ReminderType> get reminderTypes => _reminderTypes;
  bool _isLoadingTypes = false;
  bool get isLoadingTypes => _isLoadingTypes;

  List<ReminderUser> _searchedUsers = [];
  List<ReminderUser> get searchedUsers => _searchedUsers;
  bool _isSearchingUsers = false;
  bool get isSearchingUsers => _isSearchingUsers;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String _apiError = '';
  String get apiError => _apiError;

  Future<void> fetchInitialData() async {
    debugPrint('🔄 fetchInitialData() called');
    
    // Prevent concurrent calls
    if (_fetchInProgress) {
      debugPrint('⚠️ Skipping fetchInitialData call (already in progress)');
      return;
    }
    
    // Debounce: prevent multiple rapid calls
    final now = DateTime.now();
    if (now.difference(_lastFetchTime) < _minFetchInterval) {
      debugPrint('⚠️ Skipping fetchInitialData call (debounced)');
      return;
    }
    
    _fetchInProgress = true;
    _isLoadingReminders = true;
    _lastFetchTime = now;
    _apiError = '';
    notifyListeners();
    
    debugPrint('🚀 Starting fetchInitialData execution');
    try {
      _reminders = await _reminderService.getReminders();
      debugPrint('✅ Received ${_reminders.length} reminders from service');
      // Schedule notifications for all reminders (only on mobile)
      if (!kIsWeb) {
        await _scheduleAllReminders(_reminders);
      }
    } catch (e) {
      _apiError = e.toString();
      debugPrint('❌ Error fetching initial data: $_apiError');
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('❌ Authentication error detected in fetchInitialData, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors as they should be handled by the interceptor
        _apiError = ''; // Clear the error message to prevent it from being displayed
      } else {
        _reminders = [];
      }
    } finally {
      _isLoadingReminders = false;
      _fetchInProgress = false;
      notifyListeners();
      debugPrint('🏁 fetchInitialData execution completed');
    }
  }

  /// Schedule notifications for all reminders
  Future<void> _scheduleAllReminders(List<ReminderDetailsModel> reminders) async {
    try {
      // Cancel all existing scheduled notifications first
      await NotificationService().cancelAllNotifications();
      
      // Schedule each reminder
      for (final reminder in reminders) {
        await _scheduleReminder(reminder);
      }
      
      debugPrint('✅ Scheduled ${reminders.length} reminders');
    } catch (e) {
      debugPrint('❌ Error scheduling reminders: $e');
    }
  }

  /// Schedule a single reminder notification
  Future<void> _scheduleReminder(ReminderDetailsModel reminder) async {
    try {
      // Parse the reminder time
      final timeParts = reminder.reminderTime.split(' ');
      if (timeParts.length != 2) return;
      
      final time = timeParts[0].split(':');
      if (time.length != 2) return;
      
      final hour = int.tryParse(time[0]);
      final minute = int.tryParse(time[1]);
      final isPM = timeParts[1].toUpperCase() == 'PM';
      
      if (hour == null || minute == null) return;
      
      // Convert to 24-hour format
      int finalHour = hour;
      if (isPM && hour != 12) {
        finalHour = hour + 12;
      } else if (!isPM && hour == 12) {
        finalHour = 0;
      }
      
      // Create the scheduled date time (using nextReminderDate as the date)
      final scheduledDateTime = DateTime(
        reminder.nextReminderDate.year,
        reminder.nextReminderDate.month,
        reminder.nextReminderDate.day,
        finalHour,
        minute,
      );
      
      // Only schedule if the time is in the future
      if (scheduledDateTime.isAfter(DateTime.now())) {
        await NotificationService().scheduleNotification(
          id: reminder.id,
          title: reminder.titleName,
          body: reminder.description,
          scheduledDateTime: scheduledDateTime,
        );
        
        debugPrint('✅ Scheduled reminder: ${reminder.titleName} for ${scheduledDateTime.toString()}');
      } else {
        debugPrint('ℹ️ Skipping reminder ${reminder.titleName} as it\'s in the past');
      }
    } catch (e) {
      debugPrint('❌ Error scheduling reminder ${reminder.titleName}: $e');
    }
  }

  Future<void> fetchReminderTypes() async {
    if (_reminderTypes.isNotEmpty) return;
    _isLoadingTypes = true;
    notifyListeners();
    try {
      _reminderTypes = await _reminderService.getReminderTypes();
    } catch (e) {
      _apiError = e.toString();
      debugPrint('Error fetching reminder types: $_apiError');
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('Authentication error detected in fetchReminderTypes, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors
        _apiError = ''; // Clear the error message
      }
    } finally {
      _isLoadingTypes = false;
      notifyListeners();
    }
  }

  Future<void> fetchReminders({bool forceRefresh = false}) async {
    // If forceRefresh is true, bypass the debounce and in-progress checks
    if (forceRefresh) {
      _fetchInProgress = false;
      _lastFetchTime = DateTime.fromMillisecondsSinceEpoch(0);
    }
    
    await fetchInitialData();
  }

  Future<void> searchUsers(String key) async {
    if (key.isEmpty) {
      _searchedUsers = [];
      notifyListeners();
      return;
    }
    _isSearchingUsers = true;
    _apiError = '';
    notifyListeners();
    try {
      _searchedUsers = await _reminderService.searchUsers(key);
      // Remove any potential duplicates from search results
      final Set<String> uniqueUserIds = {};
      _searchedUsers.removeWhere((user) {
        if (uniqueUserIds.contains(user.userId)) {
          return true; // Remove duplicate
        }
        uniqueUserIds.add(user.userId);
        return false; // Keep unique user
      });
    } catch (e) {
      _apiError = e.toString();
      debugPrint(_apiError);
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('Authentication error detected in searchUsers, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors
        _apiError = ''; // Clear the error message
      }
    } finally {
      _isSearchingUsers = false;
      notifyListeners();
    }
  }

  void clearUserSearch() {
    _searchedUsers = [];
    notifyListeners();
  }

  Future<bool> updateReminder({
    required int id,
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
    _isSubmitting = true;
    _apiError = '';
    notifyListeners();
    try {
      final bool success = await _reminderService.editReminder(
        id: id,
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
        // Refresh the reminders list with force refresh to bypass debounce
        await fetchReminders(forceRefresh: true);
      }
      
      return success;
    } catch (e) {
      _apiError = e.toString();
      debugPrint('Error updating reminder: $_apiError');
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('Authentication error detected in updateReminder, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors
        _apiError = ''; // Clear the error message
      }
      
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteReminder({required int id}) async {
    _isSubmitting = true;
    _apiError = '';
    notifyListeners();
    try {
      final bool success = await _reminderService.deleteReminder(id);
      
      if (success) {
        // Refresh the reminders list with force refresh to bypass debounce
        await fetchReminders(forceRefresh: true);
      }
      
      return success;
    } catch (e) {
      _apiError = e.toString();
      debugPrint('Error deleting reminder: $_apiError');
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('Authentication error detected in deleteReminder, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors
        _apiError = ''; // Clear the error message
      }
      
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> addReminder({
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
    _isSubmitting = true;
    _apiError = '';
    notifyListeners();
    try {
      final bool success = await _reminderService.addReminder(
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
        // Refresh the reminders list with force refresh to bypass debounce
        await fetchReminders(forceRefresh: true);
      }
      
      return success;
    } catch (e) {
      _apiError = e.toString();
      debugPrint('Error adding reminder: $_apiError');
      
      // Check if error is due to authentication issues
      if (_apiError.contains('401') || _apiError.contains('Unauthorized') || _apiError.contains('token')) {
        debugPrint('Authentication error detected in addReminder, token expiration should be handled by AuthInterceptor');
        // Don't set the error message for authentication errors
        _apiError = ''; // Clear the error message
      }
      
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}