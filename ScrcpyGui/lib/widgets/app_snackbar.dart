import 'package:flutter/material.dart';
import '../models/color_preset.dart';

/// Unified feedback colors for the app's snackbars.
enum AppSnackBarType {
  /// Green: an action completed.
  success,

  /// Red: an action failed.
  error,

  /// Blue-grey: progress/status notice.
  info,

  /// Orange: completed with caveats, or user attention needed.
  warning,

  /// Theme default background: low-key confirmations (e.g. "Copied").
  neutral,
}

Color? _colorFor(AppSnackBarType type) => switch (type) {
      AppSnackBarType.success => Colors.green.shade700,
      AppSnackBarType.error => Colors.red.shade700,
      AppSnackBarType.info => Colors.blueGrey,
      AppSnackBarType.warning => Colors.orange,
      AppSnackBarType.neutral => null,
    };

/// Shows a snackbar with the app's standard color per [type].
///
/// [clearFirst] removes any currently visible snackbars first (used when a
/// progress notice is superseded by the result message). [actionLabel] with
/// [onAction] adds a button such as Undo; the snackbar still times out.
void showAppSnackBar(
  BuildContext context,
  String message, {
  AppSnackBarType type = AppSnackBarType.info,
  Duration duration = const Duration(seconds: 4),
  bool clearFirst = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.of(context);
  if (clearFirst) messenger.clearSnackBars();
  final background = _colorFor(type);
  final foreground = background == null ? null : onColor(background);
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, style: TextStyle(color: foreground)),
      backgroundColor: background,
      duration: duration,
      // A SnackBar with an action stays until dismissed unless told otherwise.
      persist: false,
      action: actionLabel == null || onAction == null
          ? null
          : SnackBarAction(
              label: actionLabel,
              textColor: foreground,
              onPressed: onAction,
            ),
    ),
  );
}
