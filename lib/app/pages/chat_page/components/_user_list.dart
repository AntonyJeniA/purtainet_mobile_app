part of '../chat_view.dart';

class UserList extends StatelessWidget {
  final List<UserModel> filteredUsers;
  final String? selectedUser;
  final TextEditingController searchController;
  final void Function(UserModel value) onUserTap;
  final TabController tabController;
  final Widget? child;
  final bool isGroupSelectionMode;
  final List<UserModel> selectedUsersForGroup;
  final VoidCallback onToggleGroupSelectionMode;
  final VoidCallback onConfirmGroupSelection;
  final void Function(UserModel value) onUserSelectForGroup;

  const UserList({
    super.key,
    required this.filteredUsers,
    required this.selectedUser,
    required this.searchController,
    required this.onUserTap,
    required this.tabController,
    this.child,
    required this.isGroupSelectionMode,
    required this.selectedUsersForGroup,
    required this.onToggleGroupSelectionMode,
    required this.onConfirmGroupSelection,
    required this.onUserSelectForGroup,
  });

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final isDark = _theme.colorScheme.brightness == Brightness.dark;
    final isMobileOrTablet = _isMobileOrTablet(context);
    final _borderType = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8.0),
      borderSide: BorderSide.none,
    );

    final _topContent = <Widget>[
      if (isGroupSelectionMode)
        _buildGroupSelectionHeader(context)
      else
        tabbar(_theme, context),
      searchField(_borderType, context),
    ];

    return ShadowContainer(
      showHeader: false,
      contentPadding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...(isMobileOrTablet
                    ? _topContent
                    : List.from(_topContent.reversed.toList())
                  ..insert(
                    1,
                    const SizedBox(height: 16),
                  ))
              ],
            ),
          ),
          Expanded(
            child: child ??
                ListView.builder(
                  padding:
                      const EdgeInsetsDirectional.symmetric(horizontal: 16),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) =>
                      _buildUserTile(context, index, isDark),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupSelectionHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Create Group (${selectedUsersForGroup.length} selected)',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.check, color: Colors.green),
                onPressed: onConfirmGroupSelection,
                tooltip: 'Create Group',
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.red),
                onPressed: onToggleGroupSelectionMode,
                tooltip: 'Cancel',
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool _isMobileOrTablet(BuildContext context) {
    return rf.ResponsiveValue<bool>(
      context,
      conditionalValues: const [
        rf.Condition.between(start: 0, end: 1023, value: true)
      ],
      defaultValue: false,
    ).value;
  }

  TextField searchField(OutlineInputBorder _borderType, BuildContext context) {
    final lang = l.S.of(context);
    return TextField(
      controller: searchController,
      decoration: InputDecoration(
        prefixIcon: !isGroupSelectionMode
            ? Tooltip(
                message: 'Create a new group',
                child: IconButton(
                  icon: const Icon(Icons.group_add_outlined),
                  onPressed: onToggleGroupSelectionMode,
                ),
              )
            : null,
        suffixIcon: _buildSearchIcon(),
        hintText: '${lang.search}...',
        hintStyle: const TextStyle(color: Colors.grey),
        filled: true,
        border: _borderType,
        enabledBorder: _borderType,
        focusedBorder: _borderType,
        errorBorder: _borderType,
        focusedErrorBorder: _borderType,
      ),
    );
  }

  TabBar tabbar(ThemeData _theme, BuildContext context) {
    final lang = l.S.of(context);
    return TabBar(
      isScrollable: false,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      unselectedLabelStyle:
          const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
      labelPadding: const EdgeInsets.symmetric(horizontal: 1.0),
      padding: EdgeInsets.zero,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: const UnderlineTabIndicator(
        borderSide: BorderSide(
          color: AcnooAppColors.kPrimary600,
          width: 2,
        ),
      ),
      controller: tabController,
      dividerColor: _theme.colorScheme.outline,
      tabs: [
        Tab(text: lang.private),
        Tab(text: lang.group),
        Tab(text: lang.all),
        const Tab(text: "Leads"),
        const Tab(text: "Tasks"),
      ],
    );
  }

  Widget _buildSearchIcon() {
    return Container(
      margin: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: AcnooAppColors.kPrimary700,
        borderRadius: BorderRadius.circular(6.0),
      ),
      child: const Icon(
        IconlyLight.search,
        color: AcnooAppColors.kWhiteColor,
      ),
    );
  }

  // --- MODIFIED AND CORRECTED WIDGET ---
  Widget _buildUserTile(BuildContext context, int index, bool isDark) {
    final user = filteredUsers[index];
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    if (isGroupSelectionMode) {
      final isSelectedForGroup = selectedUsersForGroup.contains(user);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isSelectedForGroup
                ? theme.colorScheme.surface
                : theme.colorScheme.primaryContainer,
          ),
          child: CheckboxListTile(
            value: isSelectedForGroup,
            onChanged: (val) => onUserSelectForGroup(user),
            secondary: TextAvatar(
              text: user.influencerName,
              size: 40,
            ),
            title: Text(user.influencerName),
            activeColor: theme.primaryColor,
          ),
        ),
      );
    }

    final isSelected = selectedUser == user.influencerName;
    final isUnread = user.unreadCount > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isSelected
              ? theme.colorScheme.surface
              : theme.colorScheme.primaryContainer,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8.0),
          onTap: () => onUserTap(user),
          leading: TextAvatar(
            text: user.influencerName,
            size: 40,
          ),
          title: Text(
            user.influencerName,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
            ),
          ),
          subtitle: Text(
            user.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: isUnread ? FontWeight.bold : FontWeight.w500,
              color: isUnread
                  ? (isDark
                      ? AcnooAppColors.kPrimary400
                      : AcnooAppColors.kPrimary600)
                  : (isDark ? Colors.grey.shade400 : Colors.grey.shade800),
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                user.lastMessageTimestamp.millisecondsSinceEpoch == 0
                    ? ''
                    : DateFormat('hh:mm a').format(user.lastMessageTimestamp),
                style: textTheme.bodySmall?.copyWith(
                  fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                  color: isUnread
                      ? (isDark
                          ? AcnooAppColors.kPrimary400
                          : AcnooAppColors.kPrimary600)
                      : (isDark
                          ? AcnooAppColors.kNeutral400
                          : AcnooAppColors.kNeutral500),
                ),
              ),
              const SizedBox(height: 4.0),
              if (isUnread)
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AcnooAppColors.kSuccess,
                  ),
                  child: Text(
                    user.unreadCount.toString(),
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AcnooAppColors.kWhiteColor,
                    ),
                  ),
                )
              else
                // This empty box maintains layout alignment when there's no badge
                const SizedBox(height: 24, width: 24),
            ],
          ),
        ),
      ),
    );
  }
}