// lib/services/browser_title_service.dart

import 'package:flutter/foundation.dart';
import 'dart:html' as html;

class BrowserTitleService {
  static const String _baseTitle = 'purta i net';
  
  /// Update the browser tab title with notification count
  static void updateTitle(int notificationCount) {
    if (kIsWeb) {
      try {
        if (notificationCount > 0) {
          html.document.title = '($notificationCount) $_baseTitle';
        } else {
          html.document.title = _baseTitle;
        }
        debugPrint('🏷️ Browser title updated: ${html.document.title}');
      } catch (e) {
        debugPrint('❌ Error updating browser title: $e');
      }
    }
  }
  
  /// Reset the browser tab title to default
  static void resetTitle() {
    if (kIsWeb) {
      try {
        html.document.title = _baseTitle;
        debugPrint('🏷️ Browser title reset to: $_baseTitle');
      } catch (e) {
        debugPrint('❌ Error resetting browser title: $e');
      }
    }
  }
}
