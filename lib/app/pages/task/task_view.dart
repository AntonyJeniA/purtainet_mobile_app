// lib/app/pages/task/task_view.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/models/user_list_model.dart';
import 'package:purta_i_net/app/models/reminder_details_model.dart';
import '../../providers/task_provider.dart';
import '../../widgets/floating_label_field.dart';
import '../../widgets/success_screen.dart';

// Reusable right-side slide-over (Kanban-like)
Future<T?> openRightSlideOver<T>(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  final theme = Theme.of(context);
  final width = MediaQuery.sizeOf(context).width;
  final panelWidth =
      width > 1400 ? 560.0 : (width > 900 ? 520.0 : width * 0.96);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black45,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, __) {
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: panelWidth,
            height: double.infinity,
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 24, color: Colors.black26)
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color:
                          theme.colorScheme.primaryContainer.withOpacity(0.6),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(title,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.close),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Body
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, anim, _, child) {
      final offset = Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
          .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
      return SlideTransition(position: offset, child: child);
    },
  );
}

class TaskView extends StatefulWidget {
  const TaskView({super.key});
  @override
  State<TaskView> createState() => _TaskViewState();
}

class _TaskViewState extends State<TaskView> {
  @override
  void initState() {
    super.initState();
    // Data is now loaded by ShellRouteWrapper, no need to call here
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        return Scaffold(
          appBar: isMobile
              ? null
              : AppBar(
                  title: const Text("",
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text("Add Reminder"),
                        onPressed: () async {
                          debugPrint('➕ Add Reminder button pressed');
                          final result = await showDialog<bool>(
                            context: context,
                            builder: (_) => const AddTaskDialog(),
                          );
                          if (result == true) {
                            taskProvider.fetchReminders(forceRefresh: true);
                          }
                        },
                      ),
                    )
                  ],
                ),
          floatingActionButton: isMobile
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    debugPrint('➕ Add Reminder button pressed');
                    final result = await showDialog<bool>(
                      context: context,
                      builder: (_) => const AddTaskDialog(),
                    );
                    if (result == true) {
                      taskProvider.fetchReminders(forceRefresh: true);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text("Add Reminder"),
                )
              : null,
          body: Column(
            children: [
              SizedBox(height: isMobile ? 8 : 20),
              Expanded(
                child: taskProvider.isLoadingReminders
                    ? const Center(child: CircularProgressIndicator())
                    : taskProvider.reminders.isEmpty
                        ? const Center(child: Text("No Reminders Found."))
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              int cols = 1;
                              if (width >= 1400)
                                cols = 4;
                              else if (width >= 1100)
                                cols = 3;
                              else if (width >= 800)
                                cols = 2;
                              else
                                cols = 1;
                              return RefreshIndicator(
                                onRefresh: () {
                                  debugPrint('🔄 Pull-to-refresh triggered');
                                  return taskProvider.fetchReminders(
                                      forceRefresh: true);
                                },
                                child: GridView.builder(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: width >= 800 ? 2.2 : 1.8,
                                  ),
                                  itemCount: taskProvider.reminders.length,
                                  itemBuilder: (context, index) {
                                    final reminder =
                                        taskProvider.reminders[index];
                                    return ReminderTile(reminder: reminder);
                                  },
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ReminderTile extends StatelessWidget {
  const ReminderTile({super.key, required this.reminder});
  final ReminderDetailsModel reminder;

  // Calculate which date should be displayed based on current date and time
  DateTime _getDisplayDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final fromDate = DateTime(
      reminder.fromDate.year,
      reminder.fromDate.month,
      reminder.fromDate.day,
    );
    final toDate = DateTime(
      reminder.toDate.year,
      reminder.toDate.month,
      reminder.toDate.day,
    );

    // Parse the reminder time
    TimeOfDay? reminderTime;
    try {
      final timeFormat = DateFormat('hh:mm a', 'en_US');
      final parsedTime = timeFormat.parse(reminder.reminderTime.trim());
      reminderTime =
          TimeOfDay(hour: parsedTime.hour, minute: parsedTime.minute);
    } catch (e) {
      // If parsing fails, use a default time
      reminderTime = const TimeOfDay(hour: 9, minute: 0);
    }

    // If today is before the from date, show from date
    if (today.isBefore(fromDate)) {
      return reminder.fromDate;
    }

    // If today is between from and to date
    if ((today.isAtSameMomentAs(fromDate) || today.isAfter(fromDate)) &&
        (today.isAtSameMomentAs(toDate) || today.isBefore(toDate))) {
      // Check if today's reminder time has passed
      final todayReminderDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        reminderTime.hour,
        reminderTime.minute,
      );

      // If the reminder time has passed today, show tomorrow
      if (now.isAfter(todayReminderDateTime)) {
        final tomorrow = today.add(const Duration(days: 1));

        // But only if tomorrow is still within the to date range
        if (tomorrow.isAtSameMomentAs(toDate) || tomorrow.isBefore(toDate)) {
          return tomorrow;
        }
      }

      // Otherwise show today
      return today;
    }

    // If today is after to date, show next reminder date
    return reminder.nextReminderDate;
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final tileColor = reminder.isCompleted ? Colors.green : Colors.blue;
    final displayDate = _getDisplayDate();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await showDialog(
            context: context,
            builder: (_) =>
                AddTaskDialog(reminderToEdit: reminder, isViewOnly: true),
          );
        },
        child: Container(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(
            color: tileColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title with better styling
                      Text(
                        reminder.titleName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Reminder Time with Alarm Icon
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: tileColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.alarm,
                              size: 16,
                              color: tileColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              reminder.reminderTime,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: tileColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Next Reminder Date with Calendar Icon
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Next: ${DateFormat('MMM dd, yyyy').format(reminder.nextReminderDate)}',
                              style: TextStyle(
                                color: Theme.of(context).textTheme.bodySmall?.color,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Description
                      if (reminder.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          reminder.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // Reminder Type Badge
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tileColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          reminder.reminderTypeName ?? 'Reminder',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: tileColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'view') {
                    await showDialog(
                      context: context,
                      builder: (_) => AddTaskDialog(
                          reminderToEdit: reminder, isViewOnly: true),
                    );
                  } else if (value == 'edit') {
                    final result = await showDialog<bool>(
                      context: context,
                      builder: (_) => AddTaskDialog(reminderToEdit: reminder),
                    );
                    if (result == true) {
                      taskProvider.fetchReminders(forceRefresh: true);
                    }
                  } else if (value == 'delete') {
                    final confirmDelete = await showDialog<bool>(
                      context: context,
                      builder: (BuildContext context) => AlertDialog(
                        title: Row(
                          children: [
                            const Expanded(child: Text('Confirm Delete')),
                            IconButton(
                              tooltip: 'Close',
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  Navigator.of(context).maybePop(false),
                            ),
                          ],
                        ),
                        content: const Text(
                            'Are you sure you want to delete this reminder?'),
                        actions: <Widget>[
                          TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (confirmDelete == true && context.mounted) {
                      // Store reminder details before deletion
                      final reminderTitle = reminder.titleName;
                      final reminderDate = reminder.nextReminderDate;

                      debugPrint(
                          '🗑️ Attempting to delete reminder: $reminderTitle');
                      final success =
                          await taskProvider.deleteReminder(id: reminder.id);
                      debugPrint('🗑️ Delete result: $success');

                      if (success) {
                        debugPrint('✅ Delete successful');

                        // Refresh list
                        await taskProvider.fetchReminders(forceRefresh: true);

                        // Show a styled snackbar for delete (context issues prevent full screen)
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.delete_outline,
                                        color: Colors.white, size: 24),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('Reminder Deleted!',
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Text('Deleted: $reminderTitle',
                                            style:
                                                const TextStyle(fontSize: 13)),
                                        Text(
                                            'Was scheduled: ${DateFormat('MMM dd, yyyy').format(reminderDate)}',
                                            style:
                                                const TextStyle(fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              backgroundColor: Colors.red.shade400,
                              duration: const Duration(seconds: 3),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              margin: const EdgeInsets.all(16),
                            ),
                          );
                        }
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(
                                "Failed to delete reminder: ${taskProvider.apiError}"),
                            backgroundColor: Colors.red));
                      }
                    }
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                      value: 'view',
                      child: ListTile(
                          leading: Icon(Icons.visibility),
                          title: Text('View'))),
                  const PopupMenuItem<String>(
                      value: 'edit',
                      child: ListTile(
                          leading: Icon(Icons.edit), title: Text('Edit'))),
                  const PopupMenuItem<String>(
                      value: 'delete',
                      child: ListTile(
                          leading: Icon(Icons.delete), title: Text('Delete'))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddTaskDialog extends StatefulWidget {
  final ReminderDetailsModel? reminderToEdit;
  final bool isViewOnly;
  // Panel mode (web inline panel). When true, do not wrap in Dialog and use callback to close.
  final bool usePanelScaffold;
  final ValueChanged<bool>? onPanelResult; // true if created/updated
  const AddTaskDialog(
      {super.key,
      this.reminderToEdit,
      this.isViewOnly = false,
      this.usePanelScaffold = false,
      this.onPanelResult});
  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final userSearchController = TextEditingController();
  final fromDateController = TextEditingController();
  final toDateController = TextEditingController();
  final nextReminderDateController = TextEditingController();
  final timeController = TextEditingController();
  final remindMeOnController = TextEditingController();

  String? _selectedReminderTypeCode;
  ReminderUser? _selectedUser;
  List<ReminderUser> _selectedUsers = [];
  bool _isProgrammaticUpdate = false;
  DateTime _selectedFromDate = DateTime.now();
  DateTime? _selectedToDate;
  DateTime _selectedNextReminderDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  late final bool isEditMode;
  bool _isSmsNotify = false;
  bool _isEmailNotify = false;
  bool _isWebNotify = false;

  // For validation error display
  String? _validationError;

  // For keyboard navigation in user search
  int _selectedUserIndex = -1;
  final FocusNode _userSearchFocusNode = FocusNode();

  // For animated hints
  Timer? _reminderTypeHintTimer;
  Timer? _userSearchHintTimer;
  int _reminderTypeHintIndex = 0;
  int _userSearchHintIndex = 0;
  String _currentReminderTypeHint = 'e.g. select a reminder type';
  String _currentUserSearchHint = 'e.g. type to search for a user';

  final List<String> _reminderTypeHints = [
    'e.g. select a reminder type',
    'Choose reminder category',
    'Pick a reminder type',
  ];

  final List<String> _userSearchHints = [
    'e.g. type to search for a user',
    'Search by user name',
    'Find a user',
  ];

  @override
  void initState() {
    super.initState();
    isEditMode = widget.reminderToEdit != null;

    // --- THIS IS THE KEY CHANGE ---
    // Fetch the types only when the dialog is opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TaskProvider>(context, listen: false).fetchReminderTypes();
    });

    // Add listener for user search
    if (!widget.isViewOnly) {
      userSearchController.addListener(() {
        final taskProvider = Provider.of<TaskProvider>(context, listen: false);
        // Only trigger search if the text change is due to user typing, not programmatic update
        if (!_isProgrammaticUpdate) {
          taskProvider.searchUsers(userSearchController.text);
        }
      });
    }

    // Start animated hints
    if (!widget.isViewOnly) {
      _startReminderTypeHintAnimation();
      _startUserSearchHintAnimation();
    }

    if (isEditMode) {
      _prefillDataForEditOrView();
    } else {
      fromDateController.text =
          DateFormat('yyyy-MM-dd').format(_selectedFromDate);
      nextReminderDateController.text =
          DateFormat('yyyy-MM-dd').format(_selectedNextReminderDate);
      // Move time formatting to didChangeDependencies to avoid context issues
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          timeController.text = _selectedTime.format(context);
        }
      });
    }
  }

  void _prefillDataForEditOrView() {
    final reminder = widget.reminderToEdit!;
    titleController.text = reminder.titleName;
    descriptionController.text = reminder.description;

    // Handle multiple users for prefill
    _isProgrammaticUpdate = true;
    if (reminder.reminderForCode.contains(',')) {
      // Multiple users case
      final userIds = reminder.reminderForCode.split(',');
      final userNames =
          (reminder.reminderForName ?? reminder.reminderForCode).split(',');
      _selectedUsers = [];
      final Set<String> addedUserIds = {};

      for (int i = 0; i < userIds.length; i++) {
        final userId = userIds[i].trim();
        // Skip if user already added (prevent duplicates)
        if (addedUserIds.contains(userId)) continue;

        addedUserIds.add(userId);
        final userName = i < userNames.length ? userNames[i].trim() : userId;
        _selectedUsers.add(ReminderUser(userId: userId, userName: userName));
      }
      // Remove any potential duplicates
      final Set<String> uniqueUserIds = {};
      _selectedUsers.removeWhere((user) {
        if (uniqueUserIds.contains(user.userId)) {
          return true; // Remove duplicate
        }
        uniqueUserIds.add(user.userId);
        return false; // Keep unique user
      });

      // Create a list of unique usernames for display
      final Set<String> uniqueUserNames = {};
      final List<String> uniqueUserNamesList = [];
      for (final u in _selectedUsers) {
        if (!uniqueUserNames.contains(u.userName)) {
          uniqueUserNames.add(u.userName);
          uniqueUserNamesList.add(u.userName);
        }
      }
      userSearchController.text = uniqueUserNamesList.join(', ');
    } else {
      // Single user case
      _selectedUser = ReminderUser(
        userId: reminder.reminderForCode,
        userName: reminder.reminderForName ?? reminder.reminderForCode,
      );
      userSearchController.text = _selectedUser!.userName;
    }
    _isProgrammaticUpdate = false;

    // Parse the time first to check if reminder has passed
    final rawTime = (reminder.reminderTime).trim();
    final parsed = _parseTimeString(rawTime);
    if (parsed != null) {
      _selectedTime = parsed;
      timeController.text = _formatTimeOfDay(_selectedTime);
    } else {
      // Fallback: show raw string so user at least sees something
      timeController.text = rawTime;
      debugPrint(
          "Could not parse time: ${reminder.reminderTime}. Showing raw value.");
    }

    // Check if the reminder date/time has already passed
    final now = DateTime.now();
    final reminderDateTime = DateTime(
      reminder.nextReminderDate.year,
      reminder.nextReminderDate.month,
      reminder.nextReminderDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    // If reminder has passed, adjust dates to tomorrow or next valid date
    if (reminderDateTime.isBefore(now)) {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowDate =
          DateTime(tomorrow.year, tomorrow.month, tomorrow.day);

      // Update from date to tomorrow
      _selectedFromDate = tomorrowDate;
      _selectedNextReminderDate = tomorrowDate;

      // If there's a to date, extend it by the same number of days
      if (reminder.toDate != null) {
        final daysDifference =
            reminder.toDate.difference(reminder.fromDate).inDays;
        _selectedToDate = tomorrowDate.add(Duration(days: daysDifference));
      } else {
        _selectedToDate = reminder.toDate;
      }

      debugPrint('⏰ Reminder time has passed. Adjusted dates to tomorrow.');
    } else {
      // Use original dates if reminder hasn't passed yet
      _selectedFromDate = reminder.fromDate;
      _selectedToDate = reminder.toDate;
      _selectedNextReminderDate = reminder.nextReminderDate;
    }

    fromDateController.text =
        DateFormat('yyyy-MM-dd').format(_selectedFromDate);
    if (_selectedToDate != null) {
      toDateController.text = DateFormat('yyyy-MM-dd').format(_selectedToDate!);
    }
    nextReminderDateController.text =
        DateFormat('yyyy-MM-dd').format(_selectedNextReminderDate);

    remindMeOnController.text = reminder.remindMeOn.toString();
    _selectedReminderTypeCode = reminder.reminderType;
    _isSmsNotify = reminder.isSmsNotify;
    _isEmailNotify = reminder.isEmailNotify;
    _isWebNotify = reminder.isWebNotify;
  }

  // Try multiple common formats from API/backends
  TimeOfDay? _parseTimeString(String value) {
    if (value.isEmpty) return null;
    final List<DateFormat> fmts = [
      DateFormat('hh:mm a', 'en_US'), // 10:30 AM
      DateFormat('h:mm a', 'en_US'), // 9:05 PM
      DateFormat('HH:mm'), // 21:05
      DateFormat('HH:mm:ss'), // 21:05:00
    ];
    for (final fmt in fmts) {
      try {
        final dt = fmt.parseStrict(value);
        return TimeOfDay.fromDateTime(dt);
      } catch (_) {}
    }
    // Handle cases like "10:30AM" without space
    final compact = value.replaceAll(RegExp(r"\s+"), "");
    for (final alt in [
      DateFormat('hh:mma', 'en_US'),
      DateFormat('h:mma', 'en_US'),
    ]) {
      try {
        final dt = alt.parseStrict(compact);
        return TimeOfDay.fromDateTime(dt);
      } catch (_) {}
    }
    return null;
  }

  // Format TimeOfDay without relying on BuildContext/Localizations
  String _formatTimeOfDay(TimeOfDay t) {
    final dt = DateTime(2000, 1, 1, t.hour, t.minute);
    return DateFormat('hh:mm a', 'en_US').format(dt);
  }

  void _startReminderTypeHintAnimation() {
    _reminderTypeHintTimer =
        Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted && _selectedReminderTypeCode == null) {
        setState(() {
          _reminderTypeHintIndex =
              (_reminderTypeHintIndex + 1) % _reminderTypeHints.length;
          _currentReminderTypeHint = _reminderTypeHints[_reminderTypeHintIndex];
        });
      }
    });
  }

  void _startUserSearchHintAnimation() {
    _userSearchHintTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (mounted && userSearchController.text.isEmpty) {
        setState(() {
          _userSearchHintIndex =
              (_userSearchHintIndex + 1) % _userSearchHints.length;
          _currentUserSearchHint = _userSearchHints[_userSearchHintIndex];
        });
      }
    });
  }

