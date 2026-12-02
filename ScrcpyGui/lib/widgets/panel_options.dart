/// Home panel options the user can show or hide: the reflowing grid that
/// lays out the visible ones and the dialog that picks them.
library;

import 'package:flutter/material.dart';

import '../models/settings_model.dart';
import '../services/settings_service.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'app_snackbar.dart';

const _kGap = 16.0;
const _kColumns = 3;
const _kHandleWidth = 32.0;

/// One option inside a Home panel. [flag] doubles as its id in settings.
class PanelOption {
  final String flag;
  final String label;
  final String description;

  /// Builds the input; it receives this option so label and tooltip are
  /// written once.
  final Widget Function(PanelOption option) build;

  /// The option currently adds something to the command.
  final bool inUse;

  /// Resets the option; called when the user hides it while [inUse].
  final VoidCallback? onClear;

  /// How many of the three columns the option takes.
  final int span;

  const PanelOption({
    required this.flag,
    required this.label,
    required this.description,
    required this.build,
    this.inUse = false,
    this.onClear,
    this.span = 1,
  }) : assert(span >= 1 && span <= _kColumns);

  /// [span] kept to 1..3 so a bad value cannot stall [packOptionRows].
  int get columns => span.clamp(1, _kColumns);
}

PanelSettings? _panel(String panelId) {
  for (final panel in SettingsService.currentSettings?.panelOrder ?? const []) {
    if (panel.id == panelId) return panel;
  }
  return null;
}

/// Ids of the options hidden in the panel [panelId].
List<String> hiddenOptionsOf(String panelId) =>
    _panel(panelId)?.hiddenOptions ?? const [];

/// [options] in the saved [order]. Options missing from it (new ones from a
/// later version) follow in their built-in order.
List<PanelOption> orderedOptions(
  List<PanelOption> options,
  List<String> order,
) {
  final rank = {for (var i = 0; i < order.length; i++) order[i]: i};
  final known = options.where((o) => rank.containsKey(o.flag)).toList()
    ..sort((a, b) => (rank[a.flag] ?? 0).compareTo(rank[b.flag] ?? 0));
  return [...known, ...options.where((o) => !rank.containsKey(o.flag))];
}

/// Splits [options] into rows of three columns. Each row takes, in order,
/// the next options that still fit, so a wide option that does not fit lets
/// later narrow ones fill the gap and only the last row can be short.
List<List<PanelOption>> packOptionRows(List<PanelOption> options) {
  final rows = <List<PanelOption>>[];
  final left = [...options];
  while (left.isNotEmpty) {
    final row = <PanelOption>[];
    var free = _kColumns;
    for (var i = 0; i < left.length && free > 0;) {
      if (left[i].columns <= free) {
        free -= left[i].columns;
        row.add(left.removeAt(i));
      } else {
        i++;
      }
    }
    rows.add(row);
  }
  return rows;
}

/// The visible options of [panelId] in rows of three. Rebuilds when the
/// hidden set changes.
class PanelOptionGrid extends StatelessWidget {
  final String panelId;
  final List<PanelOption> options;

  const PanelOptionGrid({
    super.key,
    required this.panelId,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SettingsService().appSettingsNotifier,
      builder: (context, _) {
        final hidden = hiddenOptionsOf(panelId);
        final order = _panel(panelId)?.optionOrder ?? const [];
        final visible = orderedOptions(
          options,
          order,
          // An option that has a value stays on screen even when hidden, so
          // a value set elsewhere (New Display refills Resolution, a loaded
          // default) is never in the command without its field.
        ).where((o) => !hidden.contains(o.flag) || o.inUse);
        final rows = packOptionRows(visible.toList());
        if (rows.isEmpty) {
          return Text(
            'All options are hidden. Use the pencil button to show them.',
            style: TextStyle(color: context.appTextSecondary, fontSize: 13),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) const SizedBox(height: _kGap),
              _OptionRow(rows[r]),
            ],
          ],
        );
      },
    );
  }
}

class _OptionRow extends StatelessWidget {
  final List<PanelOption> row;

