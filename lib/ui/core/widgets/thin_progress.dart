import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// A 3 dp progress line. [value] is clamped to 0..1. Animation is skipped
/// when the system asks to reduce motion.
class ThinProgress extends StatelessWidget {
  const ThinProgress({required this.value, this.semanticLabel, super.key});

  final double value;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final clamped = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()} percent',
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 3,
            child: ColoredBox(
              color: c.line,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: clamped),
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: v,
                  child: ColoredBox(color: c.accent),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
