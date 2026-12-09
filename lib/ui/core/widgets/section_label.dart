import 'package:flutter/material.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// Small muted heading above a group of rows.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.xs),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}
