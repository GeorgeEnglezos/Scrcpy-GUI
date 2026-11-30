import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_theme_colors.dart';

/// Asks before a destructive step: Cancel, or [action] in the destructive
/// style. True only when [action] was pressed.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.appSurface,
      title: Text(title, style: TextStyle(color: ctx.appTextPrimary)),
      content: Text(message, style: TextStyle(color: ctx.appTextSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: AppTheme.destructiveFilled,
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
