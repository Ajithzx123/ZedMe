import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:project2027/ui/core/theme/tokens.dart';

/// Round tick used for habits and priorities. The visible circle is 20 dp but
/// the tappable area is 48 dp. Gives light haptic feedback on change.
class CheckCircle extends StatelessWidget {
  const CheckCircle({
    required this.checked,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  final bool checked;

  /// Null makes the circle read-only.
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  static const double _size = 20;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: semanticLabel,
      checked: checked,
      enabled: onChanged != null,
      child: InkResponse(
        onTap: onChanged == null
            ? null
            : () {
                unawaited(HapticFeedback.lightImpact());
                onChanged!(!checked);
              },
        radius: minTapTarget / 2,
        child: SizedBox(
          width: minTapTarget,
          height: minTapTarget,
          child: Center(
            child: AnimatedContainer(
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
              width: _size,
              height: _size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? c.accent : Colors.transparent,
                border: Border.all(
                  color: checked ? c.accent : c.textDisabled,
                  width: 1.5,
                ),
              ),
              child: checked
                  ? Icon(Icons.check, size: 14, color: c.onAccent)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
