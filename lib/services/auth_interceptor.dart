import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/app/routes/app_routes.dart';
import 'package:purta_i_net/auth_service.dart';

class AuthInterceptor extends Interceptor {
  final BuildContext? context;

  AuthInterceptor({this.context});

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    // 1. Check if we should skip this interceptor for this request
    if (options.extra['skipAuthInterceptor'] == true) {
      debugPrint('🔵 AuthInterceptor: Skipping for ${options.uri}');
      return handler.next(options);
    }

    // Skip verbose logging for get_profile_pic to reduce noise
    final isProfilePic = options.uri.toString().contains('get_profile_pic');
    
    if (!isProfilePic) {
      debugPrint(
          '🔵 AuthInterceptor: onRequest - Method: ${options.method}, URI: ${options.uri}');
      debugPrint('   Headers: ${options.headers.keys.toList()}');
    }

    // Add JWT token and auth key to request headers
    try {
      final jwtToken = await TokenStorage().getJwtToken();
      final authKey = await TokenStorage().getAuthKey();

      if (jwtToken != null && jwtToken.isNotEmpty) {
        // Add JWT token as a custom header
        options.headers['JWTAuth'] = jwtToken;
        if (!isProfilePic) debugPrint('🔑 AuthInterceptor: Added JWT token to headers');
      }

      if (authKey != null && authKey.isNotEmpty) {
        // Add auth key as a custom header
        options.headers['ProjectAuth'] = authKey;
        if (!isProfilePic) debugPrint('🔑 AuthInterceptor: Added auth key to headers');
      }
    } catch (e) {
      debugPrint('⚠️ AuthInterceptor: Error adding auth headers: $e');
    }

    super.onRequest(options, handler);
  }

  @override
  Future<void> onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    // Check if the response is actually a redirect to the login page (Session Expired)
    // This happens when the API returns a 200 OK with the login page HTML instead of a 401
    final uri = response.realUri.toString();
    final isLoginUrl = uri.contains('/login') || uri.contains('users/login');
    
    // Also check content for login page signatures if it's a string response
    bool looksLikeLoginPage = false;
    if (response.data is String) {
      final content = response.data as String;
      if (content.contains('name="loginToken"') || 
          content.contains('name="login_string"')) {
        looksLikeLoginPage = true;
      }
    }

    if (isLoginUrl || looksLikeLoginPage) {
      debugPrint('AuthInterceptor: Detected login page in response (Session Expired)');
      
      // Double check if we are already on the login page to avoid loops
      // We can't easily check the current route here, but we can check if the REQUEST was for login
      final requestPath = response.requestOptions.uri.path;
      if (!requestPath.contains('/login') && !requestPath.contains('users/login')) {
         debugPrint('AuthInterceptor: Original request was $requestPath, but got login page.');
         
         // Verify if session is truly invalid to avoid false positives
         // We do this by checking if we have tokens locally but server sent login page
         final hasTokens = await TokenStorage().hasValidTokens();
         if (hasTokens) {
             debugPrint('AuthInterceptor: Local tokens exist but server returned login page. Session likely expired.');
             await _handleSessionExpiry(handler, response.requestOptions);
             return;
         }
      }
    }

    super.onResponse(response, handler);
  }

  Future<void> _handleSessionExpiry(dynamic handler, RequestOptions requestOptions) async {
      debugPrint('AuthInterceptor: Handling session expiry...');
      
      // Clear tokens
      await _clearTokens();

      // Redirect to login
      debugPrint('AuthInterceptor: Redirecting to login page...');
      AcnooAppRoutes.routerConfig.go('/authentication/signin');

      // Create a fake 401 error to stop the request chain locally
      final error = DioException(
        requestOptions: requestOptions,
        error: 'Session expired',
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 401,
          statusMessage: 'Session Expired',
        ),
      );
      
      if (handler is ErrorInterceptorHandler) {
        handler.reject(error);
      } else if (handler is ResponseInterceptorHandler) {
        // If we serve from onResponse, we can't easily 'reject'. 
        // We might just have to let it pass or return a dummy response.
        // But since we navigated away, it matters less.
        // Ideally we should throw, but onResponse expects void.
      }
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    debugPrint(
        'AuthInterceptor: onError - Method: ${err.requestOptions.method}, Status: ${err.response?.statusCode}');
    debugPrint('AuthInterceptor: onError - Message: ${err.message}');

    // Check if the error is due to unauthorized access (token expired or invalid)
    if (err.response?.statusCode == 401) {
      debugPrint('AuthInterceptor: 401 Unauthorized detected');
      await _handleSessionExpiry(handler, err.requestOptions);
      return;
    }

    super.onError(err, handler);
  }

  /// Clear all authentication tokens from storage
  Future<void> _clearTokens() async {
    debugPrint('AuthInterceptor: Clearing all authentication tokens');
    try {
      // Use the centralized logout method for consistency
      await NewAuthService().logout();
      debugPrint('AuthInterceptor: All tokens cleared successfully');
    } catch (e) {
      debugPrint('AuthInterceptor: Error clearing tokens: $e');
    }
  }
}