  @override
  void dispose() {
    _reminderTypeHintTimer?.cancel();
    _userSearchHintTimer?.cancel();
    titleController.dispose();
    descriptionController.dispose();
    userSearchController.dispose();
    fromDateController.dispose();
    toDateController.dispose();
    nextReminderDateController.dispose();
    timeController.dispose();
    remindMeOnController.dispose();
    _userSearchFocusNode.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<TaskProvider>(context, listen: false).clearUserSearch();
      }
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget formBody(TaskProvider taskProvider) {
      return Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.isViewOnly
                            ? "View Reminder"
                            : (isEditMode ? "Edit Reminder" : "Add Reminder"),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        if (widget.usePanelScaffold) {
                          widget.onPanelResult?.call(false);
                        } else {
                          Navigator.of(context).maybePop();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildReminderTypeDropdown(taskProvider),
                const SizedBox(height: 12),
                _buildReminderForTypeDropdown(),
                const SizedBox(height: 12),
                _buildUserSearch(taskProvider),
                if (taskProvider.searchedUsers.isNotEmpty && !widget.isViewOnly)
                  _buildUserResultsList(taskProvider),
                const SizedBox(height: 12),
                _buildTextField(
                    controller: titleController, label: "Title Name"),
                const SizedBox(height: 12),
                _buildTextField(
                    controller: descriptionController,
                    label: "Description",
                    maxLines: 3),
                const SizedBox(height: 12),
                _buildDatePicker(
                  controller: fromDateController,
                  label: "Select From Date",
                  onSelect: (date) {
                    setState(() {
                      _selectedFromDate = date;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildDatePicker(
                  controller: toDateController,
                  label: "Select To Date",
                  isOptional: false,
                  onSelect: (date) {
                    setState(() {
                      _selectedToDate = date;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildDatePicker(
                  controller: nextReminderDateController,
                  label: "Select Next Reminder Date",
                  onSelect: (date) {
                    setState(() {
                      _selectedNextReminderDate = date;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildTimePicker(),
                const SizedBox(height: 12),
                _buildNumberField(
                  controller: remindMeOnController,
                  label: "Remind Me On Days Before",
                ),
                const SizedBox(height: 12),
                _buildCheckboxRow(),
                const SizedBox(height: 16),

                // Validation Error Display
                if (_validationError != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      border: Border.all(color: Colors.red.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: Colors.red.shade700, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _validationError!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          color: Colors.red.shade700,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            setState(() {
                              _validationError = null;
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                Align(
                  alignment: Alignment.centerRight,
                  child: widget.isViewOnly
                      ? TextButton(
                          onPressed: () {
                            if (widget.usePanelScaffold) {
                              widget.onPanelResult?.call(false);
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                          child: const Text("Close"),
                        )
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: taskProvider.isSubmitting
                              ? null
                              : _validateAndSubmitTask,
                          child: taskProvider.isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.0,
                                  ),
                                )
                              : Text(isEditMode
                                  ? "Update Reminder"
                                  : "Create Reminder"),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Consumer<TaskProvider>(
      builder: (context, taskProvider, child) {
        if (widget.usePanelScaffold) {
          // Inline panel mode (web)
          return formBody(taskProvider);
        }
        // Default dialog mode (mobile or when used as dialog)
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: formBody(taskProvider),
        );
      },
    );
  }

  Widget _buildReminderTypeDropdown(TaskProvider taskProvider) {
    bool hasLoadedTypes = taskProvider.reminderTypes.isNotEmpty;
    final bool valueExists = hasLoadedTypes &&
        taskProvider.reminderTypes
            .any((type) => type.code == _selectedReminderTypeCode);
    final theme = Theme.of(context);
    final bool isValid = _selectedReminderTypeCode != null;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        DropdownButtonFormField<String>(
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            labelText: "Reminder Type",
            hintText: taskProvider.isLoadingTypes
                ? "Loading types..."
                : _currentReminderTypeHint,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: const EdgeInsets.only(
              left: 48,
              right: 12,
              top: 16,
              bottom: 16,
            ),
            prefixIcon: const Icon(Icons.category_outlined),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
            errorStyle: const TextStyle(fontSize: 12, height: 0.8),
          ),
          value: valueExists ? _selectedReminderTypeCode : null,
          items: taskProvider.reminderTypes
              .map((type) =>
                  DropdownMenuItem(value: type.code, child: Text(type.name)))
              .toList(),
          onChanged: (widget.isViewOnly || taskProvider.isLoadingTypes)
              ? null
              : (value) => setState(() => _selectedReminderTypeCode = value),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) =>
              value == null ? 'Please select a reminder type' : null,
        ),
        if (!widget.isViewOnly)
          Positioned(
            right: 48,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.center,
              child: isValid
                  ? IgnorePointer(
                      child: const Icon(Icons.check_circle,
                          color: Colors.green, size: 20),
                    )
                  : Tooltip(
                      message: 'Please select a reminder type',
                      preferBelow: false,
                      verticalOffset: 20,
                      padding: const EdgeInsets.all(12),
                      triggerMode: TooltipTriggerMode.tap,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      textStyle: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      child: Icon(Icons.help_outline,
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                          size: 20),
                    ),
            ),
          ),
      ],
    );
  }

  Widget _buildReminderForTypeDropdown() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DropdownButtonFormField<String>(
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            labelText: "Reminder For Type",
            hintText: "e.g. select reminder for type",
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: const EdgeInsets.only(
              left: 48,
              right: 12,
              top: 16,
              bottom: 16,
            ),
            prefixIcon: const Icon(Icons.people_outline),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
          ),
          value: "User",
          items: const [DropdownMenuItem(value: "User", child: Text("User"))],
          onChanged: widget.isViewOnly ? null : (value) {},
        ),
        if (!widget.isViewOnly)
          const Positioned(
            right: 48,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.center,
                child: Icon(Icons.check_circle, color: Colors.green, size: 20),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUserSearch(TaskProvider taskProvider) {
    if (widget.isViewOnly) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          TextFormField(
            readOnly: true,
            controller: userSearchController,
            decoration: InputDecoration(
              labelText: "Reminder For Users",
              prefixIcon: const Icon(Icons.person_search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
            ),
          ),
          const Positioned(
            right: 48,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.center,
                child: Icon(Icons.check_circle, color: Colors.green, size: 20),
              ),
            ),
          ),
        ],
      );
    }

    final theme = Theme.of(context);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        TextFormField(
          controller: userSearchController,
          focusNode: _userSearchFocusNode,
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            labelText: "Reminder For Users",
            hintText: _currentUserSearchHint,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            contentPadding: const EdgeInsets.only(
              left: 48,
              right: 96,
              top: 16,
              bottom: 16,
            ),
            prefixIcon: const Icon(Icons.person_search),
            prefixIconConstraints: const BoxConstraints(minWidth: 48),
            suffixIcon: const Icon(Icons.search),
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
            errorStyle: const TextStyle(fontSize: 12, height: 0.8),
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) {
            // Check if at least one user is selected (either single or multiple selection)
            if (_selectedUsers.isEmpty && _selectedUser == null) {
              return 'Please select at least one user from the search results';
            }
            return null;
          },
          onChanged: (value) {
            setState(() {
              _selectedUser = null;
              _selectedUserIndex = -1;
            });
            // Trigger user search
            taskProvider.searchUsers(value);
          },
        ),
        if (!widget.isViewOnly)
          Builder(builder: (context) {
            final bool isValid =
                _selectedUser != null || _selectedUsers.isNotEmpty;
            final bool showError =
                (_selectedUser == null && _selectedUsers.isEmpty) &&
                    userSearchController.text.isNotEmpty;

            return Positioned(
              right: 48,
              top: 0,
              bottom: showError ? 20 : 0,
              child: Align(
                alignment: Alignment.center,
                child: isValid
                    ? IgnorePointer(
                        child: const Icon(Icons.check_circle,
                            color: Colors.green, size: 20),
                      )
                    : showError
                        ? Tooltip(
                            message:
                                'Please select at least one user from the search results',
                            child: Icon(Icons.cancel,
                                color: theme.colorScheme.error, size: 20),
                          )
                        : Tooltip(
                            message: 'Type to search and select users',
                            preferBelow: false,
                            verticalOffset: 20,
                            padding: const EdgeInsets.all(12),
                            triggerMode: TooltipTriggerMode.tap,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            textStyle: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            child: Icon(Icons.help_outline,
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.5),
                                size: 20),
                          ),
              ),
            );
          }),
        if (taskProvider.isSearchingUsers)
          const Positioned(
            right: 36,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Align(
                alignment: Alignment.center,
                child: Padding(
                  padding: EdgeInsets.all(12.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.0),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildUserResultsList(TaskProvider taskProvider) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxHeight: 250),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: taskProvider.searchedUsers.length,
              itemBuilder: (context, index) {
                final user = taskProvider.searchedUsers[index];
                final isSelected =
                    _selectedUsers.any((u) => u.userId == user.userId) ||
                        (index == _selectedUserIndex &&
                            _selectedUser?.userId == user.userId);

                return ListTile(
                  dense: true,
                  selected: isSelected,
                  selectedTileColor: Colors.blue.shade50,
                  title: Text(user.userName),
                  leading: isSelected
                      ? const Icon(Icons.check_box, color: Colors.blue)
                      : const Icon(Icons.check_box_outline_blank),
                  onTap: () {
                    setState(() {
                      // Check if user is already selected
                      final existingIndex = _selectedUsers
                          .indexWhere((u) => u.userId == user.userId);
                      if (existingIndex >= 0) {
                        // Remove user if already selected
                        _selectedUsers.removeAt(existingIndex);
                      } else {
                        // Add user to selection only if not already present
                        final isAlreadyAdded =
                            _selectedUsers.any((u) => u.userId == user.userId);
                        if (!isAlreadyAdded) {
                          _selectedUsers.add(user);
                        }
                      }
                      // Remove any potential duplicates (double-check)
                      final Set<String> uniqueUserIds = {};
                      _selectedUsers.removeWhere((u) {
                        if (uniqueUserIds.contains(u.userId)) {
                          return true; // Remove duplicate
                        }
                        uniqueUserIds.add(u.userId);
                        return false; // Keep unique user
                      });

                      // Update the search controller text to show selected usernames
                      _isProgrammaticUpdate = true;
                      if (_selectedUsers.isNotEmpty) {
                        // Create a list of unique usernames
                        final Set<String> uniqueUserNames = {};
                        final List<String> uniqueUserNamesList = [];
                        for (final u in _selectedUsers) {
                          if (!uniqueUserNames.contains(u.userName)) {
                            uniqueUserNames.add(u.userName);
                            uniqueUserNamesList.add(u.userName);
                          }
                        }
                        userSearchController.text =
                            uniqueUserNamesList.join(', ');
                      } else {
                        userSearchController.text = '';
                      }
                      _isProgrammaticUpdate = false;
                      // Trigger form validation to clear any previous errors
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          _formKey.currentState?.validate();
                        }
                      });
                      // Don't clear the search results so user can select more users
                      // taskProvider.clearUserSearch();
                      _selectedUserIndex = -1;
                    });
                  },
                );
              },
            ),
          ),
          // Add a close button at the bottom
          Container(
            height: 1,
            color: Colors.grey.shade300,
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                // Close the search results
                Provider.of<TaskProvider>(context, listen: false)
                    .clearUserSearch();
              },
              child: Container(
                padding: const EdgeInsets.all(8.0),
                alignment: Alignment.center,
                child:
                    const Text('Close', style: TextStyle(color: Colors.blue)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
      {required TextEditingController controller,
      required String label,
      int maxLines = 1}) {
    if (widget.isViewOnly) {
      // For view-only mode, use standard TextFormField
      return TextFormField(
        readOnly: true,
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
        ),
      );
    }

    // For edit/add mode, use FloatingLabelField with enhanced UX
    if (maxLines > 1) {
      // For multiline fields (description), use FloatingLabelField
      return FloatingLabelField(
        controller: controller,
        label: label,
        hintText: 'Enter $label',
        animatedHints: [
          'e.g. Describe your reminder here',
          'Add details about this reminder',
          'Enter reminder description',
        ],
        prefixIcon: Icons.description_outlined,
        helpText: 'Enter a detailed description for this reminder',
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter ${label.toLowerCase()}';
          }
          return null;
        },
      );
    }

    return FloatingLabelField(
      controller: controller,
      label: label,
      hintText: 'Enter $label',
      animatedHints: [
        'e.g. ${label.toLowerCase()}',
        'Type your ${label.toLowerCase()} here',
        'Enter ${label.toLowerCase()}',
      ],
      prefixIcon: Icons.title,
      helpText: 'Enter the ${label.toLowerCase()} for this reminder',
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Please enter ${label.toLowerCase()}';
        }
        return null;
      },
    );
  }

