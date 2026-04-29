import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Web-specific cookie interceptor
/// Captures Set-Cookie headers and stores them
/// Adds Cookie headers to subsequent requests
class WebCookieInterceptor extends Interceptor {
  static const String _cookieKey = 'web_cookies';

  @override
  Future<void> onResponse(
      Response response, ResponseInterceptorHandler handler) async {
    // On web, Set-Cookie headers are automatically handled by the browser
    // We just log them for debugging
    final setCookieHeaders = response.headers['set-cookie'];
    if (setCookieHeaders != null && setCookieHeaders.isNotEmpty) {
      debugPrint('🍪 [WEB] Set-Cookie headers received (browser will handle):');
      for (var cookie in setCookieHeaders) {
        debugPrint('🍪 [WEB] $cookie');
      }
    } else {
      debugPrint('⚠️ [WEB] No Set-Cookie headers in response');
    }

    handler.next(response);
  }

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    debugPrint('🔍 [WEB] onRequest called for: ${options.uri}');

    // On web, we DON'T manually set Cookie headers
    // The browser automatically sends cookies when withCredentials: true is set
    // Trying to set Cookie header manually will cause "Refused to set unsafe header" error

    // Ensure withCredentials is set to true
    options.extra['withCredentials'] = true;

    debugPrint(
        '🍪 [WEB] withCredentials enabled - browser will send cookies automatically');
    debugPrint('🍪 [WEB] Request headers: ${options.headers}');

    handler.next(options);
  }

  /// Parse Set-Cookie headers and extract cookie name=value pairs
  String _parseCookies(List<String> setCookieHeaders) {
    final cookies = <String>[];

    for (var setCookie in setCookieHeaders) {
      // Extract the cookie name=value part (before the first semicolon)
      final parts = setCookie.split(';');
      if (parts.isNotEmpty) {
        cookies.add(parts[0].trim());
      }
    }

    return cookies.join('; ');
  }

  /// Clear all stored cookies
  static Future<void> clearCookies() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cookieKey);
      debugPrint('🍪 [WEB] Cookies cleared from SharedPreferences');
    } catch (e) {
      debugPrint('⚠️ [WEB] Failed to clear cookies: $e');
    }
  }
}