  const _OptionRow(this.row);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Fixed widths, not flex, so a wide cell lines up with the columns
        // of the rows around it.
        final column =
            (constraints.maxWidth - _kGap * (_kColumns - 1)) / _kColumns;
        return Row(
          // Top, so a cell with a caption under its field (Recording's file
          // name) keeps its neighbours level with the field.
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < row.length; i++) ...[
              if (i > 0) const SizedBox(width: _kGap),
              SizedBox(
                width: column * row[i].columns + _kGap * (row[i].columns - 1),
                child: row[i].build(row[i]),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Lists every option of [panelId] with its flag, description and a Show
/// checkbox, in an order the user can drag. Hiding an option that is in use
/// clears it first.
Future<void> showPanelOptionsDialog(
  BuildContext context, {
  required String panelId,
  required String title,
  required List<PanelOption> options,
}) {
  final hidden = hiddenOptionsOf(panelId).toSet();
  final cleared = <String>{};
  var ordered = orderedOptions(options, _panel(panelId)?.optionOrder ?? []);
  bool isBuiltInOrder() => [
    for (var i = 0; i < options.length; i++) ordered[i] == options[i],
  ].every((same) => same);

  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        Future<void> save() async {
          final saved = await SettingsService().updatePanel(
            panelId,
            (panel) => panel.copyWith(
              hiddenOptions: [
                for (final o in options)
                  if (hidden.contains(o.flag)) o.flag,
              ],
              optionOrder: isBuiltInOrder()
                  ? const []
                  : [for (final o in ordered) o.flag],
            ),
          );
          if (!saved && ctx.mounted) {
            showAppSnackBar(
              ctx,
              "Couldn't save the $title options. Check the logs.",
              type: AppSnackBarType.error,
            );
          }
        }

        void move(int from, int to) {
          // ReorderableListView counts [to] as if the row were still in place.
          if (to > from) to--;
          final option = ordered[from];
          setDialogState(() {
            ordered = [...ordered]
              ..removeAt(from)
              ..insert(to, option);
          });
          save();
        }

        void setShown(PanelOption option, bool show) {
          if (!show && option.inUse && !cleared.contains(option.flag)) {
            option.onClear?.call();
            cleared.add(option.flag);
          }
          setDialogState(() {
            show ? hidden.remove(option.flag) : hidden.add(option.flag);
          });
          save();
        }

        final headerStyle = TextStyle(
          color: ctx.appTextSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        );

        return AlertDialog(
          backgroundColor: ctx.appSurface,
          title: Row(
            children: [
              Icon(Icons.edit_outlined, color: ctx.appPrimary, size: 22),
              const SizedBox(width: 8),
              Text(
                '$title options',
                style: TextStyle(color: ctx.appTextPrimary, fontSize: 16),
              ),
            ],
          ),
          content: SizedBox(
            width: 680,
            height: 480,
            child: Column(
              children: [
                Row(
                  children: [
                    const SizedBox(width: _kHandleWidth),
                    SizedBox(
                      width: 240,
                      child: Text('Option', style: headerStyle),
                    ),
                    const SizedBox(width: _kGap),
                    Expanded(child: Text('Description', style: headerStyle)),
                    SizedBox(
                      width: 56,
                      child: Center(child: Text('Show', style: headerStyle)),
                    ),
                  ],
                ),
                Divider(color: ctx.appDivider),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: ordered.length,
                    onReorder: move,
                    itemBuilder: (ctx, i) => DecoratedBox(
                      key: ValueKey(ordered[i].flag),
                      decoration: BoxDecoration(
                        color: ctx.appSurface,
                        border: Border(
                          bottom: BorderSide(color: ctx.appDivider),
                        ),
                      ),
                      child: _OptionTableRow(
                        index: i,
                        option: ordered[i],
                        shown: !hidden.contains(ordered[i].flag),
                        inUse:
                            ordered[i].inUse &&
                            !cleared.contains(ordered[i].flag),
                        onChanged: (show) => setShown(ordered[i], show),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Some options depend on others (Resolution needs New '
                  'Display, for example). A hidden option shows again while '
                  'it has a value.',
                  style: TextStyle(color: ctx.appTextSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isBuiltInOrder()
                  ? null
                  : () {
                      setDialogState(() => ordered = [...options]);
                      save();
                    },
              child: const Text('Reset order'),
            ),
            TextButton(
              onPressed: hidden.isEmpty
                  ? null
                  : () {
                      setDialogState(hidden.clear);
                      save();
                    },
              child: const Text('Show all'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ],
        );
      },
    ),
  );
}

class _OptionTableRow extends StatelessWidget {
  final int index;
  final PanelOption option;
  final bool shown;
  final bool inUse;
  final ValueChanged<bool> onChanged;

  const _OptionTableRow({
    required this.index,
    required this.option,
    required this.shown,
    required this.inUse,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: _kHandleWidth,
            child: ReorderableDragStartListener(
              index: index,
              child: MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: Tooltip(
                  message: 'Drag to reorder',
                  child: Icon(
                    Icons.drag_indicator,
                    size: 18,
                    color: context.appTextSecondary,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        option.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appTextPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (inUse) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: context.appPrimary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'in use',
                          style: TextStyle(
                            color: context.appPrimary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  option.flag,
                  overflow: TextOverflow.ellipsis,
                  style: kMonoStyle.copyWith(
                    color: context.appTextSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: _kGap),
          Expanded(
            child: Tooltip(
              message: option.description,
              waitDuration: const Duration(milliseconds: 400),
              child: Text(
                option.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.appTextSecondary, fontSize: 12),
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Center(
              child: Checkbox(
                value: shown,
                semanticLabel: 'Show ${option.label}',
                onChanged: (v) => onChanged(v ?? false),
                activeColor: context.appPrimary,
                checkColor: context.appOnPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
