/// Shared disabled look and tooltip for the custom inputs.
library;

import 'package:flutter/material.dart';

/// Wrap inside any [Tooltip] so hovering a disabled input still explains it.
class DisabledFade extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const DisabledFade({super.key, required this.enabled, required this.child});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !enabled,
    child: Opacity(opacity: enabled ? 1.0 : 0.5, child: child),
  );
}

/// Hover text for a custom input. A disabled input leads with why it is
/// disabled (bold, first line), followed by its normal [message].
class OptionTooltip extends StatefulWidget {
  final String? message;
  final String? disabledReason;
  final Widget child;

  const OptionTooltip({
    super.key,
    required this.message,
    required this.disabledReason,
    required this.child,
  });

  @override
  State<OptionTooltip> createState() => _OptionTooltipState();
}

class _OptionTooltipState extends State<OptionTooltip> {
  // Adding or dropping the Tooltip moves the child; the key keeps its state
  // (a search bar's OverlayPortal breaks if it is rebuilt from scratch).
  final _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final reason = widget.disabledReason;
    final text = widget.message;
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    if (reason == null && text == null) return child;
    return Tooltip(
      richMessage: TextSpan(
        children: [
          if (reason != null)
            TextSpan(
              text: reason,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          if (reason != null && text != null) const TextSpan(text: '\n'),
          if (text != null) TextSpan(text: text),
        ],
      ),
      child: child,
    );
  }
}
