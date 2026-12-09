import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// A large number with a small unit and caption: the score on Today, the day
/// count on Progress. One per screen, so it reads as the focus.
class BigNumber extends StatelessWidget {
  const BigNumber({
    required this.value,
    this.unit,
    this.caption,
    super.key,
  });

  final String value;
  final String? unit;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    return Semantics(
      label:
          '$value${unit == null ? '' : ' $unit'}'
          '${caption == null ? '' : ', $caption'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: text.displayLarge),
              if (unit != null) ...[
                const SizedBox(width: Space.sm),
                Text(
                  unit!,
                  style: text.titleMedium?.copyWith(color: c.textSecondary),
                ),
              ],
            ],
          ),
          if (caption != null) ...[
            const SizedBox(height: Space.xs),
            Text(caption!, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}
