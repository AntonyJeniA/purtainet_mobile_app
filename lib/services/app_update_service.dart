import 'dart:io';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:flutter/foundation.dart';

class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();

  factory AppUpdateService() {
    return _instance;
  }

  AppUpdateService._internal();

  /// Checks for update availability and prompts the user if one is available.
  /// This should be called early in the app lifecycle (e.g., main.dart or dashboard).
  Future<void> checkForUpdate(BuildContext context) async {
    // In-App Update is only available on Android
    if (kIsWeb || !Platform.isAndroid) {
      return;
    }

    try {
      final AppUpdateInfo updateInfo = await InAppUpdate.checkForUpdate();

      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        if (updateInfo.immediateUpdateAllowed) {
          // Perform immediate update (forceful, full screen)
          // Recommended for critical updates
          await InAppUpdate.performImmediateUpdate();
        } else if (updateInfo.flexibleUpdateAllowed) {
          // Perform flexible update (download in background)
          // Recommended for regular updates
          await InAppUpdate.startFlexibleUpdate();
          await InAppUpdate.completeFlexibleUpdate();
        }
      }
    } catch (e) {
      debugPrint('AppUpdateService: Error checking for updates: $e');
      // Note: This often fails in debug mode or if the app is not installed via Play Store.
      // It is normal behavior during development.
    }
  }
}
