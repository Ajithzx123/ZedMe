import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// A plain row with a hairline divider above it (except the first row).
/// The building block for priorities, habits, schedule and scorecards.
class ListRow extends StatelessWidget {
  const ListRow({
    required this.title,
    this.leading,
    this.trailing,
    this.onTap,
    this.dimmed = false,
    this.strikeThrough = false,
    this.showDivider = true,
    super.key,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Completed or inactive: muted colour.
  final bool dimmed;
  final bool strikeThrough;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: dimmed ? c.textDisabled : c.textPrimary,
      decoration: strikeThrough ? TextDecoration.lineThrough : null,
      decorationColor: c.textDisabled,
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: minTapTarget),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Space.xs)],
          Expanded(child: Text(title, style: style)),
          if (trailing != null) ...[
            const SizedBox(width: Space.md),
            trailing!,
          ],
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(top: BorderSide(color: c.line, width: 0.5))
            : null,
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
