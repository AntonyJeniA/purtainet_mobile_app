// lib/main.dart

// 🐦 Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

// 📦 Package imports:
import 'package:app_badger/app_badger.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:responsive_grid/responsive_grid.dart';
import 'package:url_strategy/url_strategy.dart';
import 'services/notification_service.dart';
import 'services/intent_service.dart';

// 🌎 Project imports:
import 'app/core/app_config/app_config.dart';
import 'app/core/static/static.dart';
import 'app/core/theme/theme.dart';
import 'app/providers/providers.dart';
import 'app/routes/app_routes.dart';
import 'generated/l10n.dart';
import 'app/providers/task_provider.dart';
import 'app/providers/notification_provider.dart';
import 'app/providers/profile_provider.dart';
import 'app/providers/diary_provider.dart';
import 'app/providers/contact_provider.dart';
import 'app/models/_chat_model.dart';
import 'providers/reminder_websocket_provider.dart';
import 'app/providers/chat_notification_provider.dart';
import 'services/token_validation_service.dart';
import 'app/providers/wip_logs_provider.dart';
import 'services/api_client.dart';
import 'services/desktop_notification_service_web.dart'
    if (dart.library.io) 'services/desktop_notification_service_io.dart';
import 'app/providers/travel_provider.dart';
import 'package:purta_i_net/app/providers/travel_rates_provider.dart';
import 'package:purta_i_net/app/providers/vehicles_provider.dart';
import 'package:purta_i_net/app/providers/attendance_types_provider.dart';
import 'package:purta_i_net/services/app_update_service.dart';


Future<void> main() async {
  try {
    setPathUrlStrategy();
    WidgetsFlutterBinding.ensureInitialized();
    debugPrint('✅ Flutter binding initialized');

    // Initialize persistent cookie storage
    await ApiClient().initPersistentCookies();
    debugPrint('✅ Cookie storage initialized');

    // Initialize notification service early
    if (!kIsWeb) {
      await NotificationService().init();
      debugPrint('✅ Notification service initialized');
    }
  } catch (e) {
    debugPrint('❌ Error during startup initialization: $e');
  }

  // Web-specific notification service
  if (kIsWeb) {
    try {
      await DesktopNotificationService.instance.initialize();
      await DesktopNotificationService.instance.requestPermission();
    } catch (e) {
      debugPrint('❌ Error initializing web notifications: $e');
    }
  }

  ResponsiveGridBreakpoints.value = ResponsiveGridBreakpoints(
    sm: 576,
    md: 1240,
    lg: double.infinity,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppThemeProvider()),
        ChangeNotifierProvider(create: (_) => AppLanguageProvider()),
        ChangeNotifierProvider(create: (_) => ECommerceMockProductsNotifier()),
        ChangeNotifierProvider(create: (_) => ComposeProvider()),
        ChangeNotifierProvider(create: (context) => NotificationProvider()),
        ChangeNotifierProvider(create: (context) => ChatNotificationProvider()),
        ChangeNotifierProvider(create: (context) => ProfileProvider()),
        ChangeNotifierProvider(
            create: (context) => ReminderWebSocketProvider()),
        ChangeNotifierProvider(create: (context) => TaskProvider()),
        ChangeNotifierProvider(create: (context) => WipLogsProvider()),
        ChangeNotifierProvider(create: (context) => DiaryProvider()),
        ChangeNotifierProvider(create: (context) => ContactProvider()),
        ChangeNotifierProvider(create: (context) => DailyLogsProvider()),
        ChangeNotifierProvider(create: (context) => AdditionalLogProvider()),
        ChangeNotifierProvider(create: (context) => WorkDoneProvider()),
        ChangeNotifierProvider(create: (context) => StocksProvider()),
        ChangeNotifierProvider(create: (context) => TravelProvider()),
        ChangeNotifierProvider(create: (context) => VehiclesProvider()),
        ChangeNotifierProvider(create: (context) => TravelRatesProvider()),
        ChangeNotifierProvider(create: (context) => AttendanceTypesProvider()),
      ],
      child: const AcnooApp(),
    ),
  );
}

class AcnooApp extends StatefulWidget {
  const AcnooApp({super.key});
  @override
  State<AcnooApp> createState() => _AcnooAppState();
}

