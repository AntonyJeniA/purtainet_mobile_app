import 'package:flutter/material.dart';
import 'package:purta_i_net/utils/native_webview.dart';
import 'package:purta_i_net/utils/native_launcher.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/api_client.dart';

/// Helper class for viewing images with proper authentication
class ImageViewerHelper {
  /// Opens an image URL with authentication
  ///
  /// Tries native WebView first (in-app), falls back to browser if needed
  static Future<bool> viewImage({
    required String imageUrl,
    String? title,
    BuildContext? context,
  }) async {
    try {
      debugPrint('🖼️ ImageViewerHelper: Opening $imageUrl');

      // Get authentication cookies
      final tokenStorage = TokenStorage();
      final apiClient = ApiClient();
      final jwtToken = await tokenStorage.getJwtToken();

      String cookieString = '';
      dynamic cookiesRaw = apiClient.dio.options.headers['cookie'];

      if (cookiesRaw is List) {
        cookieString = cookiesRaw.join('; ');
      } else if (cookiesRaw != null) {
        cookieString = cookiesRaw.toString();
      }

      if (cookieString.isEmpty && jwtToken != null) {
        cookieString = 'ci_session=$jwtToken';
      }

      // Try native WebView first (in-app viewing)
      debugPrint('🌐 Attempting native WebView...');
      final webViewSuccess = await NativeWebView.openUrl(
        url: imageUrl,
        cookies: cookieString,
        title: title ?? 'Image Viewer',
      );

      if (webViewSuccess) {
        debugPrint('✅ Opened in native WebView (in-app)');
        return true;
      }

      // Fallback to external browser
      debugPrint('⚠️ Native WebView unavailable, using browser');
      final browserSuccess = await NativeLauncher.openUrl(imageUrl);

      if (browserSuccess) {
        debugPrint('✅ Opened in external browser');
        return true;
      }

      throw Exception('Both WebView and browser failed');
    } catch (e) {
      debugPrint('❌ ImageViewerHelper error: $e');

      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to open image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }

      return false;
    }
  }

  /// Checks if native WebView is available
  static Future<bool> isNativeWebViewAvailable() async {
    return await NativeWebView.isAvailable();
  }
}
