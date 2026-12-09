import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// Tabular figures keep columns of numbers (scores, P&L, money) aligned.
const _tabular = [FontFeature.tabularFigures()];

TextTheme _textTheme(AscendColors c) {
  TextStyle s(double size, FontWeight w, Color color, {double? height}) =>
      TextStyle(
        fontSize: size,
        fontWeight: w,
        color: color,
        height: height,
        fontFeatures: _tabular,
      );

  return TextTheme(
    displayLarge: s(56, FontWeight.w500, c.textPrimary, height: 1),
    headlineMedium: s(32, FontWeight.w500, c.textPrimary, height: 1.15),
    titleLarge: s(24, FontWeight.w500, c.textPrimary, height: 1.2),
    titleMedium: s(20, FontWeight.w500, c.textPrimary, height: 1.25),
    bodyLarge: s(16, FontWeight.w400, c.textPrimary, height: 1.4),
    bodyMedium: s(14, FontWeight.w400, c.textPrimary, height: 1.4),
    bodySmall: s(12, FontWeight.w400, c.textSecondary, height: 1.4),
    labelLarge: s(14, FontWeight.w500, c.textPrimary),
    labelMedium: s(12, FontWeight.w500, c.textSecondary),
  );
}

ThemeData _build(AscendColors c, Brightness brightness) {
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.accent,
    onSecondary: c.onAccent,
    error: c.danger,
    onError: c.onAccent,
    surface: c.background,
    onSurface: c.textPrimary,
    surfaceContainer: c.surface,
    outline: c.line,
    outlineVariant: c.line,
  );
  final text = _textTheme(c);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    textTheme: text,
    dividerTheme: DividerThemeData(color: c.line, thickness: 0.5, space: 0.5),
    splashFactory: InkRipple.splashFactory,
    extensions: [c],
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.background,
      indicatorColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          color: states.contains(WidgetState.selected)
              ? c.accent
              : c.textSecondary,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected)
              ? c.accent
              : c.textSecondary,
        ),
      ),
    ),
  );
}

ThemeData buildDarkTheme() => _build(AscendColors.dark, Brightness.dark);
ThemeData buildLightTheme() => _build(AscendColors.light, Brightness.light);
