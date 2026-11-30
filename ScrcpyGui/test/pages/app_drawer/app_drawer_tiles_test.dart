import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer/app_drawer_tiles.dart';

import '../../helpers/themed_app.dart';

Widget _themed(Widget child) => themedApp(Scaffold(body: child));

void main() {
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