  Widget _buildNumberField(
      {required TextEditingController controller, required String label}) {
    if (widget.isViewOnly) {
      return TextFormField(
        readOnly: true,
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0)),
        ),
      );
    }

    return FloatingLabelField(
      controller: controller,
      label: label,
      hintText: 'Enter number of days',
      animatedHints: [
        'e.g. 1 day before',
        'e.g. 3 days before',
        'e.g. 7 days before',
      ],
      prefixIcon: Icons.notifications_active_outlined,
      helpText: 'Number of days before the event to remind you',
      keyboardType: TextInputType.number,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter number of days';
        }
        final number = int.tryParse(value);
        if (number == null || number < 0) {
          return 'Please enter a valid positive number';
        }
        return null;
      },
    );
  }

  Widget _buildDatePicker(
      {required TextEditingController controller,
      required String label,
      required Function(DateTime) onSelect,
      bool isOptional = false}) {
    return FloatingLabelField(
      controller: controller,
      label: label,
      hintText: 'Select date',
      readOnly: true, // Always read-only for date picker
      animatedHints: [
        'Click to select date',
        'Choose a date',
        'Pick a date',
      ],
      prefixIcon: Icons.calendar_today_outlined,
      helpText:
          isOptional ? 'Optional: Select a date' : 'Click to select a date',
      onTap: widget.isViewOnly
          ? null
          : () async {
              DateTime? pickedDate = await showDatePicker(
                context: context,
                initialDate: _selectedFromDate,
                firstDate: DateTime(2015),
                lastDate: DateTime(2125),
              );
              if (pickedDate != null) {
                onSelect(pickedDate);
                controller.text = DateFormat('yyyy-MM-dd').format(pickedDate);
              }
            },
      suffixIcon: widget.isViewOnly
          ? null
          : IconButton(
              icon: const Icon(Icons.event),
              onPressed: () async {
                DateTime? pickedDate = await showDatePicker(
                  context: context,
                  initialDate: _selectedFromDate,
                  firstDate: DateTime(2015),
                  lastDate: DateTime(2125),
                );
                if (pickedDate != null) {
                  onSelect(pickedDate);
                  controller.text = DateFormat('yyyy-MM-dd').format(pickedDate);
                }
              },
            ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return isOptional ? null : 'Please select a date';
        }
        return null;
      },
    );
  }

  Widget _buildTimePicker() {
    return FloatingLabelField(
      controller: timeController,
      label: "Time",
      hintText: 'Select time',
      readOnly: true, // Always read-only for time picker
      animatedHints: [
        'Click to select time',
        'Choose a time',
        'Pick a time',
      ],
      prefixIcon: Icons.access_time_rounded,
      helpText: 'Click to select the reminder time',
      onTap: widget.isViewOnly
          ? null
          : () async {
              TimeOfDay? pickedTime = await _showCustomTimePicker();
              if (pickedTime != null) {
                setState(() => _selectedTime = pickedTime);
                timeController.text = pickedTime.format(context);
              }
            },
      suffixIcon: widget.isViewOnly
          ? null
          : IconButton(
              icon: const Icon(Icons.schedule),
              onPressed: () async {
                TimeOfDay? pickedTime = await _showCustomTimePicker();
                if (pickedTime != null) {
                  setState(() => _selectedTime = pickedTime);
                  timeController.text = pickedTime.format(context);
                }
              },
            ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please select a time';
        }
        return null;
      },
    );
  }

  Future<TimeOfDay?> _showCustomTimePicker() async {
    final theme = Theme.of(context);
    return await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: theme.copyWith(
            timePickerTheme: TimePickerThemeData(
              backgroundColor: theme.dialogBackgroundColor,
              hourMinuteTextColor: theme.colorScheme.onSurface,
              hourMinuteColor: theme.colorScheme.surface,
              dayPeriodTextColor: MaterialStateColor.resolveWith((states) {
                if (states.contains(MaterialState.selected)) {
                  return theme
                      .colorScheme.onPrimary; // White text when selected
                }
                return theme.colorScheme.onSurface
                    .withOpacity(0.6); // Gray when not selected
              }),
              dayPeriodColor: MaterialStateColor.resolveWith((states) {
                if (states.contains(MaterialState.selected)) {
                  return theme
                      .colorScheme.primary; // Dark background when selected
                }
                return theme
                    .colorScheme.surface; // Light background when not selected
              }),
              dayPeriodBorderSide: BorderSide(
                color: theme.colorScheme.outline,
                width: 1,
              ),
              dialHandColor: theme.colorScheme.primary,
              dialBackgroundColor: theme.colorScheme.surface,
              dialTextColor: MaterialStateColor.resolveWith((states) {
                if (states.contains(MaterialState.selected)) {
                  return theme.colorScheme.onPrimary;
                }
                return theme.colorScheme.onSurface;
              }),
              entryModeIconColor: theme.colorScheme.onSurface,
              helpTextStyle: theme.textTheme.labelSmall,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Widget _buildCheckboxRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildCheckbox(
            label: "Sms Notify",
            value: _isSmsNotify,
            onChanged: (val) => setState(() => _isSmsNotify = val!)),
        _buildCheckbox(
            label: "Email Notify",
            value: _isEmailNotify,
            onChanged: (val) => setState(() => _isEmailNotify = val!)),
        _buildCheckbox(
            label: "Web Notify",
            value: _isWebNotify,
            onChanged: (val) => setState(() => _isWebNotify = val!)),
      ],
    );
  }

  Widget _buildCheckbox(
      {required String label,
      required bool value,
      required Function(bool?) onChanged}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        Checkbox(
          value: value,
          onChanged: widget.isViewOnly ? null : onChanged,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  // Helper function to compare dates (ignoring time)
  bool _isSameDate(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  Future<void> _validateAndSubmitTask() async {
    // Clear any previous validation errors
    setState(() {
      _validationError = null;
    });

    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();

      // Skip time validation when editing (only validate when creating)
      if (!isEditMode) {
        // Validate that From Date is not in the past
        final fromDateOnly = DateTime(
          _selectedFromDate.year,
          _selectedFromDate.month,
          _selectedFromDate.day,
        );
        final todayOnly = DateTime(now.year, now.month, now.day);

        if (fromDateOnly.isBefore(todayOnly)) {
          setState(() {
            _validationError =
                'From Date cannot be in the past. Please select today or a future date.';
          });
          return; // Stop submission
        }

        // If From Date is TODAY, validate that the time is not in the past
        if (fromDateOnly.isAtSameMomentAs(todayOnly)) {
          final fromDateTime = DateTime(
            _selectedFromDate.year,
            _selectedFromDate.month,
            _selectedFromDate.day,
            _selectedTime.hour,
            _selectedTime.minute,
          );

          if (fromDateTime.isBefore(now)) {
            setState(() {
              _validationError =
                  'Time cannot be in the past for today\'s date. Please select a future time.';
            });
            return; // Stop submission
          }
        }

        // Validate that reminder date/time is not in the past
        final reminderDateTime = DateTime(
          _selectedNextReminderDate.year,
          _selectedNextReminderDate.month,
          _selectedNextReminderDate.day,
          _selectedTime.hour,
          _selectedTime.minute,
        );

        if (reminderDateTime.isBefore(now)) {
          setState(() {
            _validationError =
                'Next reminder date and time cannot be in the past. Please select a future date/time.';
          });
          return; // Stop submission
        }
      } // End of !isEditMode validation block

      // Validate that To Date is not before From Date (applies to both create and edit)
      if (_selectedToDate != null) {
        final fromDateOnly = DateTime(
          _selectedFromDate.year,
          _selectedFromDate.month,
          _selectedFromDate.day,
        );
        final toDateOnly = DateTime(
          _selectedToDate!.year,
          _selectedToDate!.month,
          _selectedToDate!.day,
        );

        if (toDateOnly.isBefore(fromDateOnly)) {
          setState(() {
            _validationError = 'To Date cannot be before From Date.';
          });
          return; // Stop submission
        }
      }

      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      final remindDays = int.tryParse(remindMeOnController.text) ?? 0;

      // Get the list of selected user IDs (ensure no duplicates)
      List<String> selectedUserIds = [];
      if (_selectedUsers.isNotEmpty) {
        final Set<String> uniqueUserIds = {};
        for (final user in _selectedUsers) {
          if (!uniqueUserIds.contains(user.userId)) {
            uniqueUserIds.add(user.userId);
            selectedUserIds.add(user.userId);
          }
        }
      } else if (_selectedUser != null) {
        selectedUserIds = [_selectedUser!.userId];
      }

      // Remove any potential duplicates (double-check)
      selectedUserIds = selectedUserIds.toSet().toList();

      if (isEditMode) {
        // Detect what changed
        final oldReminder = widget.reminderToEdit!;
        List<String> changes = [];

        if (titleController.text != oldReminder.titleName) {
          changes.add('Title updated to "${titleController.text}"');
        }
        if (descriptionController.text != oldReminder.description) {
          changes.add('Description updated');
        }
        if (!_isSameDate(
            _selectedNextReminderDate, oldReminder.nextReminderDate)) {
          changes.add(
              'Date changed to ${DateFormat('MMM dd, yyyy').format(_selectedNextReminderDate)}');
        }
        // Fix time comparison - normalize both times to same format
        final currentTimeFormatted = DateFormat('hh:mm a', 'en_US').format(
            DateTime(2000, 1, 1, _selectedTime.hour, _selectedTime.minute));
        final oldTimeFormatted = oldReminder.reminderTime.trim();
        if (currentTimeFormatted.toLowerCase() !=
            oldTimeFormatted.toLowerCase()) {
          changes.add('Time changed to ${_selectedTime.format(context)}');
        }
        if (_selectedReminderTypeCode != oldReminder.reminderType) {
          changes.add('Reminder type updated');
        }
        if (remindDays != oldReminder.remindMeOn) {
          changes.add('Remind days changed to $remindDays days before');
        }

        bool success = await taskProvider.updateReminder(
          id: widget.reminderToEdit!.id,
          reminderTypeCode: _selectedReminderTypeCode!,
          reminderForCode: selectedUserIds.join(','),
          title: titleController.text,
          description: descriptionController.text,
          fromDate: _selectedFromDate,
          toDate: _selectedToDate,
          nextReminderDate: _selectedNextReminderDate,
          reminderTime: _selectedTime,
          remindMeOn: remindDays,
          isSmsNotify: _isSmsNotify,
          isEmailNotify: _isEmailNotify,
          isWebNotify: _isWebNotify,
        );
        if (success && mounted) {
          // Close the dialog first
          if (widget.usePanelScaffold) {
            widget.onPanelResult?.call(true);
          } else {
            Navigator.pop(context, true);
          }

          // Check if mobile or web
          final isMobile = MediaQuery.of(context).size.width < 600;

          if (isMobile) {
            // Show full-screen success for mobile
            await showSuccessScreen(
              context: context,
              title: changes.isEmpty ? 'No Changes Made' : 'Reminder Updated!',
              subtitle: changes.isEmpty
                  ? 'Everything is already up to date'
                  : '${changes.length} change${changes.length > 1 ? 's' : ''} saved successfully',
              details: changes.isEmpty
                  ? null // Don't show details if no changes
                  : changes.take(3).toList(), // Show max 3 changes
              backgroundColor: changes.isEmpty ? Colors.orange : Colors.blue,
            );
          } else {
            // Show snackbar for web
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        changes.isEmpty
                            ? Icons.info_outline
                            : Icons.check_circle_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            changes.isEmpty
                                ? 'No Changes Made'
                                : 'Reminder Updated!',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (changes.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${changes.length} change${changes.length > 1 ? 's' : ''} saved successfully',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                backgroundColor:
                    changes.isEmpty ? Colors.orange : Colors.blue.shade600,
                duration: const Duration(seconds: 3),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.all(16),
              ),
            );
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content:
                  Text("Failed to update reminder: ${taskProvider.apiError}"),
              backgroundColor: Colors.red));
        }
      } else {
        bool success = await taskProvider.addReminder(
          reminderTypeCode: _selectedReminderTypeCode!,
          reminderForCode: selectedUserIds.join(','),
          title: titleController.text,
          description: descriptionController.text,
          fromDate: _selectedFromDate,
          toDate: _selectedToDate,
          nextReminderDate: _selectedNextReminderDate,
          reminderTime: _selectedTime,
          remindMeOn: remindDays,
          isSmsNotify: _isSmsNotify,
          isEmailNotify: _isEmailNotify,
          isWebNotify: _isWebNotify,
        );
        if (success && mounted) {
          // Close the dialog first
          if (widget.usePanelScaffold) {
            widget.onPanelResult?.call(true);
          } else {
            Navigator.pop(context, true);
          }

          // Check if mobile or web
          final isMobile = MediaQuery.of(context).size.width < 600;

          if (isMobile) {
            // Show full-screen success for mobile
            await showSuccessScreen(
              context: context,
              title: 'Reminder Created!',
              subtitle: 'Your reminder has been set successfully',
              details: [
                'Title: ${titleController.text}',
                'Date: ${DateFormat('MMM dd, yyyy').format(_selectedNextReminderDate)}',
                'Time: ${_selectedTime.format(context)}',
              ],
              backgroundColor: const Color(0xFF00A86B),
            );
          } else {
            // Show snackbar for web
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_outline,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Reminder Created!',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${titleController.text}',
                            style: const TextStyle(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${DateFormat('MMM dd, yyyy').format(_selectedNextReminderDate)} at ${_selectedTime.format(context)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF00A86B),
                duration: const Duration(seconds: 3),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.all(16),
              ),
            );
          }
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content:
                  Text("Failed to create reminder: ${taskProvider.apiError}"),
              backgroundColor: Colors.red));
        }
      }
    }
  }
}


