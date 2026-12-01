/// Buttons that trigger scrcpy shortcuts on a Running Instances card.
library;

import 'package:flutter/material.dart';

import '../models/scrcpy_instance_model.dart';
import '../models/scrcpy_shortcut.dart';
import '../services/scrcpy_shortcut_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'app_snackbar.dart';

Future<void> _send(
  BuildContext context,
  ScrcpyInstance instance,
  ScrcpyShortcut shortcut,
) async {
  final sent = await ScrcpyShortcutService.trigger(
    instance.pid,
    instance.fullCommand,
    shortcut,
  );
  if (!sent && context.mounted) {
    showAppSnackBar(
      context,
      "Couldn't send the shortcut. The scrcpy window may be closed, or "
      'Windows kept another app in front.',
      type: AppSnackBarType.warning,
    );
  }
}

/// A tooltip naming a shortcut, the keys it sends and, when [reason] is
/// set, why it is off.
class ShortcutTooltip extends StatelessWidget {
  final String label;
  final String combo;
  final String? reason;
  final Widget child;

  const ShortcutTooltip({
    super.key,
    required this.label,
    required this.combo,
    this.reason,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final off = reason;
    return Tooltip(
      richMessage: TextSpan(
        children: [
          TextSpan(
            text: label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const TextSpan(text: '  '),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(combo, style: kMonoStyle.copyWith(fontSize: 12)),
            ),
          ),
          if (off != null) TextSpan(text: '\nOff: $off'),
        ],
      ),
      child: child,
    );
  }
}

/// The six most used shortcuts in one bordered toolbar.
class InstanceShortcutBar extends StatelessWidget {
  final ScrcpyInstance instance;

  const InstanceShortcutBar({super.key, required this.instance});

  static const _buttons = [
    (shortcutBack, Icons.arrow_back, 'Back'),
    (shortcutHome, Icons.home_outlined, 'Home'),
    (shortcutAppSwitch, Icons.crop_square, 'Recent apps'),
    (shortcutScreenOff, Icons.mobile_off, 'Turn screen off (keeps mirroring)'),
    (shortcutRotateDevice, Icons.screen_rotation, 'Rotate device screen'),
    (shortcutFullscreen, Icons.fullscreen, 'Fullscreen'),
  ];

  @override
  Widget build(BuildContext context) {
    final command = instance.fullCommand;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.appBackground,
        border: Border.all(color: context.appDivider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final (shortcut, icon, label) in _buttons)
            _QuickButton(
              icon: icon,
              label: label,
              combo: ScrcpyShortcutService.comboLabel(shortcut, command),
              reason: ScrcpyShortcutService.unavailableReason(
                shortcut,
                command,
              ),
              onPressed: () => _send(context, instance, shortcut),
            ),
        ],
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  final IconData icon;
  final String label;

  /// The keys it sends, e.g. "Left Alt+H".
  final String combo;

  /// Why the button is off, or null when it works.
  final String? reason;
  final VoidCallback onPressed;

  const _QuickButton({
    required this.icon,
    required this.label,
    required this.combo,
    required this.reason,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ShortcutTooltip(
      label: label,
      combo: combo,
      reason: reason,
      child: IconButton(
        icon: Icon(icon, size: 18, semanticLabel: '$label, sends $combo'),
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: reason == null ? onPressed : null,
      ),
    );
  }
}

/// A menu of every shortcut the instance supports, grouped by category.
/// [labeled] shows it as a "More" button; otherwise a keyboard icon.
class InstanceShortcutMenu extends StatelessWidget {
  final ScrcpyInstance instance;
  final bool labeled;

  const InstanceShortcutMenu({
    super.key,
    required this.instance,
    this.labeled = false,
  });

  @override
  Widget build(BuildContext context) {
    // itemBuilder runs in the tap handler, where the theme can't be watched.
    final secondary = context.appTextSecondary;
    return PopupMenuButton<ScrcpyShortcut>(
      tooltip: 'All shortcuts',
      // Wide enough that labels and combos fit on one line.
      constraints: const BoxConstraints(minWidth: 380),
      onSelected: (shortcut) => _send(context, instance, shortcut),
      icon: labeled
          ? null
          : const Icon(
              Icons.keyboard_outlined,
              size: 18,
              semanticLabel: 'All shortcuts',
            ),
      itemBuilder: (context) {
        final command = instance.fullCommand;
        final items = <PopupMenuEntry<ScrcpyShortcut>>[];
        for (final category in scrcpyShortcutCategories) {
          final available = category.shortcuts.where(
            (s) => ScrcpyShortcutService.unavailableReason(s, command) == null,
          );
          if (available.isEmpty) continue;
          if (items.isNotEmpty) items.add(const PopupMenuDivider());
          items.add(
            PopupMenuItem(
              enabled: false,
              height: 32,
              child: Text(
                category.title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: secondary,
                ),
              ),
            ),
          );
          for (final shortcut in available) {
            final combo = ScrcpyShortcutService.comboLabel(shortcut, command);
            items.add(
              PopupMenuItem(
                value: shortcut,
                height: 36,
                child: ShortcutTooltip(
                  label: shortcut.action,
                  combo: combo,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          shortcut.action,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Text(
                        combo,
                        style: kMonoStyle.copyWith(
                          fontSize: 12,
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }
        if (items.isEmpty) {
          final reason = ScrcpyShortcutService.unavailableReason(
            shortcutHome,
            command,
          );
          items.add(
            PopupMenuItem(enabled: false, child: Text('No shortcuts: $reason')),
          );
        }
        return items;
      },
      child: labeled ? const _MoreLabel() : null,
    );
  }
}

/// The "More" button face: keyboard icon, label and chevron.
class _MoreLabel extends StatelessWidget {
  const _MoreLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: context.appBackground,
        border: Border.all(color: context.appDivider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Icon(
            Icons.keyboard_outlined,
            size: 16,
            color: context.appTextPrimary,
          ),
          Text(
            'More',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: context.appTextPrimary,
            ),
          ),
          Icon(Icons.expand_more, size: 16, color: context.appTextPrimary),
        ],
      ),
    );
  }
}
