import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 📦 Package imports:
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

// 🌎 Project imports:
import '../../core/static/static.dart';
import '../../core/theme/theme.dart';
import '../../providers/task_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/wip_logs_provider.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import 'components/_components.dart';
import 'models/models.dart';
import '../../../providers/reminder_websocket_provider.dart';
import '../../providers/notification_provider.dart';
import '../../../tokenstorage.dart';
import 'package:purta_i_net/services/token_validation_service.dart';

class ShellRouteWrapper extends StatefulWidget {
  const ShellRouteWrapper({super.key, required this.child});

  final Widget child;

  @override
  State<ShellRouteWrapper> createState() => _ShellRouteWrapperState();
}

class _ShellRouteWrapperState extends State<ShellRouteWrapper> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  bool isLargeSidebarExpaned = true;
  bool _isDataInitialized = false;

  @override
  void initState() {
    super.initState();
    // Initialize essential data when the app shell loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAppData();
    });
  }

  void _initializeAppData() {
    // Prevent duplicate initialization
    if (_isDataInitialized) {
      debugPrint('ShellRouteWrapper: Data already initialized, skipping');
      return;
    }
    
    debugPrint('ShellRouteWrapper: Initializing app data');
    try {
      // Initialize TaskProvider data only once
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      debugPrint('ShellRouteWrapper: Calling fetchInitialData on TaskProvider');
      
      // Fetch data immediately for faster startup
      taskProvider.fetchInitialData();

      // Load profile data once after login
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      debugPrint('ShellRouteWrapper: Loading profile data');
      profileProvider.loadProfile(context);

      // Load initial Notifications (WIP logs)
      final wipLogsProvider = Provider.of<WipLogsProvider>(context, listen: false);
      debugPrint('ShellRouteWrapper: Loading WIP notifications');
      wipLogsProvider.fetchWipLogs();

      // If already logged in, ensure WebSocket is connected and notifications are wired
      final wsProvider = Provider.of<ReminderWebSocketProvider>(context, listen: false);
      final notifProvider = Provider.of<NotificationProvider>(context, listen: false);
      // wsProvider.setContext(context); // Removed: using global navigator key
      // Fetch notification and show custom toast once per session
      notifProvider.fetchNotifications(isInitialLoad: true).then((latestMsg) {
        if (latestMsg != null && context.mounted) {
          ToastHelper.showTagNotification(context, latestMsg);
        }
      });

      // Only connect if not already
      if (!wsProvider.isConnected) {
        // Check if we have a userId saved (indicates logged in)
        TokenStorage().getUserId().then((userId) async {
          if (userId != null && userId.isNotEmpty) {
            await wsProvider.connect();
            debugPrint('ShellRouteWrapper: Auto-connected WS for logged-in user: $userId');
          } else {
            debugPrint('ShellRouteWrapper: Skipping WS connect (no userId)');
          }
        });
      }
      
      _isDataInitialized = true;
      debugPrint('ShellRouteWrapper: Data initialization completed');
    } catch (e) {
      debugPrint('Error initializing app data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Update context on every build to ensure notifications work after navigation
    try {
      final wsProvider = Provider.of<ReminderWebSocketProvider>(context, listen: false);
      final notifProvider = Provider.of<NotificationProvider>(context, listen: false);
      // wsProvider.setContext(context); // Removed: using global navigator key
      wsProvider.setNotificationProvider(notifProvider);
      
      final taskProvider = Provider.of<TaskProvider>(context, listen: false);
      // taskProvider.setContext(context); // Removed: dangerous pattern
    } catch (e) {
      debugPrint('Error updating notification context: $e');
    }

    final _mqSize = MediaQuery.sizeOf(context);
    final _isLaptop = rf.ResponsiveBreakpoints.of(context).largerThan(
      BreakpointName.MD.name,
    );
    final _theme = Theme.of(context);
    final _isDark = _theme.brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        
        final state = GoRouterState.of(context);
        final location = state.matchedLocation;
        
        // If we're not on the dashboard, navigate there first
        if (location != '/dashboard' && location != '/dashboard/ecommerce-admin') {
          debugPrint('PopScope: Not on dashboard ($location), redirecting to /dashboard');
          context.go('/dashboard');
        } else {
          // If already on dashboard, exit the app
          debugPrint('PopScope: Already on dashboard, exiting app');
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor:
            _isDark ? AcnooAppColors.kDark1 : AcnooAppColors.kPrimary50,
        drawer: _mqSize.width > 1240
            ? null
            : buildSidebar(_isLaptop && isLargeSidebarExpaned),
        bottomNavigationBar: (_isLaptop || _mqSize.width < 600) ? null : const FooterWidget(),
        body: rf.ResponsiveRowColumn(
          layout: rf.ResponsiveRowColumnType.ROW,
          rowCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Laptop & Desktop Sidebar
            if (_isLaptop)
              rf.ResponsiveRowColumnItem(
                columnFit: FlexFit.loose,
                child: buildSidebar(!isLargeSidebarExpaned),
              ),
  
            // Main Content
            rf.ResponsiveRowColumnItem(
              rowFit: FlexFit.tight,
              child: rf.ResponsiveRowColumn(
                layout: rf.ResponsiveRowColumnType.COLUMN,
                children: [
                  // Static Topbar
                  rf.ResponsiveRowColumnItem(
                    child: buildTopbar(_isLaptop),
                  ),
  
                  // Route Pages
                  rf.ResponsiveRowColumnItem(
                    columnFit: FlexFit.tight,
                    child: widget.child,
                  ),
  
                  // Footer
                  if (_isLaptop)
                    const rf.ResponsiveRowColumnItem(
                      child: FooterWidget(),
                    )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget buildTopbar(bool isLaptop) {
    return TopBarWidget(
      onMenuTap: () {
        if (isLaptop) {
          setState(() => isLargeSidebarExpaned = !isLargeSidebarExpaned);
        } else {
          scaffoldKey.currentState?.openDrawer();
        }
      },
    );
  }

  Widget buildSidebar(bool isExpanded) {
    return SideBarWidget(
      rootScaffoldKey: scaffoldKey,
      iconOnly: isExpanded,
    );
  }

  RouteBreadcrumbModel _getCurrentRouterParam(BuildContext context) {
    final state = GoRouterState.of(context);
    final location = state.matchedLocation;
    final path = state.uri.path;
    
    // Debug info to troubleshoot breadcrumb issues
    debugPrint('ShellRouteWrapper: MatchedLocation: $location, Path: $path');
    
    return routerParam[location] ?? 
           routerParam[path] ??
           const RouteBreadcrumbModel(
             title: 'N/A',
             parentRoute: 'N/A',
             childRoute: 'N/A',
           );
  }

  /// Check token validity and redirect if invalid
  Future<void> _checkTokenAndRedirectIfInvalid(BuildContext context) async {
    try {
      // Check if user is logged in
      final isLoggedIn = await TokenValidationService().isLoggedIn();
      if (!isLoggedIn && context.mounted) {
        debugPrint('ShellRouteWrapper: Token invalid, redirecting to login');
        await TokenValidationService().logoutAndRedirect(context);
      }
    } catch (e) {
      debugPrint('ShellRouteWrapper: Error checking token: $e');
    }
  }
}
