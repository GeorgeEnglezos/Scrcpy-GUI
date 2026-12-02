/// One running scrcpy instance: its card, and the card shown while it
/// closes.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../models/scrcpy_instance_model.dart';
import '../services/scrcpy_shortcut_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'instance_shortcuts.dart';

/// What a card's buttons do; the panel owns the logic.
class InstanceActions {
  final VoidCallback onShowWindow;
  final VoidCallback? onCopy;
  final VoidCallback? onRestart;
  final VoidCallback onClose;

  const InstanceActions({
    required this.onShowWindow,
    required this.onCopy,
    required this.onRestart,
    required this.onClose,
  });
}

const _red = Color(0xFFFF5A67);
const _green = Color(0xFF3FBF6B);
const _blue = Color(0xFF4A9EFF);
const _purple = Color(0xFF9B7BFF);
const _teal = Color(0xFF2EC4D6);
const _grey = Color(0xFF8A93A3);

/// A mode chip's text color for [hue]: lighter on a dark theme, darker on
/// a light one, so it stays readable on its tinted background.
Color tintText(BuildContext context, Color hue) => context.isDarkTheme
    ? Color.lerp(hue, Colors.white, 0.45)!
    : Color.lerp(hue, Colors.black, 0.4)!;

Color tintFill(BuildContext context, Color hue) =>
    hue.withValues(alpha: context.isDarkTheme ? 0.16 : 0.14);

/// The chips for [modes].
List<({String label, Color hue})> modeChips(InstanceModes modes) {
  final display = modes.virtualDisplay;
  final record = modes.recordFile;
  return [
    if (record != null) (label: '● Recording · $record', hue: _red),
    if (display != null)
      (
        label: display.isEmpty
            ? 'Virtual display'
            : 'Virtual display ${display.replaceAll('x', '×')}',
        hue: _purple,
      ),
    if (modes.camera) (label: 'Camera', hue: _teal),
    if (modes.viewOnly) (label: 'View-only', hue: _grey),
    if (modes.noWindow) (label: 'No window', hue: _grey),
    if (modes.otg) (label: 'OTG', hue: _grey),
    if (modes.audioOnly) (label: 'Audio only', hue: _grey),
  ];
}

class ModeChip extends StatelessWidget {
  final String label;
  final Color hue;

  const ModeChip({super.key, required this.label, required this.hue});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tintFill(context, hue),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: tintText(context, hue),
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration(BuildContext context, double radius) =>
    BoxDecoration(
      color: context.appSurface,
      border: Border.all(color: context.appDivider),
      borderRadius: BorderRadius.circular(radius),
    );

/// The name, which brings the window to the front when [onTap] is set.
class _NameButton extends StatelessWidget {
  final String name;
  final double fontSize;
  final VoidCallback? onTap;

  const _NameButton({required this.name, required this.fontSize, this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Text(
      name,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        color: context.appTextPrimary,
      ),
    );
    final tap = onTap;
    if (tap == null) return text;
    return Tooltip(
      message: 'Show window',
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(6),
        child: text,
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  const _IconAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 18),
      tooltip: label,
      color: color,
      style: IconButton.styleFrom(
        fixedSize: const Size(40, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onPressed,
    );
  }
}

/// The full card: name, mode chips, stats, actions and shortcuts.
/// [windowControls] shows Show window and the shortcuts (Windows only).
class InstanceCard extends StatelessWidget {
  final ScrcpyInstance instance;
  final String name;
  final DateTime now;
  final InstanceActions actions;
  final bool windowControls;

  const InstanceCard({
    super.key,
    required this.instance,
    required this.name,
    required this.now,
    required this.actions,
    required this.windowControls,
  });

