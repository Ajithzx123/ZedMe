import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/ui/core/theme/ascend_theme.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// WCAG 2.1 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const aa = 4.5;

  for (final entry in {
    'dark': AscendColors.dark,
    'light': AscendColors.light,
  }.entries) {
    final c = entry.value;
    group('${entry.key} palette meets WCAG AA', () {
      final pairs = <String, (Color, Color)>{
        'primary text on background': (c.textPrimary, c.background),
        'primary text on surface': (c.textPrimary, c.surface),
        'secondary text on background': (c.textSecondary, c.background),
        'secondary text on surface': (c.textSecondary, c.surface),
        'accent text on background': (c.accent, c.background),
        'accent text on surface': (c.accent, c.surface),
        'accent text on soft panel': (c.accent, c.accentSoft),
        'primary text on soft panel': (c.textPrimary, c.accentSoft),
        'text on accent fill': (c.onAccent, c.accent),
        'danger text on background': (c.danger, c.background),
      };
      for (final MapEntry(key: name, value: pair) in pairs.entries) {
        test(name, () {
          final ratio = contrast(pair.$1, pair.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(aa),
            reason: '$name is ${ratio.toStringAsFixed(2)}:1',
          );
        });
      }
    });
  }

  test('contrast helper is correct for black on white', () {
    expect(contrast(Colors.black, Colors.white), closeTo(21, 0.01));
    expect(contrast(Colors.white, Colors.white), closeTo(1, 0.01));
  });

  test('themes carry the colour extension and matching brightness', () {
    final dark = buildDarkTheme();
    final light = buildLightTheme();
    expect(dark.brightness, Brightness.dark);
    expect(light.brightness, Brightness.light);
    expect(dark.extension<AscendColors>(), AscendColors.dark);
    expect(light.extension<AscendColors>(), AscendColors.light);
    expect(dark.scaffoldBackgroundColor, AscendColors.dark.background);
  });

  test('numbers use tabular figures so columns align', () {
    final style = buildDarkTheme().textTheme.displayLarge!;
    expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
  });

  test('colour extension lerps and copies', () {
    final mid = AscendColors.dark.lerp(AscendColors.light, 0.5);
    expect(mid.background, isNot(AscendColors.dark.background));
    expect(AscendColors.dark.lerp(null, 0.5), AscendColors.dark);
    final copy = AscendColors.dark.copyWith(accent: Colors.red);
    expect(copy.accent, Colors.red);
    expect(copy.background, AscendColors.dark.background);
  });
}
