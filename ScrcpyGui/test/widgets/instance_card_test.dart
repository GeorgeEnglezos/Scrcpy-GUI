import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_instance_model.dart';
import 'package:scrcpy_gui_prod/services/scrcpy_flags.dart';
import 'package:scrcpy_gui_prod/widgets/instance_card.dart';

import '../helpers/themed_app.dart';

final _now = DateTime(2026, 12, 1, 10, 0);

ScrcpyInstance _instance(String command) => ScrcpyInstance(
  pid: 0x7fffffff,
  serial: 'R58N12',
  fullCommand: command,
  connectionType: ConnectionType.usb,
  startTime: _now.subtract(const Duration(minutes: 12)),
  memoryUsage: 62,
  modes: instanceModes(command),
);

final _noop = InstanceActions(
  onShowWindow: () {},
  onCopy: () {},
  onRestart: () {},
  onClose: () {},
);

Future<void> _pump(WidgetTester tester, Widget child, {double width = 900}) =>
    tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

void main() {
  group('InstanceCard', () {
    testWidgets('shows the name, link, mode chips and stats line', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pump(
        tester,
        InstanceCard(
          instance: _instance(
            r'scrcpy --record=C:\v\pixel8.mp4 --new-display=1920x1080',
          ),
          name: 'Pixel 8',
          now: _now,
          actions: _noop,
          windowControls: true,
        ),
        // The test font is wider than the app's; this matches its room.
        width: 1300,
      );
      expect(find.text('Pixel 8'), findsOneWidget);
      expect(find.text('USB'), findsOneWidget);
      expect(find.text('● Recording · pixel8.mp4'), findsOneWidget);
      expect(find.text('Virtual display 1920×1080'), findsOneWidget);
      final meta = find.text('R58N12  ·  up 12m  ·  62 MB');
      // The stats share the name's line.
      expect(
        tester.getCenter(meta).dy,
        closeTo(tester.getCenter(find.text('Pixel 8')).dy, 4),
      );
      expect(find.text('Show window'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);
    });

    testWidgets('a view-only mirror says why its phone buttons are off', (
      tester,
    ) async {
      await _pump(
        tester,
        InstanceCard(
          instance: _instance('scrcpy -n'),
          name: 'Tab',
          now: _now,
          actions: _noop,
          windowControls: true,
        ),
      );
      expect(find.text('View-only'), findsOneWidget);
      expect(
        find.text('Phone buttons are off: this mirror is view-only.'),
        findsOneWidget,
      );
    });

    testWidgets('fits a narrow panel: Show window turns into an icon', (
      tester,
    ) async {
      await _pump(
        tester,
        InstanceCard(
          instance: _instance('scrcpy --record=a.mp4 -n --video-source=camera'),
          name: 'A phone with a rather long model name',
          now: _now,
          actions: _noop,
          windowControls: true,
        ),
        width: 430,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Show window'), findsNothing);
      expect(find.byTooltip('Show window'), findsWidgets);
    });

    testWidgets('a no-window mirror cannot be shown, and says why', (
      tester,
    ) async {
      await _pump(
        tester,
        InstanceCard(
          instance: _instance('scrcpy --no-window --record=a.mp4'),
          name: 'Pixel 8',
          now: _now,
          actions: _noop,
          windowControls: true,
        ),
      );
      final button = tester.widget<TextButton>(
        find.ancestor(
          of: find.text('Show window'),
          matching: find.byWidgetPredicate((w) => w is TextButton),
        ),
      );
      expect(button.onPressed, isNull);
      expect(find.byTooltip('This mirror has no window'), findsOneWidget);
    });

    testWidgets('without window controls there are no shortcuts', (
      tester,
    ) async {
      await _pump(
        tester,
        InstanceCard(
          instance: _instance('scrcpy'),
          name: 'Pixel 8',
          now: _now,
          actions: _noop,
          windowControls: false,
        ),
      );
      expect(find.text('More'), findsNothing);
      expect(find.text('Show window'), findsNothing);
      expect(find.byTooltip('Close'), findsOneWidget);
    });
  });

  testWidgets('the closing card offers Force close after a few seconds', (
    tester,
  ) async {
    var forced = false;
    await _pump(
      tester,
      ClosingCard(
        name: 'Pixel 8',
        recordFile: 'a.mp4',
        onForceClose: () => forced = true,
      ),
    );
    expect(find.text('Closing… finishing a.mp4'), findsOneWidget);
    expect(find.text('Force close'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Force close'));
    expect(forced, isTrue);
  });
}
