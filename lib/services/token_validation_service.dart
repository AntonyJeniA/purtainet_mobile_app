import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'dart:convert';
import 'dart:async';
import 'package:purta_i_net/auth_service.dart';
import 'package:purta_i_net/app/routes/app_routes.dart';

class TokenValidationService {
  static final TokenValidationService _instance =
      TokenValidationService._internal();
  factory TokenValidationService() => _instance;
  TokenValidationService._internal();

  // Cache the login status to avoid repeated checks
  bool? _cachedLoginStatus;
  DateTime? _lastCheckTime;
  static const _cacheDuration = Duration(seconds: 5);

  /// Validate JWT token and check if it's expired
  bool isTokenExpired(String? token) {
    if (token == null || token.isEmpty) {
      debugPrint('TokenValidationService: Token is null or empty');
      return true;
    }

    try {
      // Split the token to get the payload
      final parts = token.split('.');

      // Check if it's a JWT token (3 parts) or a simple token
      if (parts.length != 3) {
        // Not a JWT token - treat as a simple token that doesn't expire
        debugPrint(
            'TokenValidationService: Simple token format (not JWT) - treating as valid');
        return false; // Simple tokens are considered valid
      }

      // It's a JWT token - validate expiration
      // Decode the payload
      final payload = parts[1];
      // Add padding if needed
      final normalizedPayload = base64.normalize(payload);
      final payloadString = utf8.decode(base64Url.decode(normalizedPayload));
      final payloadMap = json.decode(payloadString) as Map<String, dynamic>;

      // Check expiration time
      final exp = payloadMap['exp'] as int?;
      if (exp == null) {
        debugPrint(
            'TokenValidationService: JWT token has no expiration - treating as valid');
        return false;
      }

      // Compare with current time (exp is in seconds)
      final currentTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      debugPrint(
          'TokenValidationService: Current time: $currentTime, Exp time: $exp');

      // If token is expired or will expire in the next 30 seconds
      if (exp <= currentTime + 30) {
        debugPrint(
            'TokenValidationService: JWT token is expired or about to expire');
        return true;
      }

      debugPrint('TokenValidationService: JWT token is valid');
      return false;
    } catch (e) {
      debugPrint('TokenValidationService: Error validating token: $e');
      return true; // Treat as expired if we can't validate
    }
  }

  /// Check if user is logged in by validating tokens (with caching)
  Future<bool> isLoggedIn({bool checkServer = false}) async {
    // Return cached result if still valid (and we're not forced to check server)
    if (!checkServer && _cachedLoginStatus != null && _lastCheckTime != null) {
      final timeSinceLastCheck = DateTime.now().difference(_lastCheckTime!);
      if (timeSinceLastCheck < _cacheDuration) {
        return _cachedLoginStatus!;
      }
    }

    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();

      // Check if token exists and is not expired locally
      if (jwtToken == null || jwtToken.isEmpty) {
        _cachedLoginStatus = false;
        _lastCheckTime = DateTime.now();
        return false;
      }

      final isLocalValid = !isTokenExpired(jwtToken);
      if (!isLocalValid) {
        _cachedLoginStatus = false;
        _lastCheckTime = DateTime.now();
        return false;
      }

      // If requested, check with the server to handle cross-platform logouts
      if (checkServer) {
        final isServerValid = await NewAuthService().validateSession();
        if (!isServerValid) {
          debugPrint('TokenValidationService: Session invalidated on server');
          _cachedLoginStatus = false;
          _lastCheckTime = DateTime.now();
          return false;
        }
      }

      _cachedLoginStatus = true;
      _lastCheckTime = DateTime.now();
      return true;
    } catch (e) {
      debugPrint('TokenValidationService: Error checking login status: $e');
      _cachedLoginStatus = false;
      _lastCheckTime = DateTime.now();
      return false;
    }
  }

  /// Clear the cache (call this after login/logout)
  void clearCache() {
    _cachedLoginStatus = null;
    _lastCheckTime = null;
  }

  Future<void> logoutAndRedirect(BuildContext context) async {
    debugPrint('TokenValidationService: Starting INSTANT logout and redirect');

    try {
      // 1. Clear local state IMMEDIATELY and SYNCHRONOUSLY
      // This is the most critical part to prevent GoRouter from redirecting back to dashboard
      _cachedLoginStatus = false; 
      _lastCheckTime = DateTime.now();
      _isAlreadyRedirecting = true;

      // 2. Clear local storage artifacts BEFORE the redirect
      await TokenStorage().deleteTokens();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_login_string');
      await prefs.remove('is_logged_in');
      
      debugPrint('TokenValidationService: Local state purged, triggering redirect...');

      // 3. TRIGGER REDIRECT - Use routerConfig directly for maximum reliability
      // This works even if the context is the root context (AcnooApp) which has no GoRouter ancestor
      AcnooAppRoutes.routerConfig.go('/authentication/signin');

      // 4. Perform server-side cleanup in the background
      // (We don't await this because it might be slow and the local state is already gone)
      NewAuthService().logout().catchError((e) => debugPrint("⚠️ Server logout failed: $e"));
      
      debugPrint('TokenValidationService: Logout and redirect sequence initiated');
    } catch (e) {
      debugPrint('TokenValidationService: Error during logout: $e');
      AcnooAppRoutes.routerConfig.go('/authentication/signin');
    }
  }

  bool _isAlreadyRedirecting = false;

  /// Periodically check token validity
  void startTokenValidation(BuildContext context) {
    debugPrint('TokenValidationService: Starting token validation');

    // Check periodically for cross-platform logouts (Changed from 1s to 30s to avoid server spam/timeouts)
    Timer.periodic(const Duration(seconds: 30), (timer) async {
      if (_isAlreadyRedirecting || !context.mounted) return;
      
      try {
        await _checkAndRedirectIfInvalid(context);
      } catch (e) {
        // Silently handle errors
      }
    });

    // Initial check
    Future.delayed(const Duration(milliseconds: 200), () {
      if (context.mounted) _checkAndRedirectIfInvalid(context);
    });
  }

  /// Check token validity and redirect if invalid
  Future<void> _checkAndRedirectIfInvalid(BuildContext context) async {
    if (!context.mounted || _isAlreadyRedirecting) return;

    try {
      // 1. Check local token status (Fastest)
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      if (jwtToken == null || jwtToken.isEmpty) return;

      // 2. Perform server check
      final valid = await isLoggedIn(checkServer: true);
      
      if (!valid && context.mounted && !_isAlreadyRedirecting) {
        _isAlreadyRedirecting = true;
        debugPrint('TokenValidationService: Session invalid, redirecting NOW');
        await logoutAndRedirect(context);
      }
    } catch (e) {
       // Network failure doesn't mean invalid session
    }
  }

  /// Check token validity when app resumes from background
  Future<void> checkOnAppResume(BuildContext context) async {
    debugPrint('TokenValidationService: Checking session on app resume');
    await _checkAndRedirectIfInvalid(context);
  }
}