// // lib/app/pages/task/task_view.dart

// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:intl/intl.dart';
// import 'package:provider/provider.dart';
// import 'package:purta_i_net/app/models/user_list_model.dart';
// import 'package:purta_i_net/app/models/reminder_details_model.dart';
// import 'package:purta_i_net/allreminderfunctions.dart';
// import '../../providers/task_provider.dart';

// class TaskView extends StatefulWidget {
//   const TaskView({super.key});
//   @override
//   State<TaskView> createState() => _TaskViewState();
// }

// class _TaskViewState extends State<TaskView> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       Provider.of<TaskProvider>(context, listen: false).fetchReminders();
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Consumer<TaskProvider>(
//       builder: (context, taskProvider, child) {
//         return Scaffold(
//           appBar: AppBar(
//             title: const Text("All Reminders", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), // Slightly smaller title
//             actions: [
//               Padding(
//                 padding: const EdgeInsets.only(right: 16.0),
//                 child: ElevatedButton.icon(
//                   icon: const Icon(Icons.add, size: 20),
//                   label: const Text("Add Reminder"),
//                   onPressed: () async {
//                     debugPrint('➕ Add Reminder button pressed');
//                     final result = await showDialog<bool>(
//                       context: context,
//                       builder: (_) => const AddTaskDialog(),
//                     );
//                     if (result == true) {
//                       debugPrint('🔄 Refreshing reminders after add');
//                       taskProvider.fetchReminders();
//                     }
//                   },
//                 ),
//               )
//             ],
//           ),
//           body: Column(
//             children: [
//               const SizedBox(height: 20),
//               Expanded(
//                 child: taskProvider.isLoadingReminders
//                     ? const Center(child: CircularProgressIndicator())
//                     : taskProvider.reminders.isEmpty
//                         ? const Center(child: Text("No Reminders Found."))
//                         : RefreshIndicator(
//                             onRefresh: () => taskProvider.fetchReminders(), // Added pull-to-refresh
//                             child: ListView.builder(
//                               padding: const EdgeInsets.symmetric(horizontal: 16),
//                               itemCount: taskProvider.reminders.length,
//                               itemBuilder: (context, index) {
//                                 final reminder = taskProvider.reminders[index];
//                                 return ReminderTile(reminder: reminder);
//                               },
//                             ),
//                           ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

// class ReminderTile extends StatelessWidget {
//   const ReminderTile({super.key, required this.reminder});
//   final ReminderDetailsModel reminder;

//   @override
//   Widget build(BuildContext context) {
//     final taskProvider = Provider.of<TaskProvider>(context, listen: false);
//     final tileColor = reminder.isCompleted ? Colors.green : Colors.blue;

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.only(left: 16),
//       decoration: BoxDecoration(
//         color: tileColor.withOpacity(0.2),
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const SizedBox(height: 16),
//                 Text(reminder.titleName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // Smaller title
//                 const SizedBox(height: 8),
//                 Row(
//                   children: [
//                     const Icon(Icons.calendar_today_outlined, size: 14, color: Colors.black54), // Smaller icon
//                     const SizedBox(width: 4),
//                     Expanded( // Allow text to wrap if needed
//                       child: Text(
//                         '${DateFormat.yMMMMd().format(reminder.fromDate)} at ${reminder.reminderTime}',
//                         style: const TextStyle(color: Colors.black54, fontSize: 12), // Smaller text
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 if (reminder.description.isNotEmpty) Text(reminder.description, style: const TextStyle(fontSize: 14)),
//                 const SizedBox(height: 16),
//               ],
//             ),
//           ),
//           PopupMenuButton<String>(
//             onSelected: (value) async {
//               if (value == 'view') {
//                 showDialog(context: context, builder: (_) => AddTaskDialog(reminderToEdit: reminder, isViewOnly: true));
//               } else if (value == 'edit') {
//                 final result = await showDialog<bool>(
//                   context: context,
//                   builder: (_) => AddTaskDialog(reminderToEdit: reminder),
//                 );
//                 if (result == true) {
//                   debugPrint('🔄 Refreshing reminders after edit');
//                   taskProvider.fetchReminders();
//                 }
//               } else if (value == 'delete') {
//                 final confirmDelete = await showDialog<bool>(
//                   context: context,
//                   builder: (BuildContext context) => AlertDialog(
//                     title: Row(
//                       children: [
//                         const Expanded(child: Text('Confirm Delete')),
//                         IconButton(
//                           tooltip: 'Close',
//                           icon: const Icon(Icons.close),
//                           onPressed: () =>
//                               Navigator.of(context).maybePop(false),
//                         ),
//                       ],
//                     ),
//                     content: const Text(
//                         'Are you sure you want to delete this reminder?'),
//                     actions: <Widget>[
//                       TextButton(
//                           onPressed: () => Navigator.of(context).pop(false),
//                           child: const Text('Cancel')),
//                       TextButton(
//                           onPressed: () => Navigator.of(context).pop(true),
//                           child: const Text('Delete')),
//                     ],
//                   ),
//                 );
//                 if (confirmDelete == true) {
//                   debugPrint('🗑️ Deleting reminder and refreshing');
//                   final success =
//                       await taskProvider.deleteReminder(id: reminder.id);
//                   if (success) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                             content: Text("Reminder deleted successfully!"),
//                             backgroundColor: Colors.green));
//                     debugPrint('🔄 Refreshing reminders after delete');
//                     taskProvider.fetchReminders();
//                   } else {
//                     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//                         content: Text(
//                             "Failed to delete reminder: ${taskProvider.apiError}"),
//                         backgroundColor: Colors.red));
//                   }
//                 }
//               }
//             },
//             itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
//               const PopupMenuItem<String>(value: 'view', child: ListTile(leading: Icon(Icons.visibility), title: Text('View'))),
//               const PopupMenuItem<String>(value: 'edit', child: ListTile(leading: Icon(Icons.edit), title: Text('Edit'))),
//               const PopupMenuItem<String>(value: 'delete', child: ListTile(leading: Icon(Icons.delete), title: Text('Delete'))),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }

// class AddTaskDialog extends StatefulWidget {
//   final ReminderDetailsModel? reminderToEdit;
//   final bool isViewOnly;
//   const AddTaskDialog({super.key, this.reminderToEdit, this.isViewOnly = false});
//   @override
//   State<AddTaskDialog> createState() => _AddTaskDialogState();
// }

// class _AddTaskDialogState extends State<AddTaskDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final titleController = TextEditingController();
//   final descriptionController = TextEditingController();
//   final userSearchController = TextEditingController();
//   final fromDateController = TextEditingController();
//   final toDateController = TextEditingController();
//   final nextReminderDateController = TextEditingController();
//   final timeController = TextEditingController();
//   final remindMeOnController = TextEditingController();

//   String? _selectedReminderTypeCode;
//   ReminderUser? _selectedUser;
//   DateTime _selectedFromDate = DateTime.now();
//   DateTime? _selectedToDate;
//   DateTime _selectedNextReminderDate = DateTime.now();
//   TimeOfDay _selectedTime = TimeOfDay.now();
//   late final bool isEditMode;

//   @override
//   void initState() {
//     super.initState();
//     isEditMode = widget.reminderToEdit != null;
//     if (isEditMode) {
//       _prefillDataForEditOrView();
//     } else {
//       fromDateController.text = DateFormat('yyyy-MM-dd').format(_selectedFromDate);
//       nextReminderDateController.text = DateFormat('yyyy-MM-dd').format(_selectedNextReminderDate);
//       timeController.text = _selectedTime.format(context);
//     }
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       Provider.of<TaskProvider>(context, listen: false).fetchReminderTypes();
//     });
//   }

//   Future<void> _prefillDataForEditOrView() async {
//     final reminder = widget.reminderToEdit!;
//     titleController.text = reminder.titleName;
//     descriptionController.text = reminder.description;
//     userSearchController.text = reminder.reminderForCode;
//     _selectedFromDate = reminder.fromDate;
//     _selectedToDate = reminder.toDate;
//     _selectedNextReminderDate = reminder.nextReminderDate;
//     fromDateController.text = DateFormat('yyyy-MM-dd').format(_selectedFromDate);
//     if (_selectedToDate != null) {
//       toDateController.text = DateFormat('yyyy-MM-dd').format(_selectedToDate!);
//     }
//     nextReminderDateController.text = DateFormat('yyyy-MM-dd').format(_selectedNextReminderDate);
//     try {
//       final timeFormat = DateFormat('hh:mm a', 'en_US');
//       final dateTime = timeFormat.parse(reminder.reminderTime);
//       _selectedTime = TimeOfDay.fromDateTime(dateTime);
//       timeController.text = _selectedTime.format(context);
//     } catch (e) {
//       debugPrint("Could not parse time: ${reminder.reminderTime}. Error: $e");
//     }
//     remindMeOnController.text = reminder.remindMeOn.toString();
//     _selectedReminderTypeCode = reminder.reminderType;
//     final users = await ReminderService.searchUsers(reminder.reminderForCode);
//     if (users.isNotEmpty && mounted) {
//       setState(() {
//         _selectedUser = users.first;
//         userSearchController.text = users.first.userName;
//       });
//     } else if (mounted) {
//       setState(() {
//          _selectedUser = ReminderUser(userId: reminder.reminderForCode, userName: reminder.reminderForCode);
//       });
//     }
//   }

//   @override
//   void dispose() {
//     titleController.dispose();
//     descriptionController.dispose();
//     userSearchController.dispose();
//     fromDateController.dispose();
//     toDateController.dispose();
//     nextReminderDateController.dispose();
//     timeController.dispose();
//     remindMeOnController.dispose();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (mounted) {
//         Provider.of<TaskProvider>(context, listen: false).clearUserSearch();
//       }
//     });
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Consumer<TaskProvider>(
//       builder: (context, taskProvider, child) {
//         // --- THIS IS THE MAIN CHANGE FOR RESPONSIVENESS ---
//         return Dialog(
//           // Inset padding makes sure the dialog doesn't touch the screen edges on mobile
//           insetPadding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
//           child: Container(
//             // Constrain the size of the dialog
//             constraints: const BoxConstraints(maxWidth: 500), // Good for web/tablet
//             padding: const EdgeInsets.all(16.0), // Reduced padding
//             child: SingleChildScrollView(
//               child: Form(
//                 key: _formKey,
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Text(widget.isViewOnly ? "View Reminder" : (isEditMode ? "Edit Reminder" : "Add Reminder"), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), // Smaller title
//                     const SizedBox(height: 20),
//                     _buildReminderTypeDropdown(taskProvider),
//                     const SizedBox(height: 10),
//                     _buildReminderForTypeDropdown(),
//                     const SizedBox(height: 10),
//                     _buildUserSearch(taskProvider),
//                     if (taskProvider.searchedUsers.isNotEmpty && !widget.isViewOnly) _buildUserResultsList(taskProvider),
//                     const SizedBox(height: 10),
//                     _buildTextField(controller: titleController, label: "Title Name"),
//                     const SizedBox(height: 10),
//                     _buildTextField(controller: descriptionController, label: "Description", maxLines: 3),
//                     const SizedBox(height: 10),
//                     _buildDatePicker(controller: fromDateController, label: "Select From Date", onSelect: (date) { setState(() { _selectedFromDate = date; }); }),
//                     const SizedBox(height: 10),
//                     _buildDatePicker(controller: toDateController, label: "Select To Date", isOptional: true, onSelect: (date) { setState(() { _selectedToDate = date; }); }),
//                     const SizedBox(height: 10),
//                     _buildDatePicker(controller: nextReminderDateController, label: "Select Next Reminder Date", onSelect: (date) { setState(() { _selectedNextReminderDate = date; }); }),
//                     const SizedBox(height: 10),
//                     _buildTimePicker(),
//                     const SizedBox(height: 10),
//                     _buildNumberField(controller: remindMeOnController, label: "Remind Me On Days Before"),
//                     const SizedBox(height: 20),
//                     Align(
//                       alignment: Alignment.centerRight,
//                       child: widget.isViewOnly
//                           ? TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text("Close"))
//                           : ElevatedButton(
//                               onPressed: taskProvider.isSubmitting ? null : _validateAndSubmitTask,
//                               child: taskProvider.isSubmitting
//                                   ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.0))
//                                   : Text(isEditMode ? "Update Reminder" : "Create Reminder"),
//                             ),
//                     )
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildReminderTypeDropdown(TaskProvider taskProvider) {
//     return DropdownButtonFormField<String>(
//       decoration: const InputDecoration(labelText: "Reminder Type", isDense: true),
//       value: _selectedReminderTypeCode,
//       items: taskProvider.reminderTypes.map((type) => DropdownMenuItem(value: type.code, child: Text(type.name))).toList(),
//       onChanged: widget.isViewOnly ? null : (value) => setState(() => _selectedReminderTypeCode = value),
//       validator: (value) => value == null ? 'Please select a type' : null,
//     );
//   }

//   Widget _buildReminderForTypeDropdown() {
//     return DropdownButtonFormField<String>(
//       decoration: const InputDecoration(labelText: "Reminder For Type", isDense: true),
//       value: "User",
//       items: const [DropdownMenuItem(value: "User", child: Text("User"))],
//       onChanged: widget.isViewOnly ? null : (value) {},
//     );
//   }

//   Widget _buildUserSearch(TaskProvider taskProvider) {
//     return TextFormField(
//       readOnly: widget.isViewOnly,
//       controller: userSearchController,
//       decoration: InputDecoration(
//         labelText: "Reminder For Code",
//         isDense: true,
//         suffixIcon: widget.isViewOnly ? null : (taskProvider.isSearchingUsers
//             ? const Padding(padding: EdgeInsets.all(12.0), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.0)))
//             : const Icon(Icons.search)),
//       ),
//       onChanged: widget.isViewOnly ? null : (value) => taskProvider.searchUsers(value),
//       validator: (value) {
//         if (_selectedUser == null) return 'Please select a user';
//         return null;
//       },
//     );
//   }

//   Widget _buildUserResultsList(TaskProvider taskProvider) {
//     return SizedBox(
//       height: 150,
//       child: ListView.builder(
//         shrinkWrap: true,
//         itemCount: taskProvider.searchedUsers.length,
//         itemBuilder: (context, index) {
//           final user = taskProvider.searchedUsers[index];
//           return ListTile(
//             dense: true,
//             title: Text(user.userName),
//             onTap: () {
//               setState(() {
//                 _selectedUser = user;
//                 userSearchController.text = user.userName;
//                 taskProvider.clearUserSearch();
//               });
//             },
//           );
//         },
//       ),
//     );
//   }
  
//   Widget _buildTextField({required TextEditingController controller, required String label, int maxLines = 1}) {
//     return TextFormField(
//       readOnly: widget.isViewOnly,
//       controller: controller,
//       maxLines: maxLines,
//       decoration: InputDecoration(labelText: label, isDense: true),
//       validator: (value) => (value == null || value.isEmpty) ? 'This field is required' : null,
//     );
//   }
  
//   Widget _buildNumberField({required TextEditingController controller, required String label}) {
//     return TextFormField(
//       readOnly: widget.isViewOnly,
//       controller: controller,
//       keyboardType: TextInputType.number,
//       inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//       decoration: InputDecoration(labelText: label, hintText: "Ex: 3", isDense: true),
//       validator: (value) => (value == null || value.isEmpty) ? 'This field is required' : null,
//     );
//   }

//   Widget _buildDatePicker({required TextEditingController controller, required String label, required Function(DateTime) onSelect, bool isOptional = false}) {
//     return TextFormField(
//       readOnly: true,
//       controller: controller,
//       decoration: InputDecoration(labelText: label, isDense: true, suffixIcon: widget.isViewOnly ? null : const Icon(Icons.calendar_today_outlined)),
//       onTap: widget.isViewOnly ? null : () async {
//         DateTime? pickedDate = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2015), lastDate: DateTime(2125));
//         if (pickedDate != null) {
//           onSelect(pickedDate);
//           controller.text = DateFormat('yyyy-MM-dd').format(pickedDate);
//         }
//       },
//       validator: (value) {
//         if (!isOptional && (value == null || value.isEmpty)) return 'This field is required';
//         return null;
//       },
//     );
//   }

//   Widget _buildTimePicker() {
//     return TextFormField(
//       readOnly: true,
//       controller: timeController,
//       decoration: InputDecoration(labelText: "Time", isDense: true, suffixIcon: widget.isViewOnly ? null : const Icon(Icons.access_time_rounded)),
//       onTap: widget.isViewOnly ? null : () async {
//         TimeOfDay? pickedTime = await showTimePicker(context: context, initialTime: _selectedTime);
//         if (pickedTime != null) {
//           setState(() => _selectedTime = pickedTime);
//           timeController.text = pickedTime.format(context);
//         }
//       },
//       validator: (value) => (value == null || value.isEmpty) ? 'This field is required' : null,
//     );
//   }
  
//   Future<void> _validateAndSubmitTask() async {
//     if (_formKey.currentState!.validate()) {
//       final taskProvider = Provider.of<TaskProvider>(context, listen: false);
//       final remindDays = int.tryParse(remindMeOnController.text) ?? 0;
//       if (isEditMode) {
//         bool success = await taskProvider.updateReminder(
//           id: widget.reminderToEdit!.id,
//           reminderTypeCode: _selectedReminderTypeCode!,
//           reminderForCode: _selectedUser!.userId,
//           title: titleController.text,
//           description: descriptionController.text,
//           fromDate: _selectedFromDate,
//           toDate: _selectedToDate,
//           nextReminderDate: _selectedNextReminderDate,
//           reminderTime: _selectedTime,
//           remindMeOn: remindDays,
//         );
//         if (success && mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Reminder updated successfully!"), backgroundColor: Colors.green));
//           Navigator.pop(context, true);
//         } else if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to update reminder: ${taskProvider.apiError}"), backgroundColor: Colors.red));
//         }
//       } else {
//         bool success = await taskProvider.submitReminder(
//           reminderTypeCode: _selectedReminderTypeCode!,
//           reminderForCode: _selectedUser!.userId,
//           title: titleController.text,
//           description: descriptionController.text,
//           fromDate: _selectedFromDate,
//           toDate: _selectedToDate,
//           nextReminderDate: _selectedNextReminderDate,
//           reminderTime: _selectedTime,
//           remindMeOn: remindDays,
//         );
//         if (success && mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Reminder created successfully!"), backgroundColor: Colors.green));
//           Navigator.pop(context, true);
//         } else if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to create reminder: ${taskProvider.apiError}"), backgroundColor: Colors.red));
//         }
//       }
//     }
//   }
// }


// // lib/app/pages/task/task_view.dart

// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:provider/provider.dart';
// import '../../models/task_model.dart';
// import '../../providers/task_provider.dart';
// // These imports are for the custom widgets used in the dialog
// import '../../widgets/dialog_header/_dialog_header.dart';
// import '../../widgets/textfield_wrapper/_textfield_wrapper.dart';

// class TaskView extends StatefulWidget {
//   const TaskView({super.key});

//   @override
//   State<TaskView> createState() => _TaskViewState();
// }

// class _TaskViewState extends State<TaskView> {
//   DateTime _selectedDate = DateTime.now();

//   @override
//   Widget build(BuildContext context) {
//     final taskProvider = Provider.of<TaskProvider>(context);

//     final tasksForSelectedDay = taskProvider.tasks.where((task) {
//       return task.date.year == _selectedDate.year &&
//           task.date.month == _selectedDate.month &&
//           task.date.day == _selectedDate.day;
//     }).toList();

//     return Scaffold(
//       appBar: AppBar(
//         title: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(DateFormat.yMMMMd().format(_selectedDate),
//                 style: const TextStyle(fontSize: 18)),
//             const Text("Today",
//                 style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
//           ],
//         ),
//         actions: [
//           Padding(
//             padding: const EdgeInsets.only(right: 16.0),
//             child: ElevatedButton.icon(
//               icon: const Icon(Icons.add, size: 20),
//               label: const Text("Add Reminder"),
//               onPressed: () {
//                 showDialog(
//                     context: context, builder: (_) => const AddTaskDialog());
//               },
//             ),
//           )
//         ],
//       ),
//       body: Column(
//         children: [
//           // You can add the horizontal calendar UI here later
//           const SizedBox(height: 20),
//           Expanded(
//             child: tasksForSelectedDay.isEmpty
//                 ? const Center(child: Text("No Reminder for this day."))
//                 : ListView.builder(
//                     padding: const EdgeInsets.symmetric(horizontal: 16),
//                     itemCount: tasksForSelectedDay.length,
//                     itemBuilder: (context, index) {
//                       final task = tasksForSelectedDay[index];
//                       return TaskTile(task: task);
//                     },
//                   ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class TaskTile extends StatelessWidget {
//   const TaskTile({super.key, required this.task});
//   final TaskModel task;

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: task.color.withOpacity(0.2),
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(task.title,
//                     style: const TextStyle(
//                         fontSize: 18, fontWeight: FontWeight.bold)),
//                 const SizedBox(height: 8),
//                 Row(
//                   children: [
//                     const Icon(Icons.access_time_rounded, size: 18),
//                     const SizedBox(width: 4),
//                     Text(task.time.format(context)),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 Text(task.note),
//               ],
//             ),
//           ),
//           Container(
//             height: 60,
//             width: 1,
//             color: task.color,
//             margin: const EdgeInsets.symmetric(horizontal: 10),
//           ),
//           RotatedBox(
//             quarterTurns: 3,
//             child: Text(
//               "TODO",
//               style: TextStyle(color: task.color, fontWeight: FontWeight.bold),
//             ),
//           )
//         ],
//       ),
//     );
//   }
// }

// // --- THIS IS THE CORRECTED DIALOG WIDGET ---
// class AddTaskDialog extends StatefulWidget {
//   const AddTaskDialog({super.key});

//   @override
//   State<AddTaskDialog> createState() => _AddTaskDialogState();
// }

// class _AddTaskDialogState extends State<AddTaskDialog> {
//   final _formKey = GlobalKey<FormState>();
//   final titleController = TextEditingController();
//   final noteController = TextEditingController();

//   // Add controllers for the date and time fields
//   final dateController = TextEditingController();
//   final timeController = TextEditingController();

//   DateTime _selectedDate = DateTime.now();
//   TimeOfDay _selectedTime = TimeOfDay.now();
//   int _selectedRemind = 5;
//   String _selectedRepeat = "None";
//   Color _selectedColor = Colors.blue;

//   final List<int> remindList = [0, 5, 10, 15, 20];
//   final List<String> repeatList = ["None", "Daily", "Weekly", "Monthly"];

//   // We use didChangeDependencies because it's the safe place to use `context`
//   // for the first time, preventing the red screen error.
//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     // Set the initial text when the widget's dependencies change (which happens once at the start)
//     dateController.text = DateFormat('yyyy-MM-dd').format(_selectedDate);
//     timeController.text = _selectedTime.format(context);
//   }

//   @override
//   void dispose() {
//     // Clean up all controllers
//     titleController.dispose();
//     noteController.dispose();
//     dateController.dispose();
//     timeController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Dialog(
//       child: SingleChildScrollView(
//         padding: const EdgeInsets.all(24),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Text("Add Task",
//                   style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
//               const SizedBox(height: 16),
//               TextFormField(
//                   controller: titleController,
//                   decoration: const InputDecoration(labelText: "Title")),
//               const SizedBox(height: 12),
//               TextFormField(
//                   controller: noteController,
//                   decoration: const InputDecoration(labelText: "Note")),
//               const SizedBox(height: 12),
//               TextFormField(
//                 readOnly: true,
//                 controller: dateController, // Use the controller
//                 decoration: const InputDecoration(
//                   labelText: "Date",
//                   suffixIcon: Icon(Icons.calendar_today_outlined),
//                 ),
//                 onTap: _getDateFromUser,
//               ),
//               const SizedBox(height: 12),
//               TextFormField(
//                 readOnly: true,
//                 controller: timeController, // Use the controller
//                 decoration: const InputDecoration(
//                   labelText: "Time",
//                   suffixIcon: Icon(Icons.access_time_rounded),
//                 ),
//                 onTap: _getTimeFromUser,
//               ),
//               const SizedBox(height: 12),
//               DropdownButtonFormField<int>(
//                 decoration: const InputDecoration(labelText: "Remind"),
//                 value: _selectedRemind,
//                 items: remindList.map((minutes) {
//                   return DropdownMenuItem(
//                       value: minutes, child: Text("$minutes minutes early"));
//                 }).toList(),
//                 onChanged: (value) => setState(() => _selectedRemind = value!),
//               ),
//               const SizedBox(height: 12),
//               DropdownButtonFormField<String>(
//                 decoration: const InputDecoration(labelText: "Repeat"),
//                 value: _selectedRepeat,
//                 items: repeatList.map((repeat) {
//                   return DropdownMenuItem(value: repeat, child: Text(repeat));
//                 }).toList(),
//                 onChanged: (value) => setState(() => _selectedRepeat = value!),
//               ),
//               const SizedBox(height: 16),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Wrap(
//                     children: List<Widget>.generate(3, (index) {
//                       final colors = [Colors.blue, Colors.red, Colors.orange];
//                       return GestureDetector(
//                         onTap: () =>
//                             setState(() => _selectedColor = colors[index]),
//                         child: Padding(
//                           padding: const EdgeInsets.only(right: 8.0),
//                           child: CircleAvatar(
//                             radius: 14,
//                             backgroundColor: colors[index],
//                             child: _selectedColor == colors[index]
//                                 ? const Icon(Icons.done,
//                                     color: Colors.white, size: 16)
//                                 : null,
//                           ),
//                         ),
//                       );
//                     }),
//                   ),
//                   ElevatedButton(
//                     onPressed: _validateAndAddTask,
//                     child: const Text("Create Reminder"),
//                   )
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   _validateAndAddTask() {
//     if (_formKey.currentState!.validate()) {
//       final task = TaskModel(
//         id: DateTime.now().millisecondsSinceEpoch % 100000,
//         title: titleController.text,
//         note: noteController.text,
//         date: _selectedDate,
//         time: _selectedTime,
//         remind: _selectedRemind,
//         repeat: _selectedRepeat,
//         color: _selectedColor,
//       );
//       Provider.of<TaskProvider>(context, listen: false).addTask(task);
//       Navigator.pop(context);
//     }
//   }

//   _getDateFromUser() async {
//     DateTime? pickerDate = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate,
//       firstDate: DateTime(2015),
//       lastDate: DateTime(2125),
//     );
//     if (pickerDate != null) {
//       setState(() {
//         _selectedDate = pickerDate;
//         dateController.text = DateFormat('yyyy-MM-dd').format(_selectedDate);
//       });
//     }
//   }

//   _getTimeFromUser() async {
//     var pickedTime = await showTimePicker(
//       initialEntryMode: TimePickerEntryMode.input,
//       context: context,
//       initialTime: _selectedTime,
//     );
//     if (pickedTime != null) {
//       setState(() {
//         _selectedTime = pickedTime;
//         timeController.text = _selectedTime.format(context);
//       });
//     }
//   }
// }
