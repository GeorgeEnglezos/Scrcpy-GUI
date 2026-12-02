import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_instance_model.dart';
import 'package:scrcpy_gui_prod/widgets/instance_shortcuts.dart';

import '../helpers/themed_app.dart';

// No process owns a window with this PID, so a send always fails.
ScrcpyInstance _instance(String command) =>
    ScrcpyInstance(pid: 0x7fffffff, serial: 'abc', fullCommand: command);

Widget _themed(Widget child) => themedApp(Scaffold(body: Center(child: child)));

/// Each shortcut tooltip's text, in order, with the key chip left out.
List<String> _tooltips(WidgetTester tester) => [
  for (final t in tester.widgetList<Tooltip>(
    find.descendant(
      of: find.byType(ShortcutTooltip),
      matching: find.byType(Tooltip),
    ),
  ))
    t.richMessage!.toPlainText().replaceAll('￼', '').trim(),
];

void main() {
  group('InstanceShortcutBar', () {
    testWidgets('offers all six quick shortcuts with the keys they send', (
      tester,
    ) async {
      await tester.pumpWidget(
        _themed(InstanceShortcutBar(instance: _instance('scrcpy -s abc'))),
      );
      expect(_tooltips(tester), [
        'Back',
        'Home',
        'Recent apps',
        'Turn screen off (keeps mirroring)',
        'Rotate device screen',
        'Fullscreen',
      ]);
      expect(find.text('Left Alt+R'), findsNothing); // only on hover
      expect(
        find.bySemanticsLabel('Rotate device screen, sends Left Alt+R'),
        findsOneWidget,
      );
      final buttons = tester.widgetList<IconButton>(find.byType(IconButton));
      expect(buttons.every((b) => b.onPressed != null), isTrue);
    });

    testWidgets('a view-only mirror keeps only Fullscreen, with the reason', (
      tester,
    ) async {
      await tester.pumpWidget(
        _themed(
          InstanceShortcutBar(instance: _instance('scrcpy --no-control')),
        ),
      );
      final buttons = tester
          .widgetList<IconButton>(find.byType(IconButton))
          .toList();
      expect(buttons.where((b) => b.onPressed != null), hasLength(1));
      expect(buttons.last.onPressed, isNotNull);
      expect(_tooltips(tester).first, 'Back  \nOff: this mirror is view-only');
    });

    testWidgets('a failed send says the shortcut did not go through', (
      tester,
    ) async {
      await tester.pumpWidget(
        _themed(InstanceShortcutBar(instance: _instance('scrcpy'))),
      );
      await tester.tap(find.bySemanticsLabel('Home, sends Left Alt+H'));
      await tester.pump();
      expect(find.textContaining("Couldn't send the shortcut"), findsOneWidget);
    });
  });

  group('InstanceShortcutMenu', () {
    Future<void> open(
      WidgetTester tester,
      String command, {
      bool labeled = false,
    }) async {
      await tester.pumpWidget(
        _themed(
          InstanceShortcutMenu(instance: _instance(command), labeled: labeled),
        ),
      );
      await tester.tap(find.byTooltip('All shortcuts'));
      await tester.pumpAndSettle();
    }

    testWidgets('groups shortcuts and names the instance\'s MOD key', (
      tester,
    ) async {
      await open(tester, 'scrcpy --shortcut-mod=rctrl');
      expect(find.text('Device Buttons'), findsOneWidget);
      expect(find.text('Right Ctrl+H'), findsOneWidget);
      expect(find.text('Quit'), findsNothing);
      expect(find.text('Camera (camera mode only)'), findsNothing);
    });

    testWidgets('the labeled form opens the same menu from "More"', (
      tester,
    ) async {
      await open(tester, 'scrcpy', labeled: true);
      expect(find.text('More'), findsOneWidget);
      expect(find.text('Device Buttons'), findsOneWidget);
    });

    testWidgets('camera mode lists the camera group instead of volume', (
      tester,
    ) async {
      await open(tester, 'scrcpy --video-source=camera');
      await tester.scrollUntilVisible(
        find.text('Zoom camera in'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Zoom camera in'), findsOneWidget);
      expect(find.text('Click VOLUME_UP'), findsNothing);
    });

    testWidgets('an instance without a window says why there is nothing', (
      tester,
    ) async {
      await open(tester, 'scrcpy --no-window');
      expect(
        find.text('No shortcuts: this mirror has no window'),
        findsOneWidget,
      );
    });
  });
}
