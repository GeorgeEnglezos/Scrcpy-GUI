/// Displays a scrcpy command with syntax highlighting and copy/delete/download
/// actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_snackbar.dart';
import '../theme/app_theme_colors.dart';
import '../utils/command_syntax_highlighter.dart';

/// A display panel for scrcpy commands with syntax highlighting and actions.
///
/// The [CommandPanel] renders command strings with syntax highlighting
/// using [CommandSyntaxHighlighter] and provides interactive buttons for
/// common operations like copying to clipboard, deleting, and downloading.
///
/// Features:
/// - Syntax-highlighted command display
/// - Copy to clipboard functionality
/// - Optional delete action
/// - Optional download action
/// - Tap interaction support
///
/// Example:
/// ```dart
/// CommandPanel(
///   command: 'scrcpy --record output.mp4 --audio-codec opus',
///   onTap: () => executeCommand(),
///   onDelete: () => deleteCommand(),
///   showDelete: true,
/// )
/// ```
class CommandPanel extends StatelessWidget {
  /// The scrcpy command string used for actions (run, download, delete)
  final String command;

  /// Optional display-only version of the command shown in the UI and copied to
  /// clipboard. When omitted, [command] is used for both display and actions.
  final String? displayCommand;

  /// Builds the text Copy puts on the clipboard at the moment it is pressed;
  /// [command] when omitted.
  final String Function()? copyText;

  /// Callback when the panel is tapped
  final VoidCallback? onTap;

  /// Optional leading content shown before the command text.
  final Widget? leading;

  /// Shows a Run button when set.
  final VoidCallback? onRun;

  /// False runs only from the Run button, not from a click on the row.
  final bool runOnRowTap;

  /// Callback for the delete button
  final VoidCallback? onDelete;

  /// Callback for the download button
  final VoidCallback? onDownload;

  /// Whether to show the delete button
  final bool showDelete;

  /// Tooltip of the delete button.
  final String deleteTooltip;

  /// Short text shown before the buttons, such as a run count.
  final String? note;

  /// False keeps the download button visible but disabled.
  final bool downloadEnabled;

  /// Creates a command display panel.
  const CommandPanel({
    super.key,
    required this.command,
    this.displayCommand,
    this.copyText,
    this.leading,
    this.onTap,
    this.onRun,
    this.runOnRowTap = true,
    this.onDelete,
    this.onDownload,
    this.showDelete = true,
    this.deleteTooltip = 'Delete',
    this.note,
    this.downloadEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final panelColor = context.appCommandSurface;
    final primaryTextColor = context.appTextPrimary;
    final secondaryTextColor = context.appTextSecondary;
    final note = this.note;
    return InkWell(
      // A row with a Run button also runs when the row itself is clicked.
      onTap: onTap ?? (runOnRowTap ? onRun : null),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: panelColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.appDivider),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: panelColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: RichText(
                  text: TextSpan(
                    children: CommandSyntaxHighlighter.getColorizedSpans(
                      displayCommand ?? command,
                      commandColor: primaryTextColor,
                      valueColor: secondaryTextColor,
                      unknownFlagColor: primaryTextColor,
                      primaryColor: context.appPrimary,
                      surfaceColor: panelColor,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                if (note != null) ...[
                  Text(
                    note,
                    style: TextStyle(color: secondaryTextColor, fontSize: 12),
                  ),
                  const SizedBox(width: 12),
                ],
                if (onRun != null) ...[
                  OutlinedButton.icon(
                    onPressed: onRun,
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Run'),
                  ),
                  const SizedBox(width: 8),
                ],
                IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: "Copy to clipboard",
                  iconSize: 20,
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(text: copyText?.call() ?? command),
                    );
                    showAppSnackBar(
                      context,
                      'Command copied to clipboard',
                      type: AppSnackBarType.neutral,
                      duration: const Duration(seconds: 1),
                    );
                  },
                ),
                if (onDownload != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.download),
                    tooltip: downloadEnabled
                        ? "Download BAT"
                        : "Fix the listed issues first",
                    iconSize: 20,
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: downloadEnabled ? onDownload : null,
                  ),
                ],
                if (showDelete && onDelete != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: deleteTooltip,
                    iconSize: 20,
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: onDelete,
                  ),
                ] else if (onRun != null)
                  // Keeps Run in the same column as rows that can be deleted.
                  const SizedBox(width: 36),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
