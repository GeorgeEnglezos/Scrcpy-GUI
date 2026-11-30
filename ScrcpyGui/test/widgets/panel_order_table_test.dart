import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/settings_model.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';
import 'package:scrcpy_gui_prod/widgets/panel_order_table.dart';

import '../helpers/themed_app.dart';

void main() {
  late List<PanelSettings> panels;

  Future<void> pumpTable(WidgetTester tester) async {
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          // Settings shows the table inside a scroll view, so it has to
          // size itself to its rows.
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) => PanelOrderTable(
                panels: panels,
                onChanged: (updated) => setState(() => panels = updated),
              ),
            ),
          ),
        ),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
      ),
    );
  }

  List<String> ids() => [for (final p in panels) p.id];

  Finder checkbox(String label) =>
      find.byWidgetPredicate((w) => w is Checkbox && w.semanticLabel == label);

  // Fetched fresh each time: the table is rebuilt with the new list, and an
  // older list widget would still move rows of the old one.
  Future<void> reorder(WidgetTester tester, int from, int to) async {
    tester
        .widget<ReorderableListView>(find.byType(ReorderableListView))
        .onReorder(from, to);
    await tester.pump();
  }

  setUp(() {
    panels = const [
      PanelSettings(id: 'actions', displayName: 'Command'),
      PanelSettings(id: 'audio', displayName: 'Audio'),
      PanelSettings(id: 'otg', displayName: 'OTG Mode', visible: false),
    ];
  });

  testWidgets('dragging a row moves that panel', (tester) async {
    await pumpTable(tester);

    await reorder(tester, 0, 3); // Command to the end
    expect(ids(), ['audio', 'otg', 'actions']);

    await reorder(tester, 1, 0); // OTG to the top
    expect(ids(), ['otg', 'audio', 'actions']);
  });

  testWidgets('dragging a handle moves its own row', (tester) async {
    await pumpTable(tester);
    final rowHeight =
        tester.getCenter(find.text('Audio')).dy -
        tester.getCenter(find.text('Command')).dy;

    // Second handle (Audio) down past OTG Mode.
    await tester.timedDrag(
      find.byIcon(Icons.drag_indicator).at(1),
      Offset(0, rowHeight * 1.6),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();

    expect(ids(), ['actions', 'otg', 'audio']);
  });

  testWidgets('a checkbox changes its own panel after a reorder', (
    tester,
  ) async {
    await pumpTable(tester);
    await reorder(tester, 2, 0); // OTG to the top

    await tester.tap(checkbox('Show OTG Mode'));
    await tester.pump();

    expect(panels.first.id, 'otg');
    expect(panels.first.visible, isTrue);
    expect(panels.last.visible, isTrue);
  });

  testWidgets('the Command panel cannot be hidden', (tester) async {
    await pumpTable(tester);
    final show = tester.widget<Checkbox>(checkbox('Show Command'));
    expect(show.onChanged, isNull);
  });
}
