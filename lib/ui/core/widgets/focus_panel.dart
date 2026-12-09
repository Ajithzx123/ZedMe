import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// The one highlighted panel on a screen, e.g. the current schedule block.
class FocusPanel extends StatelessWidget {
  const FocusPanel({
    required this.label,
    required this.title,
    this.subtitle,
    super.key,
  });

  final String label;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$label. $title${subtitle == null ? '' : '. $subtitle'}',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: c.accentSoft,
          borderRadius: BorderRadius.circular(Corner.card),
          border: Border.all(color: c.accentLine, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.bodySmall?.copyWith(color: c.accent)),
            const SizedBox(height: 2),
            Text(title, style: text.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
