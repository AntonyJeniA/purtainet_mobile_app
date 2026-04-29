import 'package:flutter/services.dart';

/// Native launcher that uses platform channels to open URLs
/// This bypasses Flutter plugin issues by using Android Intent directly
class NativeLauncher {
  static const platform = MethodChannel('com.mnsp.purtainetapp/launcher');

  /// Open URL in system browser using native Android Intent
  static Future<bool> openUrl(String url) async {
    try {
      final bool result = await platform.invokeMethod('openUrl', {'url': url});
      return result;
    } on PlatformException catch (e) {
      print('❌ Platform error opening URL: ${e.message}');
      return false;
    } catch (e) {
      print('❌ Error opening URL: $e');
      return false;
    }
  }
}