class _AcnooAppState extends State<AcnooApp> with WidgetsBindingObserver {
  static bool _initialNotificationsLoaded = false;
  bool _isFirstResume = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_initialNotificationsLoaded) return;
      try {
        final notificationProvider =
            Provider.of<NotificationProvider>(context, listen: false);
        final chatUsers = MaanDemoGig.usersList;
        for (var user in chatUsers) {
          if (user.unreadCount > 0) {
            notificationProvider.addNotification(
              title: "New messages from ${user.influencerName}",
              subtitle: "You have ${user.unreadCount} unread messages.",
              uniqueIdString: user.influencerName,
            );
          }
        }

        // Set context and notification provider for reminder WebSocket notifications
        final reminderProvider =
            Provider.of<ReminderWebSocketProvider>(context, listen: false);
        // reminderProvider.setContext(context); // Removed: Use global context
        reminderProvider.setNotificationProvider(notificationProvider);

        // Connect to WebSocket for real-time notifications (reduced delay for faster startup)
        Future.delayed(const Duration(milliseconds: 500), () {
          try {
            reminderProvider.connect();
            debugPrint('✅ WebSocket connection initiated');
          } catch (e) {
            debugPrint('❌ Error connecting to WebSocket: $e');
          }
        });

        _initialNotificationsLoaded = true;
        debugPrint('✅ Initial notifications loaded');
      } catch (e) {
        debugPrint('❌ Error loading initial notifications: $e');
      }

      // Proactive Location Permission Request on Startup (Delayed slightly for reliability)
      Future.delayed(const Duration(seconds: 2), () {
        _requestLocationPermission();
      });

      // Request notification permissions after a longer delay to avoid dialog overlap
      if (!kIsWeb) {
        Future.delayed(const Duration(seconds: 5), () async {
          try {
            final granted = await NotificationService().requestPermission();
            if (granted) {
              debugPrint('✅ Notification permission granted');
            } else {
              debugPrint('⚠️ Notification permission denied');
            }
          } catch (e) {
            debugPrint('❌ Error requesting notification permission: $e');
          }
        });
      }

      // Start token validation
      try {
        TokenValidationService().startTokenValidation(context);
        debugPrint('✅ Token validation service started');
      } catch (e) {
        debugPrint('❌ Error starting token validation service: $e');
      }
      
      // Check for contact intents from system
      _checkContactIntent();
      
      // Check for app updates on startup
      AppUpdateService().checkForUpdate(context);
    });
  }

  Future<void> _checkContactIntent() async {
    try {
      final pending = await IntentService.getPendingContact();
      if (pending != null) {
        debugPrint('🎯 Found pending contact intent: $pending');
        // Delay slightly to allow the app to stabilize before navigation
        Future.delayed(const Duration(milliseconds: 800), () {
          AcnooAppRoutes.routerConfig.push('/contact-book/add', extra: pending);
        });
      }
    } catch (e) {
      debugPrint('❌ Error checking contact intent: $e');
    }
  }

  Future<void> _requestLocationPermission() async {
    try {
      debugPrint('🔍 Checking location permissions...');
      
      // Use Permission.location instead of Geolocator for the initial prompt
      // as it's more reliable for triggering the system dialog.
      var status = await Permission.location.status;
      
      if (status.isDenied) {
        debugPrint('🎯 Requesting location permission...');
        status = await Permission.location.request();
      }

      if (status.isGranted) {
        debugPrint('✅ Location permission granted');
        // Check if service is enabled
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          debugPrint('⚠️ Location services (GPS) are disabled. User may need to enable them in settings.');
        }
      } else if (status.isPermanentlyDenied) {
        debugPrint('⚠️ Location permission permanently denied');
      }
    } catch (e) {
      debugPrint('❌ Error requesting location permission: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      if (_isFirstResume) {
        _isFirstResume = false;
      } else {
        // Check for app updates
        AppUpdateService().checkForUpdate(context);
        
        // Check token validity when app resumes from background
        try {
          TokenValidationService().checkOnAppResume(context);
        } catch (e) {
          debugPrint('❌ Error checking token on app resume: $e');
        }

        if (!kIsWeb) {
          try {
            AppBadger.removeBadge();
          } catch (e) {
            debugPrint('❌ Error removing badge: $e');
          }
        }
        
        // Check for contact intents when resumed
        _checkContactIntent();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AppThemeProvider, AppLanguageProvider>(
      builder: (context, appTheme, appLang, child) {
        return rf.ResponsiveBreakpoints.builder(
          breakpoints: [
            rf.Breakpoint(
                start: BreakpointName.XS.start,
                end: BreakpointName.XS.end,
                name: BreakpointName.XS.name),
            rf.Breakpoint(
                start: BreakpointName.SM.start,
                end: BreakpointName.SM.end,
                name: BreakpointName.SM.name),
            rf.Breakpoint(
                start: BreakpointName.MD.start,
                end: BreakpointName.MD.end,
                name: BreakpointName.MD.name),
            rf.Breakpoint(
                start: BreakpointName.LG.start,
                end: BreakpointName.LG.end,
                name: BreakpointName.LG.name),
            rf.Breakpoint(
                start: BreakpointName.XL.start,
                end: BreakpointName.XL.end,
                name: BreakpointName.XL.name),
          ],
          child: MaterialApp.router(
            title: AppConfig.appName,
            theme: AcnooAppTheme.kLightTheme(
              primaryColor: appTheme.primaryColor,
              fontFamily: appTheme.fontFamily,
            ),
            themeMode: appTheme.themeMode,
            darkTheme: AcnooAppTheme.kDarkTheme(
              primaryColor: appTheme.primaryColor,
              fontFamily: appTheme.fontFamily,
            ),
            builder: (context, child) => Container(
              color: Theme.of(context).colorScheme.surface, // Prevent flash during route transition
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(rf.ResponsiveValue<double>(
                          context,
                          conditionalValues: [],
                          defaultValue: 1.0)
                      .value),
                ),
                child: Directionality(
                  textDirection: appLang.isRTL
                      ? TextDirection.rtl
                      : Directionality.of(context),
                  child: Stack(
                    children: [
                      Positioned.fill(child: child ?? const SizedBox.shrink()),
                      if (kDebugMode)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Material(
                              child: Text("${MediaQuery.sizeOf(context)}")),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            locale: appLang.currentLocale,
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            routerConfig: AcnooAppRoutes.routerConfig,
            debugShowCheckedModeBanner: false,
          ),
        );
      },
    );
  }
}
