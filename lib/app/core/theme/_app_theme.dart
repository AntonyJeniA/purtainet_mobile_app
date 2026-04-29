// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import '_app_colors.dart';

abstract class AcnooAppTheme {
  static ThemeData kLightTheme({
    Color primaryColor = AcnooAppColors.kPrimary600,
    String fontFamily = 'Inter',
  }) {
    final _baseTheme = ThemeData.light();
    final _textTheme = _getTextTheme(_baseTheme.textTheme, fontFamily);
    return _baseTheme.copyWith(
      textTheme: _textTheme,
      elevatedButtonTheme: _getElevatedButtonTheme(_textTheme, primaryColor),
      textButtonTheme: _getTextButtonTheme,
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all<bool?>(true),
        trackVisibility: WidgetStateProperty.all<bool?>(true),
        trackColor: WidgetStateProperty.all<Color?>(
          AcnooAppColors.kNeutral200,
        ),
        thumbColor: WidgetStateProperty.all<Color?>(AcnooAppColors.kWhiteColor),
        thickness: WidgetStateProperty.all<double?>(6),
        trackBorderColor: WidgetStateProperty.all<Color?>(Colors.transparent),
        crossAxisMargin: 2,
        mainAxisMargin: 2,
        radius: const Radius.circular(24),
        interactive: true,
      ),
      outlinedButtonTheme: _getOutlineButtonTheme(primaryColor),
      scaffoldBackgroundColor: Colors.transparent,
      primaryColor: primaryColor,
      colorScheme: ColorScheme.light(
        surface: AcnooAppColors.kPrimary50,
        primary: primaryColor,
        onPrimary: AcnooAppColors.kWhiteColor,
        secondary: AcnooAppColors.kNeutral200,
        error: AcnooAppColors.kError,
        primaryContainer: AcnooAppColors.kWhiteColor,
        onPrimaryContainer: AcnooAppColors.kNeutral900,
        tertiaryContainer: AcnooAppColors.kNeutral50,
        onTertiaryContainer: AcnooAppColors.kNeutral700,
        onTertiary: AcnooAppColors.kNeutral700,
        outline: AcnooAppColors.kNeutral300,
      ),
      drawerTheme: _baseTheme.drawerTheme.copyWith(
        backgroundColor: AcnooAppColors.kWhiteColor,
      ),
      appBarTheme: _baseTheme.appBarTheme.copyWith(
        backgroundColor: AcnooAppColors.kWhiteColor,
      ),
      inputDecorationTheme: _inputDecorationTheme(
        theme: _baseTheme,
        primaryColor: primaryColor,
      ),
      dialogTheme: _dialogTheme,
      checkboxTheme: const CheckboxThemeData(
        side: BorderSide(
          width: 1,
          color: AcnooAppColors.kNeutral500,
        ),
      ),
    );
  }

  static ThemeData kDarkTheme({
    Color primaryColor = AcnooAppColors.kPrimary600,
    String fontFamily = 'Inter',
  }) {
    final _baseTheme = ThemeData.dark();
    final _textTheme = _getTextTheme(_baseTheme.textTheme, fontFamily);

    return _baseTheme.copyWith(
      textTheme: _textTheme,
      elevatedButtonTheme: _getElevatedButtonTheme(_textTheme, primaryColor),
      textButtonTheme: _getTextButtonTheme,
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: WidgetStateProperty.all<bool?>(true),
        trackVisibility: WidgetStateProperty.all<bool?>(true),
        trackColor: WidgetStateProperty.all<Color?>(
          AcnooAppColors.kDark3,
        ),
        thumbColor: WidgetStateProperty.all<Color?>(AcnooAppColors.kDark2),
        thickness: WidgetStateProperty.all<double?>(6),
        trackBorderColor: WidgetStateProperty.all<Color?>(Colors.transparent),
        crossAxisMargin: 2,
        mainAxisMargin: 2,
        radius: const Radius.circular(24),
        interactive: true,
      ),
      outlinedButtonTheme: _getOutlineButtonTheme(primaryColor),
      scaffoldBackgroundColor: Colors.transparent,
      primaryColor: primaryColor,
      colorScheme: ColorScheme.dark(
        surface: AcnooAppColors.kDark1,
        primary: primaryColor,
        error: AcnooAppColors.kError,
        onPrimary: AcnooAppColors.kWhiteColor,
        primaryContainer: AcnooAppColors.kDark2,
        onPrimaryContainer: AcnooAppColors.kWhiteColor,
        secondary: AcnooAppColors.kNeutral200,
        outline: AcnooAppColors.kNeutral600,
        onTertiary: AcnooAppColors.kNeutral200,
        tertiaryContainer: AcnooAppColors.kDark3,
        onTertiaryContainer: AcnooAppColors.kNeutral200,
      ),
      drawerTheme: _baseTheme.drawerTheme.copyWith(
        backgroundColor: AcnooAppColors.kDark2,
      ),
      appBarTheme: _baseTheme.appBarTheme.copyWith(
        backgroundColor: AcnooAppColors.kDark2,
      ),
      inputDecorationTheme: _inputDecorationTheme(
        theme: _baseTheme,
        primaryColor: primaryColor,
      ),
      dialogTheme: _dialogTheme.copyWith(
        backgroundColor: AcnooAppColors.kDark2,
      ),
      checkboxTheme: const CheckboxThemeData(
        side: BorderSide(
          width: 1,
          color: AcnooAppColors.kNeutral400,
        ),
      ),
    );
  }

  //------------------Button Theme------------------//
  static const _buttonPadding = EdgeInsets.symmetric(
    horizontal: 24,
    vertical: 12,
  );
  static const _buttonDensity = VisualDensity.standard;
  static _getElevatedButtonTheme(TextTheme baseTextTheme, Color primaryColor) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: _buttonPadding,
        visualDensity: _buttonDensity,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: primaryColor,
        foregroundColor: AcnooAppColors.kWhiteColor,
        textStyle: baseTextTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static final _getTextButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      padding: _buttonPadding,
      visualDensity: _buttonDensity,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );

  static _getOutlineButtonTheme(Color primaryColor) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        visualDensity: _buttonDensity,
        padding: _buttonPadding,
        side: BorderSide(color: primaryColor),
        foregroundColor: primaryColor,
      ),
    );
  }

  static InputDecorationTheme _inputDecorationTheme({
    ThemeData? theme,
    Color? primaryColor,
  }) {
    final _isDark = theme?.brightness == Brightness.dark;

    final baseTextTheme = theme?.textTheme;
    OutlineInputBorder _border({Color? color}) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(5.0)),
        borderSide: BorderSide(
          width: 1,
          color: color ?? AcnooAppColors.kNeutral300,
        ),
      );
    }

    return InputDecorationTheme(
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      isDense: true,
      isCollapsed: true,
      //Enabled Border
      enabledBorder:
          _border(color: _isDark ? AcnooAppColors.kNeutral600 : null),

      //Focus Border
      focusedBorder: _border(color: primaryColor ?? AcnooAppColors.kPrimary600),

      //Error Border
      errorBorder: _border(color: AcnooAppColors.kError),

      //Error Focus Border
      focusedErrorBorder: _border(color: AcnooAppColors.kError),

      // Disabled Border
      disabledBorder: _border(),
      floatingLabelStyle: baseTextTheme?.bodySmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      hintStyle: baseTextTheme?.bodySmall?.copyWith(
        fontWeight: FontWeight.normal,
        color:
            _isDark ? AcnooAppColors.kNeutral200 : AcnooAppColors.kNeutral700,
      ),
    );
  }

  static const _dialogTheme = DialogThemeData(
    backgroundColor: AcnooAppColors.kWhiteColor,
  );

  static TextTheme _getTextTheme(TextTheme baseTextTheme, String fontFamily) {
    return baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontFamily: fontFamily,
      ),
      displayMedium: baseTextTheme.displayMedium?.copyWith(
        fontFamily: fontFamily,
      ),
      displaySmall: baseTextTheme.displaySmall?.copyWith(
        fontFamily: fontFamily,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontFamily: fontFamily,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontFamily: fontFamily,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontFamily: fontFamily,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontFamily: fontFamily,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontFamily: fontFamily,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontFamily: fontFamily,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontFamily: fontFamily,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontFamily: fontFamily,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontFamily: fontFamily,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontFamily: fontFamily,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontFamily: fontFamily,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontFamily: fontFamily,
      ),
    );
  }
}
