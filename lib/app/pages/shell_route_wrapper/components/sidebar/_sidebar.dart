// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:collection/collection.dart';
import 'package:expansion_widget/expansion_widget.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

// 🌎 Project imports:
import '../../../../../generated/l10n.dart' as l;
import '../../../../core/static/static.dart';
import '../../../../providers/notification_provider.dart';
import '../../../../providers/chat_notification_provider.dart';
import '../../../../widgets/widgets.dart';

part '_sidebar_item_model.dart';

class SideBarWidget extends StatelessWidget {
  const SideBarWidget({
    super.key,
    required this.rootScaffoldKey,
    this.iconOnly = false,
  });

  final GlobalKey<ScaffoldState> rootScaffoldKey;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    return Drawer(
      clipBehavior: Clip.none,
      width: iconOnly
          ? 80
          : rf.ResponsiveValue<double?>(
              context,
              conditionalValues: [
                rf.Condition.largerThan(
                  name: BreakpointName.SM.name,
                  value: 300,
                ),
              ],
            ).value,
      shape: const BeveledRectangleBorder(),
      child: SafeArea(
        child: rf.ResponsiveRowColumn(
          layout: rf.ResponsiveRowColumnType.COLUMN,
          columnCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drawer Header
            rf.ResponsiveRowColumnItem(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 16),
                child: CompanyHeaderWidget(
                  showIconOnly: iconOnly,
                  showBottomBorder: true,
                  onTap: () {
                    rootScaffoldKey.currentState?.closeDrawer();
                    context.go('/dashboard/ecommerce-admin');
                  },
                ),
              ),
            ),

            // Navigation Items
            rf.ResponsiveRowColumnItem(
              columnFit: FlexFit.tight,
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                ),
                child: SingleChildScrollView(
                  child: rf.ResponsiveRowColumn(
                    layout: rf.ResponsiveRowColumnType.COLUMN,
                    columnCrossAxisAlignment: CrossAxisAlignment.start,
                    columnPadding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      // Top Menus
                      ..._topMenus.map(
                        (menu) {
                          final _selectedInfo = _isSelected(context, menu);
                          return rf.ResponsiveRowColumnItem(
                            child: Padding(
                              padding:
                                  const EdgeInsetsDirectional.only(bottom: 16),
                              child: SidebarMenuItem(
                                iconOnly: iconOnly,
                                menuTile: menu,
                                groupName: menu.name,
                                isSelected: _selectedInfo.$1,
                                selectedSubmenu: _selectedInfo.$2,
                                onTap: () => _handleNavigation(context, menu),
                                onSubmenuTap: (value) => _handleNavigation(
                                  context,
                                  menu,
                                  submenu: value,
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // Grouped Menus
                      ..._groupedMenus.map(
                        (groupedMenu) => rf.ResponsiveRowColumnItem(
                          child: Padding(
                            padding:
                                const EdgeInsetsDirectional.only(bottom: 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Group Name
                                if (!iconOnly)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                        bottom: 16),
                                    child: Text(
                                      groupedMenu.name,
                                      style:
                                          _theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),

                                // Grouped Menu
                                ...groupedMenu.menus.map((menu) {
                                  final _selectedInfo = _isSelected(
                                    context,
                                    menu,
                                  );
                                  return rf.ResponsiveRowColumnItem(
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                          bottom: 16),
                                      child: SidebarMenuItem(
                                        iconOnly: iconOnly,
                                        menuTile: menu,
                                        groupName: menu.name,
                                        isSelected: _selectedInfo.$1,
                                        selectedSubmenu: _selectedInfo.$2,
                                        onTap: () => _handleNavigation(
                                          context,
                                          menu,
                                        ),
                                        onSubmenuTap: (value) =>
                                            _handleNavigation(
                                          context,
                                          menu,
                                          submenu: value,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (bool isSelectedMenu, SidebarSubmenuModel? selectedSubMenu) _isSelected(
    BuildContext context,
    SidebarItemModel menu,
  ) {
    final isSubmenu = menu.sidebarItemType == SidebarItemType.submenu;
    final currentRoute =
        GoRouter.of(context).routerDelegate.currentConfiguration.fullPath;

    final isSelectedMenu = currentRoute.startsWith(
      menu.navigationPath!.toLowerCase().trim(),
    );

    if (isSubmenu) {
      final routeSegments = currentRoute
          .split('/')
          .where((segment) => segment.isNotEmpty)
          .toList();

      if (routeSegments.length > 1) {
        final selectedSubMenu = menu.submenus?.firstWhereOrNull(
          (submenu) =>
              submenu.navigationPath?.split('/').last == routeSegments.last,
        );
        if (selectedSubMenu != null) {
          return (true, selectedSubMenu);
        }
      }
    }

    return (isSelectedMenu, null);
  }

  void _handleNavigation(
    BuildContext context,
    SidebarItemModel menu, {
    SidebarSubmenuModel? submenu,
  }) {
    final lang = l.S.of(context);
    rootScaffoldKey.currentState?.closeDrawer();
    String? _route;

    if (menu.sidebarItemType == SidebarItemType.tile) {
      _route = menu.navigationPath;
    } else if (menu.sidebarItemType == SidebarItemType.submenu) {
      final _mainRoute = menu.navigationPath;
      final _submenuRoute = submenu?.navigationPath;
      if (_mainRoute != null && _submenuRoute != null) {
        _route = '$_mainRoute/$_submenuRoute';
      }
    }

    if (_route == null || _route.isEmpty) {
      ScaffoldMessenger.of(rootScaffoldKey.currentContext!).showSnackBar(
        SnackBar(content: Text(lang.unknownRoute)),
      );
      return;
    }

    final _currentPath =
        GoRouter.of(context).routerDelegate.currentConfiguration.fullPath;
    if (_currentPath == _route) return;

    context.go(_route);
  }
}

class SidebarMenuItem extends StatelessWidget {
  const SidebarMenuItem({
    super.key,
    this.iconOnly = false,
    required this.menuTile,
    this.isSelected = false,
    this.selectedSubmenu,
    this.onSubmenuTap,
    this.onTap,
    this.groupName,
  });

  final bool iconOnly;
  final SidebarItemModel menuTile;
  final bool isSelected;
  final SidebarSubmenuModel? selectedSubmenu;
  final void Function(SidebarSubmenuModel? value)? onSubmenuTap;
  final void Function()? onTap;
  final String? groupName;

  @override
  Widget build(BuildContext context) {
    Widget menuItem;

    if (menuTile.sidebarItemType == SidebarItemType.submenu) {
      if (iconOnly) {
        menuItem = Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          clipBehavior: Clip.antiAlias,
          child: PopupMenuButton<SidebarSubmenuModel?>(
            offset: const Offset(80 - 16, 0),
            shape: const BeveledRectangleBorder(),
            clipBehavior: Clip.antiAlias,
            tooltip: menuTile.name,
            color: Theme.of(context).colorScheme.primaryContainer,
            itemBuilder: (context) => [
              if (groupName != null)
                _CustomIconOnlySubmenu(
                  enabled: false,
                  child: Container(
                    margin: const EdgeInsetsDirectional.symmetric(
                        horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          groupName!,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                        Icon(MdiIcons.chevronDown),
                      ],
                    ),
                  ),
                ),
              ...?menuTile.submenus?.map(
                (submenu) {
                  return _CustomIconOnlySubmenu<SidebarSubmenuModel>(
                    value: submenu,
                    child: Padding(
                      padding:
                          const EdgeInsetsDirectional.symmetric(horizontal: 12),
                      child: _buildSubmenu(
                        context,
                        submenu,
                        onChanged: (value) {
                          Navigator.pop(context, value);
                          onSubmenuTap?.call(value);
                        },
                      ),
                    ),
                  );
                },
              ),
            ],
            child: _buildMenu(context, onTap: null, menuTile: menuTile, isSelected: isSelected, iconOnly: iconOnly),
          ),
        );
      } else {
        menuItem = ExpansionWidget(
          titleBuilder: (aV, eIV, iE, tF) => _buildMenu(
            context,
            onTap: () => tF(animated: true),
            isExpanded: iE,
            menuTile: menuTile,
            isSelected: isSelected,
            iconOnly: iconOnly,
          ),
          initiallyExpanded: isSelected,
          content: Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, start: 36),
            child: Column(
              children: [
                ...?menuTile.submenus?.map(
                  (submenu) => _buildSubmenu(
                    context,
                    submenu,
                    onChanged: onSubmenuTap,
                  ),
                )
              ],
            ),
          ),
        );
      }
    } else if (iconOnly) {
      menuItem = Tooltip(
        message: menuTile.name,
        child: _buildMenu(context, onTap: onTap, menuTile: menuTile, isSelected: isSelected, iconOnly: iconOnly),
      );
    } else {
      menuItem = _buildMenu(context, onTap: onTap, menuTile: menuTile, isSelected: isSelected, iconOnly: iconOnly);
    }

    // Use the appropriate notification provider based on the menu item type
    if (menuTile.notificationProviderType == NotificationProviderType.chat) {
      return Consumer<ChatNotificationProvider>(
        builder: (context, notificationProvider, child) {
          if (menuTile.hasNotificationBadge) {
            return _buildBadgeWidget(context, notificationProvider.notificationCount, menuItem, isSelected, iconOnly);
          }
          return menuItem;
        },
      );
    } else if (menuTile.notificationProviderType == NotificationProviderType.reminder) {
      return Consumer<NotificationProvider>(
        builder: (context, notificationProvider, child) {
          if (menuTile.hasNotificationBadge) {
            return _buildBadgeWidget(context, notificationProvider.notificationCount, menuItem, isSelected, iconOnly);
          }
          return menuItem;
        },
      );
    } else {
      return menuItem;
    }
  }

  Widget _buildBadgeWidget(BuildContext context, int count, Widget menuItem, bool isSelected, bool iconOnly) {
    final _theme = Theme.of(context);
    const _selectedPrimaryColor = Colors.white;
    
    return Stack(
      alignment: Alignment.center,
      children: [
        menuItem,
        if (!iconOnly)
          Positioned(
            right: 12,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (count > 0)
                  Container(
                    height: 22,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withOpacity(0.25)
                          : _theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Center(
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : _theme.colorScheme.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                if (count > 0) const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  color: isSelected ? _selectedPrimaryColor : _theme.textTheme.bodyLarge!.color,
                  size: 24,
                ),
              ],
            ),
          ),
      ],
    );
  }



  Widget _buildMenu(
    BuildContext context, {
    required void Function()? onTap,
    bool isExpanded = false,
    required SidebarItemModel menuTile,
    required bool isSelected,
    required bool iconOnly,
  }) {
    final _theme = Theme.of(context);
    const _selectedPrimaryColor = Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: BoxConstraints.tight(const Size.fromHeight(48)),
        alignment: AlignmentDirectional.center,
        decoration: ShapeDecoration(
          color: isSelected ? _theme.colorScheme.primary : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        padding: EdgeInsetsDirectional.only(start: iconOnly ? 8 : 16, end: 8),
        child: Row(
          mainAxisAlignment:
              iconOnly ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            SvgPicture.asset(
              menuTile.iconPath,
              width: 24,
              height: 24,
              colorFilter: ColorFilter.mode(
                isSelected
                    ? _selectedPrimaryColor
                    : _theme.textTheme.bodyLarge!.color!,
                BlendMode.srcIn,
              ),
            ),
            if (!iconOnly)
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          menuTile.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _theme.textTheme.bodyLarge?.copyWith(
                            color: isSelected ? _selectedPrimaryColor : null,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (menuTile.hasNotificationBadge)
                        const SizedBox(
                            width: 70) // Reserve space for badge + chevron
                      else
                        Icon(
                          isExpanded
                              ? MdiIcons.chevronDown
                              : Icons.chevron_right,
                          color: isSelected ? _selectedPrimaryColor : null,
                        ),
                    ],
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildSubmenu(
    BuildContext context,
    SidebarSubmenuModel submenu, {
    void Function(SidebarSubmenuModel? value)? onChanged,
  }) {
    final _theme = Theme.of(context);
    final _isSelectedSubmenu = selectedSubmenu == submenu;
    final _selectedPrimaryColor = _theme.primaryColor;

    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: () => onChanged?.call(submenu),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        tileColor:
            _isSelectedSubmenu ? _selectedPrimaryColor.withOpacity(0.20) : null,
        title: Text(submenu.name),
        leading: Icon(
          _isSelectedSubmenu
              ? Icons.radio_button_checked_outlined
              : Icons.circle_outlined,
          size: _isSelectedSubmenu ? 16 : 14,
        ),
        minLeadingWidth: 0,
        visualDensity: const VisualDensity(
          horizontal: -4,
          vertical: -2,
        ),
        titleTextStyle: _theme.textTheme.bodyMedium?.copyWith(
          color: _isSelectedSubmenu ? _selectedPrimaryColor : null,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: EdgeInsetsDirectional.only(
          start: iconOnly ? 8 : 16,
          end: 8,
        ),
        trailing: const Icon(Icons.chevron_right),
        iconColor: _isSelectedSubmenu ? _selectedPrimaryColor : null,
      ),
    );
  }
}

class _CustomIconOnlySubmenu<T> extends StatefulWidget
    implements PopupMenuEntry<T> {
  const _CustomIconOnlySubmenu({
    super.key,
    this.enabled = true,
    this.value,
    required this.child,
  });
  final bool enabled;
  final T? value;
  final Widget child;

  @override
  State<_CustomIconOnlySubmenu> createState() => _CustomIconOnlySubmenuState();

  @override
  double get height => 0;

  @override
  bool represents(value) => value == this.value;
}

class _CustomIconOnlySubmenuState<T> extends State<_CustomIconOnlySubmenu> {
  @protected
  void handleTap() {
    Navigator.pop<T>(context, widget.value);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      hoverColor: Colors.transparent,
      onTap: widget.enabled ? handleTap : null,
      child: widget.child,
    );
  }
}
