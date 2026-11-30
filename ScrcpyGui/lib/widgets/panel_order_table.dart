/// The Settings table of Home panels: drag a row to reorder, tick Show, Full
/// Width and Lock Expanded per panel.
library;

import 'package:flutter/material.dart';

import '../models/settings_model.dart';
import '../theme/app_theme_colors.dart';

const _kHandleWidth = 32.0;

/// Home panel titles by panel id. The `displayName` stored in settings is
/// left as it is in the file and not shown, so old files need no change.
final _panelTitles = {
  for (final panel in buildDefaultPanels()) panel.id: panel.displayName,
};

/// The Command panel holds Run, so it cannot be hidden.
const _alwaysShownPanelId = 'actions';

class PanelOrderTable extends StatelessWidget {
  final List<PanelSettings> panels;

  /// Receives the whole list after any reorder or checkbox change.
  final ValueChanged<List<PanelSettings>> onChanged;

  const PanelOrderTable({
    super.key,
    required this.panels,
    required this.onChanged,
  });

  void _move(int from, int to) {
    // ReorderableListView counts [to] as if the row were still in place.
    if (to > from) to--;
    final panel = panels[from];
    onChanged(
      [...panels]
        ..removeAt(from)
        ..insert(to, panel),
    );
  }

  void _update(int index, PanelSettings Function(PanelSettings) update) {
    onChanged([...panels]..[index] = update(panels[index]));
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    final headerStyle = TextStyle(
      color: context.appPrimary,
      fontWeight: FontWeight.bold,
    );
    return Container(
      decoration: BoxDecoration(
        color: context.appInputFill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: textColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: _kHandleWidth),
                Expanded(flex: 3, child: Text('Panel', style: headerStyle)),
                for (final title in ['Show', 'Full Width', 'Lock Expanded'])
                  Expanded(
                    flex: 2,
                    child: Center(child: Text(title, style: headerStyle)),
                  ),
              ],
            ),
          ),
          ReorderableListView.builder(
            // Settings scrolls as a whole; the list only sizes to its rows.
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: panels.length,
            onReorder: _move,
            itemBuilder: (context, i) => _PanelRow(
              key: ValueKey(panels[i].id),
              index: i,
              panel: panels[i],
              onUpdate: (update) => _update(i, update),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelRow extends StatelessWidget {
  final int index;
  final PanelSettings panel;
  final ValueChanged<PanelSettings Function(PanelSettings)> onUpdate;

  const _PanelRow({
    super.key,
    required this.index,
    required this.panel,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    final title = _panelTitles[panel.id] ?? panel.displayName;

    Widget checkbox(
      String label,
      bool value,
      PanelSettings Function(PanelSettings, bool)? update, {
      String? tooltip,
    }) {
      final box = Checkbox(
        value: value,
        semanticLabel: '$label $title',
        onChanged: update == null
            ? null
            : (v) => onUpdate((p) => update(p, v ?? false)),
        activeColor: context.appPrimary,
        checkColor: context.appOnPrimary,
      );
      return Expanded(
        flex: 2,
        child: Center(
          child: tooltip == null ? box : Tooltip(message: tooltip, child: box),
        ),
      );
    }

    final alwaysShown = panel.id == _alwaysShownPanelId;

    return Container(
      padding: const EdgeInsets.all(12),
      // Opaque, so the row stays readable while it is being dragged.
      decoration: BoxDecoration(
        color: context.appInputFill,
        border: Border(
          bottom: BorderSide(color: textColor.withValues(alpha: 0.1)),
        ),
      ),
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
                  child: Icon(Icons.drag_indicator, size: 18, color: textColor),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              title,
              style: TextStyle(color: textColor, fontSize: 14),
            ),
          ),
          checkbox(
            'Show',
            alwaysShown || panel.visible,
            alwaysShown ? null : (p, v) => p.copyWith(visible: v),
            tooltip: alwaysShown ? 'The Command panel is always shown' : null,
          ),
          checkbox(
            'Full width',
            panel.isFullWidth,
            (p, v) => p.copyWith(isFullWidth: v),
          ),
          checkbox(
            'Lock expanded',
            panel.lockedExpanded,
            (p, v) => p.copyWith(lockedExpanded: v),
          ),
        ],
      ),
    );
  }
}
