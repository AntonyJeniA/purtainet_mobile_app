// // 🐦 Flutter imports:
// import 'package:dropdown_button2/dropdown_button2.dart';
// import 'package:feather_icons/feather_icons.dart';
// import 'package:flutter/material.dart';

// // 📦 Package imports:
// import 'package:provider/provider.dart';
// import 'package:responsive_framework/responsive_framework.dart' as rf;
// import 'package:responsive_grid/responsive_grid.dart';

// // 🌎 Project imports:
// import '../../../../../generated/l10n.dart' as l;
// import '../../../../core/static/static.dart';
// import '../../../../core/helpers/helpers.dart';
// import '../../../../providers/providers.dart';
// import '../../../../widgets/widgets.dart';
// import '../language_dropdown/_language_dropdown.dart';

// part '_notification_icon_button.dart';
// part '_toggle_theme.dart';
// part '_user_profile_avatar.dart';

// class TopBarWidget extends StatelessWidget implements PreferredSizeWidget {
//   const TopBarWidget({super.key, this.onMenuTap});

//   final void Function()? onMenuTap;

//   @override
//   Widget build(BuildContext context) {
//     final lang = l.S.of(context);
//     return AppBar(
//       leading: rf.ResponsiveValue<Widget?>(
//         context,
//         conditionalValues: [
//           rf.Condition.largerThan(
//             name: BreakpointName.MD.name,
//             value: null,
//           ),
//         ],
//         defaultValue: IconButton(
//           onPressed: onMenuTap,
//           icon: Tooltip(
//             // message: 'Open Navigation menu',
//             message: lang.openNavigationMenu,
//             waitDuration: const Duration(milliseconds: 350),
//             child: const Icon(Icons.menu),
//           ),
//         ),
//       ).value,
//       toolbarHeight: rf.ResponsiveValue<double?>(
//         context,
//         conditionalValues: [
//           rf.Condition.largerThan(name: BreakpointName.SM.name, value: 70)
//         ],
//       ).value,
//       surfaceTintColor: Colors.transparent,
//       actions: [
//         // Language Dropdown
//         Consumer<AppLanguageProvider>(
//           builder: (context, lang, child) {
//             return LanguageDropdownWidget(
//               value: lang.currentLocale,
//               supportedLanguage: lang.locales,
//               onChanged: lang.changeLocale,
//             );
//           },
//         ),
//         const SizedBox(width: 8),

//         // Toggle Theme Button
//         Consumer<AppThemeProvider>(
//           builder: (context, appTheme, child) => ThemeToggler(
//             isDarkMode: appTheme.isDarkTheme,
//             onChanged: appTheme.toggleTheme,
//           ),
//         ),

//         // Web-only: Desktop notifications permission toggle (distinct desktop icon)
//         if (kIsWeb)
//           IconButton(
//             tooltip: DesktopNotificationService.instance.isPermissionGranted
//                 ? 'Desktop notifications enabled'
//                 : 'Enable Desktop Notifications',
//             onPressed: () async {
//               try {
//                 final granted = await DesktopNotificationService.instance.requestPermission();
//                 if (context.mounted) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(
//                       content: Text(granted
//                           ? 'Desktop notifications enabled'
//                           : 'Desktop notifications are blocked in browser settings'),
//                       backgroundColor: granted ? Colors.green : Colors.orange,
//                       duration: const Duration(seconds: 3),
//                     ),
//                   );
//                 }
//               } catch (e) {
//                 if (context.mounted) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     SnackBar(
//                       content: Text('Error enabling notifications: $e'),
//                       backgroundColor: Colors.red,
//                     ),
//                   );
//                 }
//               }
//             },
//             icon: Icon(
//               DesktopNotificationService.instance.isPermissionGranted
//                   ? Icons.desktop_windows
//                   : Icons.desktop_windows_outlined,
//               color: DesktopNotificationService.instance.isPermissionGranted
//                   ? Colors.green
//                   : Colors.red,
//               size: 22,
//             ),
//           ),

//         // Notification Icon
//         const Padding(
//           padding: EdgeInsetsDirectional.only(start: 0, end: 12),
//           child: NotificationIconButton(),
//         ),

//         // User Avatar
//         const UserProfileAvatar(),
//         const SizedBox(width: 16),
//       ],
//     );
//   }

//   @override
//   Size get preferredSize => const Size(double.infinity, 64);
// }

// lib/app/pages/shell_route_wrapper/components/topbar/_topbar.dart

// 🐦 Flutter imports:
import 'package:purta_i_net/allemailsfunctions.dart';
import 'package:purta_i_net/auth_service.dart';
import 'package:purta_i_net/app/providers/task_provider.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

// 📦 Package imports:
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:responsive_grid/responsive_grid.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/providers/reminder_websocket_provider.dart';
import 'package:purta_i_net/services/token_validation_service.dart';

// 🌎 Project imports:
import '../../../../../generated/l10n.dart' as l;
import '../../../../core/static/static.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../models/task_model.dart';
import '../../../../models/models.dart';
import '../../../../providers/providers.dart';
import '../../../../providers/profile_provider.dart';
import '../../../../widgets/widgets.dart';
import '../language_dropdown/_language_dropdown.dart'; 
import '../../../../providers/notification_provider.dart';
import '../../../../models/notification_model.dart';  
import '../../../../../services/desktop_notification_service.dart';
import '../../../../../services/notification_service.dart';

import '../../../../core/app_config/app_config.dart';

part '_notification_icon_button.dart';
part '_toggle_theme.dart';
part '_user_profile_avatar.dart';

class TopBarWidget extends StatelessWidget implements PreferredSizeWidget {
  const TopBarWidget({super.key, this.onMenuTap});

  final void Function()? onMenuTap;

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    final theme = Theme.of(context);
    
    return AppBar(
      leading: rf.ResponsiveValue<Widget?>(
        context,
        conditionalValues: [
          rf.Condition.largerThan(
            name: BreakpointName.MD.name,
            value: null,
          ),
        ],
        defaultValue: IconButton(
          onPressed: onMenuTap,
          icon: Tooltip(
            message: lang.openNavigationMenu,
            waitDuration: const Duration(milliseconds: 350),
            child: const Icon(Icons.menu),
          ),
        ),
      ).value,
      toolbarHeight: rf.ResponsiveValue<double?>(
        context,
        conditionalValues: [
          rf.Condition.largerThan(name: BreakpointName.SM.name, value: 70)
        ],
      ).value,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 0,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 4),
          getImageType(AppConfig.appIcon, height: 42, width: 42) ?? const SizedBox.shrink(),
          const SizedBox(width: 12),
          Text(
            AppConfig.appName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
              fontSize: 18, // Explicitly reduced for mobile compatibility
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
      actions: [
        // Toggle Theme Button
        Consumer<AppThemeProvider>(
          builder: (context, appTheme, child) => ThemeToggler(
            isDarkMode: appTheme.isDarkTheme,
            onChanged: appTheme.toggleTheme,
          ),
        ),

        // Notification Icon
        const Padding(
          padding: EdgeInsetsDirectional.only(start: 0, end: 12),
          child: NotificationIconButton(),
        ),

        // User Avatar
        const UserProfileAvatar(),
        const SizedBox(width: 16),
      ],
    );
  }

  @override
  Size get preferredSize => const Size(double.infinity, 64);
}