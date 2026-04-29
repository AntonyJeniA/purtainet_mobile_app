// lib/services/browser_title_service_io.dart
// Stub implementation for non-web platforms

import 'package:flutter/foundation.dart';

class BrowserTitleService {
  static const String _baseTitle = 'purta i net';
  
  /// Update the browser tab title with notification count (no-op on mobile)
  static void updateTitle(int notificationCount) {
    debugPrint('🏷️ Browser title update skipped (not web platform)');
  }
  
  /// Reset the browser tab title to default (no-op on mobile)
  static void resetTitle() {
    debugPrint('🏷️ Browser title reset skipped (not web platform)');
  }
}
