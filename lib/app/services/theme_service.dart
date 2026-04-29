import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../constant.dart';
import '../../services/api_client.dart';

class ThemeService {
  static final ThemeService _instance = ThemeService._internal();
  final ApiClient _apiClient = ApiClient();

  factory ThemeService() => _instance;

  ThemeService._internal();

  /// Update the primary color scheme on the server
  /// GET/POST: utility_api/update_theme?format=json
  /// Payload: {"theme": "colorName"}
  Future<Map<String, dynamic>> updateTheme(String themeName) async {
    try {
      debugPrint("========== UPDATE THEME API CALL ==========");
      final url = '${baseUrlWeb}utility_api/update_theme?format=json';
      debugPrint("🎯 Endpoint: $url");
      
      final payload = {"theme": themeName.toLowerCase()};
      debugPrint("📦 Payload: $payload");

      return await _apiClient.handleResponse(() => _apiClient.dio.post(
            url,
            data: payload,
            options: Options(
              contentType: Headers.jsonContentType,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          ));
    } catch (e) {
      debugPrint("❌ Error updating theme: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Save font and theme type settings on the server
  /// GET/POST: utility_api/save_theme_settings?format=json
  /// Payload: {"theme_settings": {"theme_type": "", "font_name": "fontName"}}
  Future<Map<String, dynamic>> saveThemeSettings({
    String themeType = "",
    required String fontName,
  }) async {
    try {
      debugPrint("========== SAVE THEME SETTINGS API CALL ==========");
      final url = '${baseUrlWeb}utility_api/save_theme_settings?format=json';
      debugPrint("🎯 Endpoint: $url");

      final payload = {
        "theme_settings": {
          "theme_type": themeType,
          "font_name": fontName.toLowerCase(),
        }
      };
      debugPrint("📦 Payload: $payload");

      return await _apiClient.handleResponse(() => _apiClient.dio.post(
            url,
            data: payload,
            options: Options(
              contentType: Headers.jsonContentType,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          ));
    } catch (e) {
      debugPrint("❌ Error saving theme settings: $e");
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}
