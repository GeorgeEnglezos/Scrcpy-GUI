/// Reusable panel wrapper with consistent styling and header.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/scrcpy_command.dart';
import '../services/command_notifier.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme_colors.dart';
import 'app_snackbar.dart';

class SurroundingPanel extends StatefulWidget {
  final IconData icon;
  final String title;
  final Widget child;

  /// The current command with this panel's options reset. Turns on the clear
  /// button (with Undo).
  final ScrcpyCommand? clearedCommand;

  /// Async callback for the "save as default" button. Should return true if
  /// persistence succeeded, false otherwise.
  final Future<bool> Function()? onSaveDefaultPressed;
  final EdgeInsets? contentPadding;
  final String panelType;
  final String? panelId;
  final bool lockedExpanded;

  const SurroundingPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.clearedCommand,
    this.onSaveDefaultPressed,
    this.contentPadding,
    this.panelType = 'Default',
    this.panelId,
    this.lockedExpanded = false,
  });

  @override
  State<SurroundingPanel> createState() => _SurroundingPanelState();
}

/// Per-panel color for the border, header and icon, so panels on Home are
/// told apart at a glance. Panels not listed use the preset's primary.
const Map<String, Color> _panelColors = {
  'Recording': AppColors.recordingPrimary,
  'Virtual Display': AppColors.virtualDisplayPrimary,
  'General': AppColors.generalPrimary,
  'Audio': AppColors.audioPrimary,
  'Package Selector': AppColors.packagePrimary,
  'Display/Window': AppColors.displayWindowPrimary,
  'Network/Connection': AppColors.networkConnectionPrimary,
};

/// Number of options [cleared] resets, counted as top-level fields that differ.
int changedOptionCount(ScrcpyCommand current, ScrcpyCommand cleared) {
  final a = current.toJson();
  final b = cleared.toJson();
  return a.keys.where((k) => a[k] != b[k]).length;
}

class _SurroundingPanelState extends State<SurroundingPanel> {
  bool isExpanded = true;

  bool get _isLockedExpanded {
    if (widget.lockedExpanded) return true;
    final id = widget.panelId;
    if (id == null) return false;
    for (final panel
        in SettingsService.currentSettings?.panelOrder ?? const []) {
      if (panel.id == id) return panel.lockedExpanded;
    }
    return false;
  }

  void _clear(CommandNotifier notifier, int count) {
    final before = notifier.current;
    final cleared = widget.clearedCommand!;
    notifier.update(cleared);
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Cleared $count option${count == 1 ? '' : 's'} in ${widget.title}',
        ),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          // Only while nothing else changed, so edits made since survive.
          onPressed: () {
            if (identical(notifier.current, cleared)) notifier.update(before);
          },
        ),
      ),
    );
  }

  Future<void> _saveDefault() async {
    final ok = await widget.onSaveDefaultPressed!();
    if (!mounted) return;
    showAppSnackBar(
      context,
      ok ? 'Saved as default' : 'Failed to save default',
      type: ok ? AppSnackBarType.neutral : AppSnackBarType.error,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _panelColors[widget.panelType] ?? context.appPrimary;
    final border = accent.withValues(alpha: 0.3);
    final cleared = widget.clearedCommand;
    final notifier = cleared == null ? null : context.watch<CommandNotifier>();
    final count = notifier == null
        ? 0
        : changedOptionCount(notifier.current, cleared!);
    final radius = BorderRadius.circular(12);
    final topRadius = const BorderRadius.vertical(top: Radius.circular(12));

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _isLockedExpanded
                ? null
                : () => setState(() => isExpanded = !isExpanded),
            borderRadius: isExpanded ? topRadius : radius,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: isExpanded ? topRadius : radius,
                border: isExpanded
                    ? Border(bottom: BorderSide(color: border))
                    : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(widget.icon, color: accent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: context.appTextPrimary,
                      ),
                    ),
                  ),
                  if (widget.onSaveDefaultPressed != null)
                    IconButton(
                      onPressed: _saveDefault,
                      icon: Icon(Icons.save_outlined, color: accent, size: 20),
                      tooltip: 'Save the whole command as your default',
                    ),
                  if (notifier != null)
                    IconButton(
                      onPressed: count == 0
                          ? null
                          : () => _clear(notifier, count),
                      icon: Icon(Icons.cleaning_services, size: 20),
                      color: accent,
                      tooltip: count == 0
                          ? 'Nothing to clear in ${widget.title}'
                          : 'Clear the $count option${count == 1 ? '' : 's'} in ${widget.title}',
                    ),
                  if (!_isLockedExpanded)
                    Icon(
                      isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: accent,
                    ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: ConstrainedBox(
              constraints: isExpanded
                  ? const BoxConstraints()
                  : const BoxConstraints(maxHeight: 0),
              child: ClipRect(
                child: Padding(
                  padding:
                      widget.contentPadding ??
                      const EdgeInsets.only(left: 24, right: 24, bottom: 24),
                  child: widget.child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
