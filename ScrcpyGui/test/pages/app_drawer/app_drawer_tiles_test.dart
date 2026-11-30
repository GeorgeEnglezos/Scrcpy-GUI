import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer/app_drawer_tiles.dart';

import '../../helpers/themed_app.dart';

Widget _themed(Widget child) => themedApp(Scaffold(body: child));

void main() {
  group('tilesPerRow', () {
    // The App Drawer used to lay tiles out with a Wrap and now builds rows
    // lazily. Its tile width assumes more room than the Wrap actually had, so
    // the Wrap often fit one tile fewer than the column count. The lazy rows
    // must break at exactly the same place or every tile moves.
    testWidgets('breaks lines exactly where a Wrap does', (tester) async {
      const spacing = 8.0;
      tester.view.physicalSize = const Size(2000, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      for (var maxWidth = 400.0; maxWidth <= 1900; maxWidth += 37) {
        final columns = (maxWidth / 110).floor().clamp(3, 12);
        final tileWidth =
            (maxWidth - 32 - spacing * (columns - 1)) / columns;
        final wrapWidth = maxWidth - 32 - 2 - 48;

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: wrapWidth,
                child: Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (var i = 0; i < 30; i++)
                      SizedBox(
                        key: ValueKey(i),
                        width: tileWidth,
                        height: tileWidth,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

        final onFirstLine = [
          for (var i = 0; i < 30; i++)
            if (tester.getTopLeft(find.byKey(ValueKey(i))).dy == 0) i,
        ].length;

        expect(
          tilesPerRow(wrapWidth, tileWidth, spacing),
          onFirstLine,
          reason: 'maxWidth $maxWidth',
        );
      }
    });

    test('always fits at least one tile', () {
      expect(tilesPerRow(50, 100, 8), 1);
      expect(tilesPerRow(500, -10, 8), 1);
    });
  });

  group('AppTile keyboard', () {
    late int taps;
    late Offset? menuAt;

    Future<void> pumpTile(WidgetTester tester) async {
      taps = 0;
      menuAt = null;
      await tester.pumpWidget(
        _themed(
          Center(
            child: SizedBox(
              width: 100,
              height: 100,
              child: AppTile(
                packageName: 'com.example',
                label: 'Example',
                iconFile: null,
                iconLoading: false,
                tileWidth: 100,
                isFavorite: false,
                onTap: () => taps++,
                onSecondaryTap: (p) => menuAt = p,
              ),
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    testWidgets('is reachable with Tab and launches on Enter and Space', (
      tester,
    ) async {
      await pumpTile(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);

      expect(taps, 2);
    });

    testWidgets('Shift+F10 opens the menu at the tile', (tester) async {
      await pumpTile(tester);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

      expect(menuAt, tester.getCenter(find.byType(AppTile)));
      expect(taps, 0);
    });

    testWidgets('is announced as a button with its label', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpTile(tester);

      expect(
        tester.getSemantics(find.byType(AppTile)),
        isSemantics(isButton: true, label: 'Example', isFocusable: true),
      );
      semantics.dispose();
    });
  });
}