  @override
  Widget build(BuildContext context) {
    final wireless = instance.connectionType == ConnectionType.wireless;
    final link = switch (instance.connectionType) {
      ConnectionType.wireless => 'Wi-Fi',
      ConnectionType.usb => 'USB',
      ConnectionType.unknown => null,
    };
    final memory = instance.memoryUsage;
    final meta = [
      ?instance.serial,
      if (instance.startTime != null) 'up ${instance.uptimeAt(now)}',
      if (memory != null) '${memory.toStringAsFixed(0)} MB',
    ].join('  ·  ');
    final chips = modeChips(instance.modes);
    // A --no-window mirror still owns a hidden window, which can't be shown.
    final showWindow = windowControls && !instance.modes.noWindow
        ? actions.onShowWindow
        : null;
    final showTip = showWindow == null
        ? 'This mirror has no window'
        : 'Show window';
    final note = windowControls
        ? ScrcpyShortcutService.offNote(instance.fullCommand)
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Below this the labeled button would squeeze the name out.
        final wide = constraints.maxWidth >= 560;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 18, 14),
          decoration: _cardDecoration(context, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        // On a narrow card the stats wrap under the name.
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _NameButton(
                              name: name,
                              fontSize: 17,
                              onTap: showWindow,
                            ),
                            if (link != null)
                              ModeChip(
                                label: link,
                                hue: wireless ? _blue : _green,
                              ),
                            if (meta.isNotEmpty)
                              Text(
                                meta,
                                style: kMonoStyle.copyWith(
                                  fontSize: 12,
                                  color: context.appTextSecondary,
                                ),
                              ),
                          ],
                        ),
                        if (chips.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final chip in chips)
                                ModeChip(label: chip.label, hue: chip.hue),
                            ],
                          ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      if (windowControls && wide)
                        Tooltip(
                          message: showWindow == null ? showTip : '',
                          child: TextButton.icon(
                            onPressed: showWindow,
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Show window'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              backgroundColor: context.appPrimary.withValues(
                                alpha: 0.18,
                              ),
                              foregroundColor: tintText(
                                context,
                                context.appPrimary,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        )
                      else if (windowControls)
                        _IconAction(
                          icon: Icons.open_in_new,
                          label: showTip,
                          onPressed: showWindow,
                        ),
                      _IconAction(
                        icon: Icons.content_copy,
                        label: 'Copy command',
                        onPressed: actions.onCopy,
                      ),
                      _IconAction(
                        icon: Icons.restart_alt,
                        label: 'Restart (close and reopen)',
                        onPressed: actions.onRestart,
                      ),
                      _IconAction(
                        icon: Icons.close,
                        label: 'Close',
                        color: Colors.red.shade300,
                        onPressed: actions.onClose,
                      ),
                    ],
                  ),
                ],
              ),
              if (windowControls)
                // The toolbar's border sits outside the text edge, so its
                // icons line up with the text above.
                Transform.translate(
                  offset: const Offset(-10, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      InstanceShortcutBar(instance: instance),
                      InstanceShortcutMenu(instance: instance, labeled: true),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            note,
                            style: TextStyle(
                              fontSize: 12,
                              color: context.appTextSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Shown while an instance closes. Force close appears after
/// [forceAfter], for a mirror that won't stop.
class ClosingCard extends StatefulWidget {
  final String name;
  final String? recordFile;
  final VoidCallback onForceClose;
  final Duration forceAfter;

  const ClosingCard({
    super.key,
    required this.name,
    required this.recordFile,
    required this.onForceClose,
    this.forceAfter = const Duration(seconds: 3),
  });

  @override
  State<ClosingCard> createState() => _ClosingCardState();
}

class _ClosingCardState extends State<ClosingCard> {
  bool _canForce = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.forceAfter, () {
      if (mounted) setState(() => _canForce = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.recordFile;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: _cardDecoration(context, 14),
      child: Row(
        spacing: 14,
        children: [
          SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: context.appPrimary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  widget.name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.appTextSecondary,
                  ),
                ),
                Text(
                  file == null ? 'Closing…' : 'Closing… finishing $file',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (_canForce)
            OutlinedButton(
              onPressed: widget.onForceClose,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade300,
                side: BorderSide(
                  color: Colors.red.shade300.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Force close'),
            ),
        ],
      ),
    );
  }
}
