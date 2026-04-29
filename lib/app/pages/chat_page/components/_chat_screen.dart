// lib/app/pages/chat_page/components/_chat_screen.dart

part of '../chat_view.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.receiver,
    required this.myUserId,
    required this.messages,
    required this.onSendMessage,
    required this.onCreateGroup,
  });

  final UserModel receiver;
  final String myUserId;
  final List<LiveChatModel> messages;
  final Function(String, UserModel) onSendMessage;
  final VoidCallback onCreateGroup;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController messageEditingController =
      TextEditingController();
  final ScrollController customScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Scroll to the bottom when the screen is first built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (customScrollController.hasClients) {
        customScrollController
            .jumpTo(customScrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    messageEditingController.dispose();
    customScrollController.dispose();
    super.dispose();
  }

  // --- MODIFIED: This is no longer needed, as the parent will handle all rebuilds ---
  // @override
  // void didUpdateWidget(covariant ChatScreen oldWidget) {
  //   super.didUpdateWidget(oldWidget);
  // }

  void _handleSend() {
    if (messageEditingController.text.isNotEmpty) {
      widget.onSendMessage(messageEditingController.text, widget.receiver);
      messageEditingController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Scroll to bottom whenever the list rebuilds with new messages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (customScrollController.hasClients) {
        customScrollController.animateTo(
          customScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    return Column(
        children: [chatHeader(), _buildMessageList(), _buildInputField()]);
  }

  Widget _buildMessageList() {
    return Expanded(
      child: ListView.builder(
        controller: customScrollController,
        itemCount: widget.messages.length,
        itemBuilder: (context, index) {
          final data = widget.messages[index];
          final isSentByMe = data.senderId == widget.myUserId;

          return Row(
            mainAxisAlignment:
                isSentByMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: isSentByMe
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  _buildMessageBubble(data, isSentByMe: isSentByMe),
                  _chatTimestampAndStatus(data, isSentByMe: isSentByMe),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  // --- The rest of this file is complete and correct ---
  Widget chatHeader() {
    final lang = l.S.of(context);
    final _theme = Theme.of(context);
    TextTheme textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12.0), topRight: Radius.circular(12.0)),
        color: _theme.colorScheme.primaryContainer,
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF000000).withOpacity(0.08),
              blurRadius: 24.0,
              spreadRadius: 0.0,
              offset: const Offset(0, 4))
        ],
      ),
      child: ListTile(
        visualDensity: VisualDensity.standard,
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: 8.0,
        dense: true,
        leading: _userProfileImage(),
        title: Text(widget.receiver.influencerName,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
            maxLines: 1),
        subtitle: Text(lang.active,
            style: textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
            maxLines: 1),
        trailing: _popUpMenu(),
      ),
    );
  }

  Widget _userProfileImage() =>
      TextAvatar(text: widget.receiver.influencerName);
  Widget _popUpMenu() {
    final lang = l.S.of(context);
    TextTheme textTheme = Theme.of(context).textTheme;
    return PopupMenuButton(
      icon: const Icon(Icons.more_horiz_outlined),
      offset: const Offset(-10, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      itemBuilder: (context) => [
        PopupMenuItem(
          onTap: widget.onCreateGroup,
          child: Row(children: [
            const Icon(IconlyLight.add_user),
            const SizedBox(width: 10.0),
            Text(lang.createNewGroup, style: textTheme.bodyMedium),
          ]),
        ),
        PopupMenuItem(
          onTap: () {},
          child: Row(children: [
            Icon(MdiIcons.trashCanOutline),
            const SizedBox(width: 10.0),
            Text(lang.deleteConversation, style: textTheme.bodyMedium),
          ]),
        ),
        PopupMenuItem(
          onTap: () {},
          child: Row(children: [
            Icon(MdiIcons.accountCancelOutline),
            const SizedBox(width: 10.0),
            Text(lang.blockReport, style: textTheme.bodyMedium),
          ]),
        ),
      ],
    );
  }

  Widget _chatTimestampAndStatus(LiveChatModel data,
      {required bool isSentByMe}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12, left: 8, right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            DateFormat('hh:mm a').format(data.timestamp),
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
          ),
          if (isSentByMe) ...[
            const SizedBox(width: 5),
            _buildStatusIcon(data.status),
          ]
        ],
      ),
    );
  }

  Widget _buildStatusIcon(MessageStatus status) {
    Color iconColor = Colors.grey;
    double iconSize = 15.0;
    switch (status) {
      case MessageStatus.pending:
        return Icon(Icons.access_time_rounded,
            size: iconSize, color: iconColor);
      case MessageStatus.sent:
        return Icon(Icons.done, size: iconSize, color: iconColor);
      case MessageStatus.delivered:
        return Icon(Icons.done_all, size: iconSize, color: iconColor);
      case MessageStatus.read:
        return Icon(Icons.done_all, size: iconSize, color: Colors.blueAccent);
      case MessageStatus.failed:
        return Icon(Icons.error_outline, size: iconSize, color: Colors.red);
    }
  }

  Widget _buildMessageBubble(LiveChatModel data, {required bool isSentByMe}) {
    final _theme = Theme.of(context);
    TextTheme textTheme = Theme.of(context).textTheme;
    bool isDark = Theme.of(context).colorScheme.brightness == Brightness.dark;
    return Container(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.5),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: isSentByMe
            ? _theme.colorScheme.surface
            : AcnooAppColors.kPrimary600,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft:
              isSentByMe ? const Radius.circular(20) : const Radius.circular(0),
          bottomRight:
              isSentByMe ? const Radius.circular(0) : const Radius.circular(20),
        ),
      ),
      child: Text(data.content,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: textTheme.bodyMedium?.copyWith(
              color: isSentByMe
                  ? (isDark
                      ? AcnooAppColors.kNeutral200
                      : AcnooAppColors.kNeutral700)
                  : Colors.white)),
    );
  }

  Widget _buildInputField() {
    final _theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
          color: _theme.colorScheme.primaryContainer,
          border: Border(top: BorderSide(color: _theme.colorScheme.outline))),
      child: Row(children: [
        IconButton(
            onPressed: () {},
            icon: Container(
                padding: const EdgeInsets.all(12.0),
                margin: const EdgeInsets.all(13.0),
                decoration: BoxDecoration(
                    color: AcnooAppColors.kPrimary200.withOpacity(0.5),
                    shape: BoxShape.circle),
                child: Transform.rotate(
                    angle: 130 * (3.14 / 180),
                    child: const Icon(Icons.link,
                        color: AcnooAppColors.kPrimary600)))),
        _buildTextInput(),
      ]),
    );
  }

  Widget _buildTextInput() {
    final lang = l.S.of(context);
    final _borderType = OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0), borderSide: BorderSide.none);
    TextTheme textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: TextFormField(
        controller: messageEditingController,
        textAlignVertical: TextAlignVertical.center,
        onFieldSubmitted: (value) => _handleSend(),
        decoration: InputDecoration(
          suffixIcon: Padding(
            padding: const EdgeInsets.all(5.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8)),
              onPressed: _handleSend,
              label: Text(lang.submit,
                  style: textTheme.bodyLarge?.copyWith(
                      color: AcnooAppColors.kWhiteColor,
                      fontWeight: FontWeight.bold)),
              iconAlignment: IconAlignment.end,
              icon: const Icon(IconlyLight.send,
                  color: AcnooAppColors.kWhiteColor, size: 20.0),
            ),
          ),
          hintText: '${lang.typeHere}...',
          hintStyle: const TextStyle(color: Colors.grey),
          filled: true,
          enabledBorder: _borderType,
          focusedBorder: _borderType,
        ),
      ),
    );
  }
}
