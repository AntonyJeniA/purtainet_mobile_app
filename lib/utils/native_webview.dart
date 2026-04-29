import 'package:flutter/services.dart';

/// Native WebView launcher using platform channels
/// This bypasses Flutter plugin registration issues by using native Android WebView directly
class NativeWebView {
  static const platform = MethodChannel('com.mnsp.purtainetapp/webview');

  /// Opens a URL in a native Android WebView activity
  ///
  /// Parameters:
  /// - url: The URL to load
  /// - cookies: Optional cookies to inject (format: "name1=value1; name2=value2")
  /// - title: Optional title for the WebView screen
  ///
  /// Returns true if successfully opened, false otherwise
  static Future<bool> openUrl({
    required String url,
    String? cookies,
    String? title,
  }) async {
    try {
      print('🌐 NativeWebView: Opening URL in native WebView');
      print('   URL: $url');
      print('   Has cookies: ${cookies != null && cookies.isNotEmpty}');

      final Map<String, dynamic> arguments = {
        'url': url,
        'cookies': cookies ?? '',
        'title': title ?? 'Image Viewer',
      };

      final bool result = await platform.invokeMethod('openWebView', arguments);

      if (result) {
        print('✅ NativeWebView: Successfully opened');
      } else {
        print('❌ NativeWebView: Failed to open');
      }

      return result;
    } on PlatformException catch (e) {
      print('❌ NativeWebView Platform error: ${e.message}');
      print('   Code: ${e.code}');
      print('   Details: ${e.details}');
      return false;
    } catch (e) {
      print('❌ NativeWebView Error: $e');
      return false;
    }
  }

  /// Checks if native WebView is available on this platform
  static Future<bool> isAvailable() async {
    try {
      final bool result = await platform.invokeMethod('isAvailable');
      return result;
    } catch (e) {
      return false;
    }
  }
}
