// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import '../core/theme/_app_colors.dart';
import '../services/theme_service.dart';

class AppThemeProvider extends ChangeNotifier {
  final ThemeService _themeService = ThemeService();

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  // Default to Maroon as per user request (#800000) instead of kPrimary600 (Purple)
  Color _primaryColor = const Color(0xFF800000); 
  Color get primaryColor => _primaryColor;

  String _fontFamily = 'Inter';
  String get fontFamily => _fontFamily;

  bool get isDarkTheme => _themeMode == ThemeMode.dark;

  /// Fetch theme settings from server - usually called after login
  Future<void> syncWithServer() async {
    try {
      // Logic to fetch current theme from server profile
      // Note: We rely on the server being the source of truth
      debugPrint('🔄 AppThemeProvider: Syncing with server...');
      
      // If the app has a specific "get_theme" API, it would be called here.
      // For now, we ensure the UI is ready to receive updates.
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error syncing theme with server: $e');
    }
  }

  void toggleTheme(bool value) {
    _themeMode = value ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setPrimaryColor(Color color, {String? themeName}) async {
    _primaryColor = color;
    notifyListeners();
    
    if (themeName != null) {
      // Sync change to server immediately
      await _themeService.updateTheme(themeName);
    }
  }

  Future<void> setFontFamily(String family) async {
    _fontFamily = family;
    notifyListeners();
    
    // Sync change to server immediately
    // As per user request: {"theme_settings":{"theme_type":"","font_name":"times"}}
    await _themeService.saveThemeSettings(fontName: family);
  }

  /// Map color names from the server to their actual Color values
  static const Map<String, Color> _colorMap = {
    'maroon': Color(0xFF800000),
    'teal': Color(0xFF008080),
    'green': Color(0xFF004D1A),
    'violet': Color(0xFF5D0E7F),
    'black': Color(0xFF000000),
    'brown': Color(0xFF42210B),
    'dark yellow': Color(0xFF544804),
    'orange': Color(0xFF803E00),
    'red': Color(0xFFB71C1C),
    'blue': Color(0xFF23303B),
    'dodgerblue': Color(0xFF1E90FF),
    'slateblue': Color(0xFF6A5ACD),
  };

  /// Normalized Font Map (Server lowercase -> App Display Name)
  static const Map<String, String> _fontMap = {
    'arial': 'Arial',
    'times new roman': 'Times New Roman',
    'helvetica': 'Helvetica',
    'times': 'Times',
    'courier new': 'Courier New',
    'verdana': 'Verdana',
    'courier': 'Courier',
    'arial narrow': 'Arial Narrow',
    'candara': 'Candara',
    'geneva': 'Geneva',
    'calibri': 'Calibri',
    'cambria': 'Cambria',
    'optima': 'Optima',
  };

  /// Helper to map color and font names from server to the theme
  void updateFromServer({String? colorName, String? fontName}) {
    bool changed = false;
    
    if (colorName != null && colorName.isNotEmpty) {
      final color = _colorMap[colorName.toLowerCase().replaceAll(' ', '')]; // Handle "DodgerBlue" vs "dodgerblue"
      if (color != null && color != _primaryColor) {
        _primaryColor = color;
        changed = true;
      } else if (color == null) {
        // Try exact match in case the map keys change
        final fallbackColor = _colorMap[colorName.toLowerCase()];
        if (fallbackColor != null && fallbackColor != _primaryColor) {
          _primaryColor = fallbackColor;
          changed = true;
        }
      }
    }
    
    if (fontName != null && fontName.isNotEmpty) {
      final lowerFont = fontName.toLowerCase();
      String cleanFont = lowerFont == 'default' ? 'Inter' : fontName;
      
      // Try to find the correct display name from our map
      if (_fontMap.containsKey(lowerFont)) {
        cleanFont = _fontMap[lowerFont]!;
      }

      if (cleanFont != _fontFamily) {
        _fontFamily = cleanFont;
        changed = true;
      }
    }

    if (changed) {
      debugPrint('🎨 ThemeProvider: Updated from server ($colorName, $fontName)');
      notifyListeners();
    }
  }
}
