import 'package:flutter/material.dart';

/// Design tokens: the single source of every colour, spacing and radius.
/// Widgets read these through [AscendColors] (a theme extension) so light and
/// dark stay consistent. Direction: minimal, near-black, one emerald accent.
@immutable
class AscendColors extends ThemeExtension<AscendColors> {
  const AscendColors({
    required this.background,
    required this.surface,
    required this.line,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentLine,
    required this.danger,
  });

  final Color background;
  final Color surface;

  /// Hairline dividers.
  final Color line;
  final Color textPrimary;

  /// Supporting text. Meets WCAG AA (4.5:1) on [background] and [surface].
  final Color textSecondary;

  /// Completed or inactive items. Decorative; not for essential information.
  final Color textDisabled;
  final Color accent;
  final Color onAccent;

  /// Tint behind the "now" panel and selected states.
  final Color accentSoft;
  final Color accentLine;
  final Color danger;

  static const dark = AscendColors(
    background: Color(0xFF0A0A0A),
    surface: Color(0xFF131316),
    line: Color(0xFF1E1E22),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFF8A8A90),
    textDisabled: Color(0xFF6D6D73),
    accent: Color(0xFF34D399),
    onAccent: Color(0xFF04261A),
    accentSoft: Color(0xFF0F1F18),
    accentLine: Color(0xFF1B4D3A),
    danger: Color(0xFFF87171),
  );

  static const light = AscendColors(
    background: Color(0xFFFAFAFA),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFE6E6EA),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF5C5C66),
    textDisabled: Color(0xFF8A8A92),
    accent: Color(0xFF047857),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFECFDF5),
    accentLine: Color(0xFFA7F3D0),
    danger: Color(0xFFB91C1C),
  );

  @override
  AscendColors copyWith({
    Color? background,
    Color? surface,
    Color? line,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? accentLine,
    Color? danger,
  }) => AscendColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    line: line ?? this.line,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textDisabled: textDisabled ?? this.textDisabled,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentSoft: accentSoft ?? this.accentSoft,
    accentLine: accentLine ?? this.accentLine,
    danger: danger ?? this.danger,
  );

  @override
  AscendColors lerp(ThemeExtension<AscendColors>? other, double t) {
    if (other is! AscendColors) return this;
    return AscendColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      line: Color.lerp(line, other.line, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentLine: Color.lerp(accentLine, other.accentLine, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

/// 4-point spacing scale.
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;
}

abstract final class Corner {
  static const double control = 12;
  static const double card = 20;
  static const double sheet = 28;
}

/// Minimum tappable size (Material and WCAG guidance).
const double minTapTarget = 48;

extension AscendTheme on BuildContext {
  AscendColors get colors => Theme.of(this).extension<AscendColors>()!;
}
