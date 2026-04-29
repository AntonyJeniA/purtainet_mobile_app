import 'package:flutter/services.dart';

class IntentService {
  static const _channel = MethodChannel('com.mnsp.purtainetapp/contact_intent');

  /// Checks if the app was opened with a contact intent.
  /// Returns a map with 'name' and 'phone' if found, otherwise null.
  static Future<Map<String, String?>?> getPendingContact() async {
    try {
      final Map<dynamic, dynamic>? result = await _channel.invokeMethod('getPendingContact');
      if (result == null) return null;
      
      // Check if both name and phone are null (no real data)
      if (result['name'] == null && result['phone'] == null) return null;
      
      return Map<String, String?>.from(result);
    } catch (e) {
      // ignore: avoid_print
      print('Error getting pending contact: $e');
      return null;
    }
  }
}
