import 'dart:async';
import 'package:purta_i_net/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:intl/intl.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:purta_i_net/allchatfunctions.dart';
import 'package:purta_i_net/tokenstorage.dart';
import '../../../generated/l10n.dart' as l;
import '../../core/theme/theme.dart';
import '../../models/_chat_model.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/widgets.dart';

part 'components/_chat_screen.dart';
part 'components/_user_list.dart';
part 'components/_lead_details_view.dart';

class ChatView extends StatefulWidget {
  const ChatView({super.key});
  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> with TickerProviderStateMixin {
  late Future<void> _initFuture;
  List<UserModel> allUsers = [];
  late List<UserModel> filteredUsers = [];
  UserModel? selectedUser;
  late TextEditingController searchController;
  final ScrollController scrollController = ScrollController();
  late FocusNode msgFocus;
  late final TabController _tabController;
  TaskUpdateModel? selectedTask;
  final ChatService _chatService = ChatService();
  WebSocketChannel? _channel;
  String? _connectionError;
  bool _isLoadingHistory = false;
  final Map<String, List<LiveChatModel>> _chatHistories = {};
  String? _myUserId;
  bool _isGroupSelectionMode = false;
  final List<UserModel> _selectedUsersForGroup = [];
  bool _isChatScreenActive = false;
  bool _contextSet = false;

  final StreamController<LiveChatModel> _messageStreamController =
      StreamController.broadcast();

  @override
  void initState() {
    super.initState();
    searchController = TextEditingController()..addListener(filterUsers);
    msgFocus = FocusNode();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_isGroupSelectionMode) {
          _toggleGroupSelectionMode();
        }
        filterUsersByTab(_tabController.index);
      }
    });
    _initFuture = _initializeChat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set context for ChatService to enable 401 error handling (only once)
    if (!_contextSet) {
      _chatService.setContext(context);
      _contextSet = true;
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    searchController.dispose();
    msgFocus.dispose();
    scrollController.dispose();
    _tabController.dispose();
    _messageStreamController.close();
    super.dispose();
  }

  Future<void> _initializeChat() async {
    final tokenStorage = TokenStorage();
    _myUserId = await tokenStorage.getUserId();
    if (_myUserId == null) throw Exception('Could not find User ID.');
    await _connectToChat();
    await _fetchConversations();
  }

  Future<void> _fetchConversations() async {
    try {
      final List<UserModel> conversations = await _chatService.getConversations();
      if (mounted) {
        setState(() {
          allUsers =
              conversations.where((user) => user.id != _myUserId!).toList();
          allUsers.sort((a, b) =>
              b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));
          filterUsersByTab(0, shouldSetState: false);
          if (!_isGroupSelectionMode && filteredUsers.isNotEmpty) {
            selectedUser = filteredUsers.first;
            _onUserSelected(selectedUser!, isInitialSelection: true);
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching conversations: $e");
    }
  }

  // --- FINAL CORRECTED FUNCTION ---
  Future<void> _handleSendMessage(
      String messageText, UserModel receiver) async {
    if (_myUserId == null) return;
    final optimisticMessage = LiveChatModel(
        id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
        chatId: receiver.id,
        senderId: _myUserId!,
        recipientId: receiver.id,
        messageType: receiver.isGroup ? 'group_message' : 'text',
        content: messageText,
        timestamp: DateTime.now(),
        isDelivered: false,
        isRead: false,
        status: MessageStatus.pending);

    // This setState block now uses the immutable pattern to guarantee UI updates.
    setState(() {
      // 1. Update the local message history for the chat screen
      if (!_chatHistories.containsKey(receiver.id)) {
        _chatHistories[receiver.id] = [];
      }
      _chatHistories[receiver.id]!.add(optimisticMessage);

      // 2. Create a new list to update the main conversation list
      List<UserModel> updatedUsers = List.from(allUsers);
      final userIndex = updatedUsers.indexWhere((u) => u.id == receiver.id);

      if (userIndex != -1) {
        // Update the user's last message and timestamp in the new list
        updatedUsers[userIndex].lastMessage = messageText;
        updatedUsers[userIndex].lastMessageTimestamp =
            optimisticMessage.timestamp;

        // Sort the new list to bring this conversation to the top
        updatedUsers.sort(
            (a, b) => b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));

        // Replace the old list with the new one
        allUsers = updatedUsers;

        // Refresh the filtered list that the UI displays
        filterUsersByTab(_tabController.index, shouldSetState: false);
      }
    });

    try {
      String serverStatus = "failed";
      if (receiver.isGroup) {
        await _chatService.sendGroupMessage(
            messageText: messageText, groupId: receiver.id);
        serverStatus = "delivered";
      } else {
        serverStatus = await _chatService.sendMessage(
            messageText: messageText, receiverId: receiver.id);
      }

      if (mounted) {
        setState(() {
          optimisticMessage.status = serverStatus.toLowerCase() == 'offline'
              ? MessageStatus.sent
              : MessageStatus.delivered;
        });
      }
    } catch (e) {
      debugPrint("Error sending message: $e");
      if (mounted) {
        setState(() => optimisticMessage.status = MessageStatus.failed);
      }
    }
  }

  Future<void> _connectToChat() async {
    if (_myUserId == null) return;
    try {
      final channel = await _chatService.connectToChat();
      if (mounted) setState(() => _channel = channel);
      _channel!.stream.listen(
        (message) {
          debugPrint("🔔 WebSocket message received: $message");
          try {
            final data = json.decode(message);

            if (data['action'] == 'group_created') {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      data['content'] ?? 'You were added to a new group.')));
              _fetchConversations();
              return;
            }

            final liveMessage = LiveChatModel.fromJson(data);
            if (liveMessage.senderId == _myUserId) return;

            _messageStreamController.add(liveMessage);

            if (mounted) {
              final isGroupMessage =
                  liveMessage.messageType == 'group_message' ||
                      (liveMessage.recipientId.startsWith('g_'));
              final String conversationId = isGroupMessage
                  ? liveMessage.recipientId
                  : liveMessage.senderId;

              setState(() {
                if (!_chatHistories.containsKey(conversationId)) {
                  _chatHistories[conversationId] = [];
                }
                _chatHistories[conversationId]!.add(liveMessage);

                List<UserModel> updatedUsers = List.from(allUsers);
                final conversationIndex =
                    updatedUsers.indexWhere((c) => c.id == conversationId);

                if (conversationIndex != -1) {
                  final user = updatedUsers[conversationIndex];

                  user.lastMessage = liveMessage.content;
                  user.lastMessageTimestamp = liveMessage.timestamp;

                  // =================================================================
                  // THIS IS THE CORRECTED LOGIC
                  // =================================================================
                  final isCurrentChat =
                      _isChatScreenActive && selectedUser?.id == conversationId;
                  if (!isCurrentChat) {
                    user.unreadCount++;
                  }
                  // =================================================================
                }

                updatedUsers.sort((a, b) =>
                    b.lastMessageTimestamp.compareTo(a.lastMessageTimestamp));

                allUsers = updatedUsers;

                filterUsersByTab(_tabController.index, shouldSetState: false);
              });
            }
          } catch (e) {
            debugPrint("❌ Error processing WebSocket message: $e");
          }
        },
        onError: (e) => setState(() => _connectionError = 'Connection Error'),
        onDone: () => setState(() => _connectionError = 'Connection Closed'),
      );
    } catch (e) {
      if (mounted) setState(() => _connectionError = e.toString());
    }
  }

  void _onUserSelected(UserModel user, {bool isInitialSelection = false}) {
    if (_isGroupSelectionMode) {
      _handleUserSelectionForGroup(user);
      return;
    }
    final logic = () {
      selectedUser = user;
      final userIndex = allUsers.indexWhere((u) => u.id == user.id);
      if (userIndex != -1) allUsers[userIndex].unreadCount = 0;
    };
    if (isInitialSelection) {
      logic();
    } else {
      setState(logic);
    }
    _fetchAndDisplayMessages(user);
  }

  // --- THIS FUNCTION IS FOR MOBILE NAVIGATION ---
  void _navigateToDetails(UserModel user) async {
    if (_isGroupSelectionMode) {
      _handleUserSelectionForGroup(user);
      return;
    }

    // Set state right before navigating
    setState(() {
      selectedUser = user;
      _isChatScreenActive = true; // Flag that we ARE entering a chat
      // Clear unread count for this user
      final userIndex = allUsers.indexWhere((u) => u.id == user.id);
      if (userIndex != -1) {
        allUsers[userIndex].unreadCount = 0;
      }
    });

    await _fetchAndDisplayMessages(user);
    if (!mounted) return;

    // Navigate to the chat screen and wait for it to be closed
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            _buildChatScreenForMobile(user, _messageStreamController.stream),
      ),
    );

    // =================================================================
    // THIS IS THE EXACT LOGIC YOU ASKED FOR
    // This code runs *after* the user presses the back button.
    // It tells the app that you have come out of the chat.
    if (mounted) {
      setState(() {
        _isChatScreenActive = false; // Flag that we are NO LONGER in a chat
        selectedUser = null; // Clear the user selection
      });
    }
  }

  Widget _buildChatScreenForMobile(
      UserModel user, Stream<LiveChatModel> messageStream) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          final userIndex = allUsers.indexWhere((u) => u.id == user.id);
          if (userIndex != -1 && allUsers[userIndex].unreadCount > 0) {
            allUsers[userIndex].unreadCount = 0;
            filterUsersByTab(_tabController.index, shouldSetState: false);
          }
        });
      }
    });

    return StreamBuilder<LiveChatModel>(
      stream: messageStream,
      builder: (context, snapshot) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateForMobileChat) {
            final messages = _chatHistories[user.id] ?? [];
            return Scaffold(
              body: ChatScreen(
                receiver: user,
                myUserId: _myUserId!,
                messages: messages,
                onSendMessage: (messageText, receiver) async {
                  await _handleSendMessage(messageText, receiver);
                  if (mounted) {
                    setStateForMobileChat(() {});
                  }
                },
                onCreateGroup: _toggleGroupSelectionMode,
              ),
            );
          },
        );
      },
    );
  }

  void filterUsersByTab(int tabIndex, {bool shouldSetState = true}) {
    var logic = () {
      switch (tabIndex) {
        case 0:
          filteredUsers = allUsers.where((user) => !user.isGroup).toList();
          break;
        case 1:
          filteredUsers = allUsers.where((user) => user.isGroup).toList();
          break;
        case 2:
          filteredUsers = List.from(allUsers);
          break;
        case 3:
          filteredUsers =
              allUsers.where((user) => user.isPublic && !user.isGroup).toList();
          break;
        case 4:
          filteredUsers = [];
          selectedTask = SampleTaskData.taskUpdates.firstOrNull;
          break;
        default:
          filteredUsers = List.from(allUsers);
      }
      if (tabIndex != 4 && !_isGroupSelectionMode) {
        if (selectedUser == null ||
            !filteredUsers.any((u) => u.id == selectedUser!.id)) {
          selectedUser = filteredUsers.isNotEmpty ? filteredUsers.first : null;
          if (selectedUser != null) {
            _onUserSelected(selectedUser!, isInitialSelection: true);
          }
        }
      } else if (tabIndex == 4) {
        selectedUser = null;
      }
    };
    if (shouldSetState) {
      setState(logic);
    } else {
      logic();
    }
  }

  void filterUsers() {
    setState(() {
      filterUsersByTab(_tabController.index, shouldSetState: false);
      final query = searchController.text.toLowerCase();
      if (query.isNotEmpty) {
        filteredUsers = filteredUsers
            .where((user) => user.influencerName.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _fetchAndDisplayMessages(UserModel user) async {
    if (_isLoadingHistory) return;
    if (mounted) setState(() => _isLoadingHistory = true);
    try {
      final messages = user.isGroup
          ? await _chatService.getGroupMessages(user.id)
          : await _chatService.getMessages(user.id);
      if (mounted) setState(() => _chatHistories[user.id] = messages);
    } catch (e) {
      debugPrint("Error fetching messages for ${user.id}: $e");
    } finally {
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  Future<void> _createGroup(
      {required String groupName, required List<String> memberIds}) async {
    try {
      final newGroupId = await _chatService.createGroup(
          groupName: groupName, memberIds: memberIds);
      if (mounted && newGroupId != null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Group created successfully!')));
        await _fetchConversations();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to create group: $e')));
      }
    }
  }

  void _toggleGroupSelectionMode() {
    setState(() {
      _isGroupSelectionMode = !_isGroupSelectionMode;
      _selectedUsersForGroup.clear();
      if (_isGroupSelectionMode) {
        selectedUser = null;
      } else {
        _tabController.animateTo(0);
        filterUsersByTab(0);
      }
    });
  }

  void _handleUserSelectionForGroup(UserModel user) {
    setState(() {
      if (_selectedUsersForGroup.any((u) => u.id == user.id)) {
        _selectedUsersForGroup.removeWhere((u) => u.id == user.id);
      } else {
        _selectedUsersForGroup.add(user);
      }
    });
  }

  void _confirmAndCreateGroup() async {
    if (_selectedUsersForGroup.length < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least 1 member.')));
      return;
    }
    final groupNameController = TextEditingController();
    final groupName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Group'),
        content: TextField(
          controller: groupNameController,
          decoration: const InputDecoration(hintText: "Enter group name"),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(groupNameController.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (groupName != null && groupName.isNotEmpty) {
      final memberIds = _selectedUsersForGroup.map((u) => u.id).toList();
      if (_myUserId != null) memberIds.add(_myUserId!);
      await _createGroup(groupName: groupName, memberIds: memberIds);
      _toggleGroupSelectionMode();
    }
  }

  void _showTaskDetailsDialog(TaskUpdateModel task) {
    showDialog(
        context: context, builder: (c) => TaskDetailsView(taskUpdate: task));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }
        final sizeInfo = _getSizeInfo(context);
        return Padding(
          padding: sizeInfo.padding / 1.5,
          child: _isMobileOrTablet(context)
              ? _buildMobileView(sizeInfo)
              : _buildDesktopView(sizeInfo),
        );
      },
    );
  }

  Widget _buildMobileView(_SizeInfo sizeInfo) {
    return UserList(
      filteredUsers: filteredUsers,
      selectedUser: selectedUser?.influencerName,
      searchController: searchController,
      onUserTap: _navigateToDetails,
      tabController: _tabController,
      isGroupSelectionMode: _isGroupSelectionMode,
      selectedUsersForGroup: _selectedUsersForGroup,
      onToggleGroupSelectionMode: _toggleGroupSelectionMode,
      onConfirmGroupSelection: _confirmAndCreateGroup,
      onUserSelectForGroup: _handleUserSelectionForGroup,
      child: _tabController.index == 4
          ? TaskUpdateList(onTaskTap: _showTaskDetailsDialog)
          : null,
    );
  }

  Widget _buildDesktopView(_SizeInfo sizeInfo) {
    final leftPanel = UserList(
      filteredUsers: filteredUsers,
      selectedUser: selectedUser?.influencerName,
      searchController: searchController,
      tabController: _tabController,
      onUserTap: _onUserSelected,
      isGroupSelectionMode: _isGroupSelectionMode,
      selectedUsersForGroup: _selectedUsersForGroup,
      onToggleGroupSelectionMode: _toggleGroupSelectionMode,
      onConfirmGroupSelection: _confirmAndCreateGroup,
      onUserSelectForGroup: _handleUserSelectionForGroup,
      child: _tabController.index == 4
          ? TaskUpdateList(onTaskTap: _showTaskDetailsDialog)
          : null,
    );
    return Row(children: [
      Expanded(flex: 4, child: leftPanel),
      SizedBox(width: sizeInfo.innerSpacing / 1.5),
      Expanded(flex: 12, child: _buildRightPanel()),
    ]);
  }

  Widget _buildChatScreen(UserModel user) {
    return ChatScreen(
      receiver: user,
      myUserId: _myUserId!,
      messages: _chatHistories[user.id] ?? [],
      onSendMessage: _handleSendMessage,
      onCreateGroup: _toggleGroupSelectionMode,
    );
  }

  Widget _buildRightPanel() {
    if (_isGroupSelectionMode) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.group_add, size: 60, color: Colors.grey),
            const SizedBox(height: 20),
            const Text("Select users to create a group.",
                style: TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 10),
            Text("${_selectedUsersForGroup.length} users selected",
                style: const TextStyle(fontSize: 14, color: Colors.grey))
          ],
        ),
      );
    }
    final lang = l.S.of(context);
    if (_connectionError != null) return Center(child: Text(_connectionError!));
    if (selectedUser == null) {
      return Center(child: Text(lang.selectAUserToStartChatting));
    }
    if (_isLoadingHistory) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_myUserId == null) {
      return const Center(child: Text("Error: User ID is missing."));
    }
    return ShadowContainer(
      contentPadding: EdgeInsets.zero,
      showHeader: false,
      child: _buildChatScreen(selectedUser!),
    );
  }

  bool _isMobileOrTablet(BuildContext context) =>
      rf.ResponsiveValue<bool>(context,
              conditionalValues: [
                rf.Condition.between(start: 0, end: 1023, value: true)
              ],
              defaultValue: false)
          .value;

  _SizeInfo _getSizeInfo(BuildContext context) =>
      rf.ResponsiveValue<_SizeInfo>(context,
              conditionalValues: [
                rf.Condition.between(
                    start: 0,
                    end: 599,
                    value: const _SizeInfo(
                        padding: EdgeInsets.all(16), innerSpacing: 16)),
                rf.Condition.between(
                    start: 600,
                    end: 1023,
                    value: const _SizeInfo(
                        padding: EdgeInsets.all(20), innerSpacing: 20)),
                rf.Condition.between(
                    start: 1024,
                    end: 9999,
                    value: const _SizeInfo(
                        padding: EdgeInsets.all(24), innerSpacing: 24))
              ],
              defaultValue: const _SizeInfo())
          .value;
}

