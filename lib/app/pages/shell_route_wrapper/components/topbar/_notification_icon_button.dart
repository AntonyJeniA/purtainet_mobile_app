// lib/app/pages/shell_route_wrapper/components/topbar/_notification_icon_button.dart

part of '_topbar.dart';

class NotificationIconButton extends StatelessWidget {
  const NotificationIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WipLogsProvider>(
      builder: (context, wipLogsProvider, child) {
        final _theme = Theme.of(context);
        final _dropdownStyle = AcnooDropdownStyle(context);

        return DropdownButton2(
          underline: const SizedBox.shrink(),
          customButton:
              _buildButton(context, wipLogsProvider.wipLogs.length),
          dropdownStyleData: _dropdownStyle.dropdownStyle.copyWith(
            width: responsiveValue<double>(context, xs: 380, md: 425),
            maxHeight: 450,
            offset: const Offset(0, -24),
            padding: EdgeInsets.zero, // Remove top/bottom gap in the dropdown
          ),
          menuItemStyleData: _dropdownStyle.menuItemStyle.copyWith(
            height: 50, // Ultra-compact height
            padding: EdgeInsets.zero, // Remove any inherited padding
          ),
          items: wipLogsProvider.isLoading && wipLogsProvider.wipLogs.isEmpty
              ? [
                  const DropdownMenuItem(
                    enabled: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                ]
              : wipLogsProvider.wipLogs.isEmpty
                  ? const [
                      DropdownMenuItem(
                        enabled: false,
                        child: Center(child: Text("No notifications")),
                      )
                    ]
                  : wipLogsProvider.wipLogs.take(10).map((log) {
                      return DropdownMenuItem(
                        value: log.slNo,
                        child: NotificationTile(log: log),
                      );
                    }).toList(),
          onChanged: (value) {
            context.go('/notifications');
          },
        );
      },
    );
  }

  Widget _buildButton(BuildContext context, int count) {
    final _theme = Theme.of(context);
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final _size = constraints.biggest;
        return SizedBox.square(
          dimension: _size.height / 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Center(child: Icon(Icons.notifications_none_sharp)),
              if (count > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  height: _size.height / 3.74,
                  width: _size.height / 3.74,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.red),
                    child: Text(
                      count > 99 ? "99+" : count.toString(),
                      style: _theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10, color: _theme.colorScheme.onError),
                    ),
                  ),
                )
            ],
          ),
        );
      },
    );
  }
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.log});
  final WipLogModel log;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.zero,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left color indicator
          Container(
            width: 4,
            height: 50, // Matches item height for a full strip if desired
            decoration: BoxDecoration(
              color: log.color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  log.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  log.content,
                  style: _theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
