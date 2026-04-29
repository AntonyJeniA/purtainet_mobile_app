// lib/app/pages/authentication/signin_view.dart

// 🐦 Flutter imports:
import 'package:purta_i_net/allemailsfunctions.dart';
import 'package:purta_i_net/auth_service.dart'; // NEW AUTH SERVICE
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:feather_icons/feather_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purta_i_net/tokenstorage.dart';

// 🌎 Project imports:
import '../../../dev_utils/dev_utils.dart';
import '../../../generated/l10n.dart' as l;
import '../../core/helpers/fuctions/helper_functions.dart';
import '../../core/helpers/fuctions/toast_helper.dart';
import '../../core/static/static.dart';
import '../../widgets/widgets.dart';
import '../../widgets/floating_label_field.dart';
import '../../../providers/reminder_websocket_provider.dart';
import '../../../app/providers/notification_provider.dart';
import '../../core/app_config/app_config.dart';
import '../../../services/google_signin_service.dart';

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:purta_i_net/services/notification_service.dart';
import 'package:purta_i_net/services/account_service.dart';

class SigninView extends StatefulWidget {
  const SigninView({super.key});

  @override
  State<SigninView> createState() => _SigninViewState();
}

class _SigninViewState extends State<SigninView> {
  // --- STATE VARIABLES ---
  bool rememberMe = false;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  // final AuthService _authService = AuthService(); // OLD SERVICE - COMMENTED OUT
  final NewAuthService _authService = NewAuthService(); // NEW SERVICE
  final GoogleSignInService _googleSignInService = GoogleSignInService();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _contextSet = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedEmail();
    _requestAllPermissions();
  }

  Future<void> _requestAllPermissions() async {
    // Proactively request permissions as requested by user
    try {
      // 1. Contacts
      await FlutterContacts.requestPermission(readonly: true);
      
      // 2. Location
      await Permission.location.request();
      
      // 3. Notifications
      if (!kIsWeb) {
        // Use both to be 100% sure the system dialog pops up
        await Permission.notification.request();
        await NotificationService().requestPermission();
      }
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set context for services to enable 401 error handling (only once)
    if (!_contextSet) {
      _authService.setContext(context);
      _googleSignInService.setContext(context);
      _contextSet = true;
    }
  }

  Future<void> _loadRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final String? rememberedEmail = prefs.getString('remembered_email');

    if (rememberedEmail != null && mounted) {
      setState(() {
        _emailController.text = rememberedEmail;
        rememberMe = true;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _googleSignInService.signInWithGoogle();

      if (response['status'] == 'success' && mounted) {
        final prefs = await SharedPreferences.getInstance();

        // Persist all auth artifacts for WebSocket usage
        try {
          final jwt = response['jwt_token'] ?? response['token'];
          final authKey = response['auth_key'] ??
              response['p_auth_key'] ??
              response['authKey'];
          final userId =
              response['user_id']?.toString() ?? response['userId']?.toString();
          if (jwt != null) {
            await prefs.setString('jwt_token', jwt);
            debugPrint('DEBUG: jwt_token saved successfully.');
          }
          // Also store via TokenStorage for unified access
          try {
            if (jwt != null && authKey != null && userId != null) {
              await TokenStorage()
                  .saveAllData(jwtToken: jwt, authKey: authKey, userId: userId);
              debugPrint('DEBUG: TokenStorage.saveAllData completed');
            } else {
              // Fallback: save whatever is present to not block WS (userId is essential)
              if (userId != null) {
                await TokenStorage().saveAllData(
                  jwtToken: jwt ?? (await TokenStorage().getJwtToken() ?? ''),
                  authKey: authKey ?? (await TokenStorage().getAuthKey() ?? ''),
                  userId: userId,
                );
              }
            }
          } catch (e) {
            debugPrint('DEBUG: TokenStorage saveAllData error: $e');
          }
        } catch (e) {
          debugPrint('DEBUG: Failed to persist auth artifacts: $e');
        }

        // Connect to reminder WebSocket after successful login
        try {
          final reminderProvider =
              Provider.of<ReminderWebSocketProvider>(context, listen: false);
          final notificationProvider =
              Provider.of<NotificationProvider>(context, listen: false);
          // reminderProvider.setContext(context); // Removed: Use global context
          reminderProvider.setNotificationProvider(notificationProvider);
          await reminderProvider.connect();
          debugPrint(
              'DEBUG: Connected to reminder WebSocket after Google sign-in');
        } catch (e) {
          debugPrint('DEBUG: Failed to connect to reminder WebSocket: $e');
          // Don't block login if WebSocket connection fails
        }

        // Register device token for notifications
        try {
          final userId = response['user_id']?.toString() ?? response['userId']?.toString();
          if (userId != null) {
            _registerFCMToken(userId);
          }
        } catch (e) {
          debugPrint('DEBUG: Failed to register device token: $e');
        }

        // Create Purtainet Storage Account on Device
        try {
           final userName = response['name'] ?? response['full_name'] ?? 'purtainet';
           AccountService.createPurtaAccount(userName);
        } catch (e) {
          debugPrint('DEBUG: Failed to create device account: $e');
        }

        context.go('/dashboard');
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'An unknown error occurred.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'The server responded with an unexpected error. Please contact support.';
      });
      debugPrint('Google Sign-In UI error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleLogin() async {
    // This now triggers validation on all fields before submitting.
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _authService.login(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      if (response['status'] == 'success' && mounted) {
        debugPrint('DEBUG: ========== LOGIN SUCCESS ==========');
        debugPrint('DEBUG: Response: $response');

        // Tokens are already saved by NewAuthService.login()
        debugPrint('DEBUG: Tokens already saved by NewAuthService');

        try {
          // Handle "Remember Me" functionality
          final prefs = await SharedPreferences.getInstance();
          if (rememberMe) {
            await prefs.setString(
                'remembered_email', _emailController.text.trim());
            debugPrint('DEBUG: "Remember Me" saved');
          } else {
            await prefs.remove('remembered_email');
            debugPrint('DEBUG: "Remember Me" removed');
          }
        } catch (e) {
          debugPrint('DEBUG: Remember Me error (non-critical): $e');
        }

        // Connect to reminder WebSocket after successful login (non-blocking)
        try {
          final reminderProvider =
              Provider.of<ReminderWebSocketProvider>(context, listen: false);
          final notificationProvider =
              Provider.of<NotificationProvider>(context, listen: false);
          // reminderProvider.setContext(context); // Removed: Use global context
          reminderProvider.setNotificationProvider(notificationProvider);
          // Fetch latest notification and show as custom toast
          notificationProvider.fetchNotifications().then((latestMsg) {
            if (latestMsg != null && mounted) {
              ToastHelper.showTagNotification(context, latestMsg);
            }
          });
          
          debugPrint('DEBUG: WebSocket connection and Notification fetch initiated');
        } catch (e) {
          debugPrint('DEBUG: WebSocket/Notification error (non-critical): $e');
        }

        debugPrint('DEBUG: About to navigate to /dashboard');

        // Register device token for notifications
        try {
          final userId = await TokenStorage().getUserId();
          if (userId != null) {
            _registerFCMToken(userId);
          }
        } catch (e) {
          debugPrint('DEBUG: Failed to register device token: $e');
        }

        // Create Purtainet Storage Account on Device
        try {
           final userName = response['name'] ?? response['full_name'] ?? 'purtainet';
           AccountService.createPurtaAccount(userName);
        } catch (e) {
          debugPrint('DEBUG: Failed to create device account: $e');
        }

        if (mounted) {
          context.go('/dashboard');
          debugPrint('DEBUG: Navigation command executed');
        } else {
          debugPrint('DEBUG: ERROR - Widget not mounted, cannot navigate');
        }
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'An unknown error occurred.';
        });
      }
    } catch (e, stackTrace) {
      debugPrint('DEBUG: ========== LOGIN ERROR ==========');
      debugPrint('DEBUG: Error: $e');
      debugPrint('DEBUG: StackTrace: $stackTrace');
      if (mounted) {
        setState(() {
          _errorMessage =
              'The server responded with an unexpected error. Please contact support.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _registerFCMToken(String userId) async {
    try {
      final notificationService = NotificationService();
      // Initialize if not done
      await notificationService.init();
      
      final token = await notificationService.getDeviceToken();
      if (token != null) {
        final success = await _authService.registerDeviceToken(
          userId: userId,
          deviceToken: token,
        );
        if (success) {
          debugPrint('✅ Device token registered successfully for user $userId');
        } else {
          debugPrint('❌ Device token registration failed for user $userId');
        }
      } else {
        debugPrint('⚠️ Could not get FCM token for registration');
      }
    } catch (e) {
      debugPrint('❌ Error registering device token: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktopView = screenWidth >= 1200;

    final ssoButtonStyle = OutlinedButton.styleFrom(
      side: BorderSide(color: theme.colorScheme.outline),
      foregroundColor: theme.colorScheme.onTertiary,
      padding: rf.ResponsiveValue<EdgeInsetsGeometry?>(
        context,
        conditionalValues: [
          const rf.Condition.between(
            start: 0,
            end: 576,
            value: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        ],
      ).value,
    );

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: Stack(
          children: [
            Row(
              children: [
            Flexible(
              child: Container(
                child: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 375),
                      child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      lang.signIn,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 10),
                                    Text.rich(
                                      TextSpan(
                                        text: lang.needAnAccount,
                                        children: [
                                          TextSpan(
                                            text: lang.signUp,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                                    color: theme
                                                        .colorScheme.primary),
                                            recognizer: TapGestureRecognizer()
                                              ..onTap = () => context.push(
                                                  '/authentication/signup'),
                                          ),
                                        ],
                                      ),
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                              color: theme
                                                  .checkboxTheme.side?.color),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: OutlinedButton.icon(
                                            onPressed: _isLoading
                                                ? null
                                                : _handleGoogleSignIn,
                                            label: Text(lang.useGoogle),
                                            icon: getImageType(
                                                AcnooStaticImage.googleIcon,
                                                height: 14,
                                                width: 14),
                                            style: ssoButtonStyle,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: OutlinedButton.icon(
                                            onPressed: () {},
                                            label: Text(lang.useApple),
                                            icon: getImageType(
                                                AcnooStaticImage.appleIcon,
                                                height: 14,
                                                width: 14),
                                            style: ssoButtonStyle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        Flexible(
                                            child: Container(
                                                height: 1,
                                                color:
                                                    theme.colorScheme.outline)),
                                        const SizedBox(width: 10),
                                        Text(lang.or,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith()),
                                        const SizedBox(width: 10),
                                        Flexible(
                                            child: Container(
                                                height: 1,
                                                color:
                                                    theme.colorScheme.outline)),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    FloatingLabelField(
                                      controller: _emailController,
                                      label: 'Email / Mobile No',
                                      hintText: 'Enter Email or Mobile Number',
                                      animatedHints: const [
                                        'e.g. john@example.com',
                                        'e.g. 9360058179',
                                        'e.g. user@company.com',
                                      ],
                                      prefixIcon: Icons.person_outline,
                                      helpText:
                                          'Enter your email address or mobile number',
                                      keyboardType: TextInputType.text,
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Please enter your email or mobile number';
                                        }
                                        
                                        // Check if it's a phone number (10 digits)
                                        final phoneRegex = RegExp(r'^\d{10}$');
                                        // Check if it's an email
                                        final emailRegex = RegExp(
                                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                                        
                                        if (!phoneRegex.hasMatch(value.trim()) && 
                                            !emailRegex.hasMatch(value.trim())) {
                                          return 'Please enter a valid email or 10-digit mobile number';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),
                                    FloatingLabelField(
                                      controller: _passwordController,
                                      label: lang.password,
                                      hintText: lang.enterYourPassword,
                                      animatedHints: const [
                                        'Enter your password',
                                        'Your secure password',
                                        'Password here',
                                      ],
                                      prefixIcon: Icons.lock_outline,
                                      helpText:
                                          'Enter your password to sign in',
                                      obscureText: !_isPasswordVisible,
                                      autovalidateMode:
                                          AutovalidateMode.onUserInteraction,
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(() =>
                                            _isPasswordVisible =
                                                !_isPasswordVisible),
                                        icon: Icon(_isPasswordVisible
                                            ? FeatherIcons.eye
                                            : FeatherIcons.eyeOff),
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter your password';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 20),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Flexible(
                                          child: Text.rich(
                                            TextSpan(
                                              children: [
                                                WidgetSpan(
                                                  alignment:
                                                      PlaceholderAlignment
                                                          .middle,
                                                  child: SizedBox.square(
                                                    dimension: 16,
                                                    child: Checkbox(
                                                      value: rememberMe,
                                                      onChanged: (value) =>
                                                          setState(
                                                        () =>
                                                            rememberMe = value!,
                                                      ),
                                                      visualDensity:
                                                          const VisualDensity(
                                                        horizontal: -4,
                                                        vertical: -2,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const WidgetSpan(
                                                  child: SizedBox(width: 6),
                                                ),
                                                TextSpan(
                                                  text: lang.rememberMe,
                                                  mouseCursor:
                                                      SystemMouseCursors.click,
                                                  recognizer:
                                                      TapGestureRecognizer()
                                                        ..onTap =
                                                            () => setState(
                                                                  () => rememberMe =
                                                                      !rememberMe,
                                                                ),
                                                ),
                                              ],
                                            ),
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              color: theme
                                                  .checkboxTheme.side?.color,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        Text.rich(
                                          TextSpan(
                                            text: lang.forgotPassword,
                                            mouseCursor:
                                                SystemMouseCursors.click,
                                            recognizer: TapGestureRecognizer()
                                              ..onTap = () =>
                                                  _handleForgotPassword(
                                                      context),
                                          ),
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                            color: theme.primaryColor,
                                          ),
                                        )
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    if (_errorMessage != null)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 16.0),
                                        child: Text(
                                          _errorMessage!,
                                          style: TextStyle(
                                              color: theme.colorScheme.error),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    SizedBox(
                                      width: double.maxFinite,
                                      child: ElevatedButton(
                                        onPressed:
                                            _isLoading ? null : _handleLogin,
                                        child: _isLoading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white),
                                              )
                                            : Text(lang.signIn),
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
            if (isDesktopView)
              Container(
                constraints: BoxConstraints(
                  maxWidth: screenWidth * 0.55,
                  maxHeight: double.maxFinite,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                ),
                child: getImageType(
                  AcnooStaticImage.signInCover,
                  fit: BoxFit.contain,
                  height: double.maxFinite,
                ),
              ),
          ],
        ),
        const Positioned(
              right: 16,
              bottom: 16,
              child: Text(
                "V 1.0.3",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                  fontWeight: FontWeight.bold
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleForgotPassword(BuildContext context) async {
    final _result = await showDialog(
      context: context,
      builder: (context) {
        return const ForgotPasswordDialog();
      },
    );
    devLogger(_result.toString());
  }
}

class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await _authService
          .sendPasswordResetLink(_emailController.text.trim());
      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _successMessage =
                response['message'] ?? 'Reset link sent successfully.';
          });
        } else {
          setState(() {
            _errorMessage = response['message'] ?? 'An error occurred.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An unexpected error occurred. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final lang = l.S.of(context);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lang.forgotPassword,
                    style: _theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_successMessage == null)
                    Column(
                      children: [
                        Text(
                          lang.enterYourEmailWeWillSendYouALinkToResetYourPassword,
                          style: _theme.textTheme.bodyLarge?.copyWith(),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FloatingLabelField(
                          controller: _emailController,
                          label: lang.email,
                          hintText: lang.enterYourEmailAddress,
                          animatedHints: const [
                            'e.g. john@example.com',
                            'e.g. user@company.com',
                            'e.g. admin@domain.com',
                          ],
                          prefixIcon: Icons.email_outlined,
                          helpText:
                              'Enter your email to receive password reset link',
                          keyboardType: TextInputType.emailAddress,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter your email';
                            }
                            final emailRegex =
                                RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                            if (!emailRegex.hasMatch(value.trim())) {
                              return 'Please enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: _theme.colorScheme.error),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        SizedBox(
                          width: double.maxFinite,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleSendResetLink,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(lang.send),
                          ),
                        ),
                      ],
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 24.0),
                      child: Column(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Colors.green.shade700,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _successMessage!,
                            style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