class _SizeInfo {
  final EdgeInsetsGeometry padding;
  final double innerSpacing;
  const _SizeInfo({this.padding = EdgeInsets.zero, this.innerSpacing = 8.0});
}

class TextAvatar extends StatelessWidget {
  final String text;
  final double size;
  final Color backgroundColor;
  final Color textColor;
  const TextAvatar({
    super.key,
    required this.text,
    this.size = 40.0,
    this.backgroundColor = Colors.deepPurple,
    this.textColor = Colors.white,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          text.isNotEmpty ? text[0].toUpperCase() : '',
          style: TextStyle(
            color: textColor,
            fontSize: size * 0.5,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class TaskUpdateList extends StatelessWidget {
  final Function(TaskUpdateModel) onTaskTap;
  const TaskUpdateList({super.key, required this.onTaskTap});
  @override
  Widget build(BuildContext context) {
    final tasks = SampleTaskData.taskUpdates;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      itemCount: tasks.length,
      itemBuilder: (context, index) => TaskUpdateTile(
          task: tasks[index], onTap: () => onTaskTap(tasks[index])),
    );
  }
}

class TaskUpdateTile extends StatelessWidget {
  final TaskUpdateModel task;
  final VoidCallback onTap;
  const TaskUpdateTile({super.key, required this.task, required this.onTap});
  Color _getStatusColor(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed:
        return Colors.green;
      case TaskStatus.notStarted:
        return Colors.red;
      case TaskStatus.onGoing:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: onTap,
        child: Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            child: IntrinsicHeight(
                child: Row(children: [
              Container(
                  width: 5,
                  decoration: BoxDecoration(
                      color: _getStatusColor(task.status),
                      borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(8),
                          bottomLeft: Radius.circular(8)))),
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(task.personName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(task.updateTitle,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 8),
                            Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(task.category,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600)),
                                  Text(task.timeAgo,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600))
                                ])
                          ])))
            ]))));
  }
}

class TaskDetailsView extends StatelessWidget {
  final TaskUpdateModel taskUpdate;
  const TaskDetailsView({super.key, required this.taskUpdate});
  @override
  Widget build(BuildContext context) {
    return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Stack(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 48.0, 24.0, 24.0),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailRow("Task Name:", taskUpdate.details.taskName),
                    const SizedBox(height: 8),
                    _buildDetailRow("Description:", taskUpdate.updateTitle),
                    const SizedBox(height: 8),
                    _buildDetailRow("Status:", taskUpdate.category),
                    const SizedBox(height: 8),
                    _buildDetailRow("Time:", taskUpdate.timeAgo),
                  ])),
          Positioned(
              top: 8.0,
              right: 8.0,
              child: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop())),
        ]));
  }

  Widget _buildDetailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 110,
            child: Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16))),
        const SizedBox(width: 8),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
      ]),
    );
  }
}
