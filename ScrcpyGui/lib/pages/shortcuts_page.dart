/// Scrcpy keyboard shortcuts reference page.
library;

import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../models/scrcpy_shortcut.dart';
import '../models/settings_model.dart';
import '../theme/app_theme_colors.dart';
import '../services/settings_service.dart';
import '../widgets/page_header.dart';
import '../widgets/surrounding_panel.dart';
import '../theme/app_constants.dart';

class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({super.key});

  static const _categoryIcons = {
    'Display': Icons.monitor,
    'Window': Icons.crop_free,
    'Device Buttons': Icons.phone_android,
    'Screen Control': Icons.light_mode,
    'Clipboard': Icons.content_paste,
    'Panels': Icons.view_agenda_outlined,
    'Camera (camera mode only)': Icons.camera_alt,
    'Gestures & Other': Icons.touch_app,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      body: Column(
        children: [
          PageHeader(
            icon: Icons.keyboard,
            title: 'Shortcuts',
            subtitle: _modDescription(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double width = constraints.maxWidth;
                  final int columns = width >= 1100
                      ? 3
                      : (width >= 700 ? 2 : 1);
                  final bool isWide = width >= 900;

                  return StaggeredGrid.count(
                    crossAxisCount: columns,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    children: [
                      for (final category in scrcpyShortcutCategories)
                        StaggeredGridTile.fit(
                          crossAxisCellCount: 1,
                          child: _buildCategory(
                            _categoryIcons[category.title] ?? Icons.keyboard,
                            category.title,
                            category.shortcuts,
                            context,
                            isWide,
                          ),
                        ),
                      StaggeredGridTile.fit(
                        crossAxisCellCount: columns,
                        child: _buildFootnotes(context),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The configured MOD key(s) in words, or scrcpy's default.
  static String _modDescription() {
    final mods = SettingsService.currentSettings?.shortcutMod ?? const [];
    if (mods.isEmpty) return 'MOD = Left Alt or Left Super (Win / Cmd)';
    return 'MOD = ${mods.map((m) => shortcutModNames[m] ?? m).join(' or ')}';
  }

  Widget _buildCategory(
    IconData icon,
    String title,
    List<ScrcpyShortcut> shortcuts,
    BuildContext context,
    bool isWide,
  ) {
    return SurroundingPanel(
      icon: icon,
      title: title,
      lockedExpanded: true,
      contentPadding: const EdgeInsets.all(0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < shortcuts.length; i++)
            _buildShortcutRow(shortcuts[i], i.isEven, context, isWide),
        ],
      ),
    );
  }

  Widget _buildShortcutRow(
    ScrcpyShortcut shortcut,
    bool isEven,
    BuildContext context,
    bool isWide,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isEven
            ? context.appHover.withValues(
                alpha: context.isDarkTheme ? 0.12 : 0.4,
              )
            : Colors.transparent,
      ),
      child: Builder(
        builder: (context) {
          final Widget label = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  shortcut.action,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.appTextSecondary,
                  ),
                ),
              ),
              if (shortcut.tooltip != null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: shortcut.tooltip!,
                  child: Icon(
                    Icons.info_outline,
                    size: 13,
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ],
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: label),
                const SizedBox(width: 16),
                Flexible(child: _buildCombos(shortcut.combos, context)),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              label,
              const SizedBox(height: 8),
              _buildCombos(shortcut.combos, context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCombos(List<String> combos, BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (int i = 0; i < combos.length; i++) ...[
          if (i > 0)
            Text(
              'or',
              style: TextStyle(
                fontSize: 12,
                color: context.appTextSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          _buildSingleCombo(combos[i], context),
        ],
      ],
    );
  }

  Widget _buildSingleCombo(String combo, BuildContext context) {
    final bool isMouse =
        combo.contains('click') ||
        combo.contains('Drag') ||
        combo.contains('drop');

    if (isMouse) {
      return _buildMouseChip(combo, context);
    }

    // For combos like "Ctrl+click-and-move", split at the first mouse-action token
    final keys = combo.split('+');
    final List<Widget> chips = [];
    for (int i = 0; i < keys.length; i++) {
      if (i > 0) {
        chips.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '+',
              style: TextStyle(
                fontSize: 12,
                color: context.appTextSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }
      final key = keys[i];
      if (key.contains('click') || key.contains('move')) {
        chips.add(_buildMouseChip(key, context));
      } else {
        chips.add(_buildKeyChip(key, context));
      }
    }

    return Row(mainAxisSize: MainAxisSize.min, children: chips);
  }

  Widget _buildKeyChip(String key, BuildContext context) {
    final bool isMod = key == 'MOD';
    final bool isModifier = key == 'Shift' || key == 'Ctrl' || key == 'Alt';

    final Color bgColor;
    final Color borderColor;
    final Color textColor;

    if (isMod) {
      bgColor = context.appPrimary.withValues(alpha: 0.25);
      borderColor = context.appPrimary.withValues(alpha: 0.7);
      textColor = context.appPrimary;
    } else if (isModifier) {
      bgColor = context.appPrimary.withValues(alpha: 0.1);
      borderColor = context.appPrimary.withValues(alpha: 0.4);
      textColor = context.appPrimary;
    } else {
      bgColor = context.appSurface;
      borderColor = context.appDivider;
      textColor = context.appTextPrimary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        key,
        style: kMonoStyle.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildMouseChip(String label, BuildContext context) {
    final mouseBg = context.appPrimary.withValues(alpha: 0.08);
    final mouseBorder = context.appPrimary.withValues(alpha: 0.35);
    final mouseText = context.appPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: mouseBg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: mouseBorder, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mouse, size: 12, color: mouseText),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: mouseText,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFootnotes(BuildContext context) {
    return SurroundingPanel(
      icon: Icons.info_outline,
      title: 'Notes',
      lockedExpanded: true,
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNote(
            'Shortcuts with repeated keys (e.g. MOD+n+n): keep MOD held, double-press the last key, then release MOD.',
            context,
          ),
          _buildNote(
            'All Ctrl+key shortcuts are forwarded to the device and handled by the active app.',
            context,
          ),
          _buildNote(
            'The MOD key can be changed with the settings page. Options: ${shortcutModNames.keys.join(', ')}.',
            context,
          ),
        ],
      ),
    );
  }

  Widget _buildNote(String text, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: TextStyle(color: context.appPrimary, fontSize: 13)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: context.appTextSecondary,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
