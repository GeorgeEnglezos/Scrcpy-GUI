import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer/ctx_menu.dart';
import 'package:scrcpy_gui_prod/widgets/ui_scale.dart';

import '../../helpers/themed_app.dart';

/// Opens the menu at [at] with the app rendered at [scale], and returns where
/// the menu actually painted in window coordinates.
Future<Offset> menuOriginFor(
  WidgetTester tester, {
  required double scale,
  required Offset at,
}) async {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final controller = CtxMenuController();
  addTearDown(controller.dismiss);

  await tester.pumpWidget(
    themedApp(
      Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => controller.show(context, at, [
            CtxMenuItem(icon: Icons.star, label: 'Only item', onTap: () {}),
          ]),
          child: const Text('open'),
        ),
      ),
      builder: (context, child) => UiScale(scale: scale, child: child!),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pump();

  return tester.getTopLeft(find.byType(Material).last);
}

void main() {
  group('CtxMenuController.show', () {
    // The App Drawer passes a gesture's globalPosition, which is a raw window
    // coordinate, but the overlay paints inside the UI scale transform. Without
    // converting, the menu opens short of the click by the scale factor: a
    // click at (500, 400) at 80% used to open the menu at (400, 320).
    testWidgets('opens at the click point when the app is scaled', (tester) async {
      final origin = await menuOriginFor(
        tester,
        scale: 0.8,
        at: const Offset(500, 400),
      );

      expect(origin.dx, closeTo(500, 1));
      expect(origin.dy, closeTo(400, 1));
    });

    testWidgets('opens at the click point at full size', (tester) async {
      final origin = await menuOriginFor(
        tester,
        scale: 1.0,
        at: const Offset(500, 400),
      );

      expect(origin.dx, closeTo(500, 1));
      expect(origin.dy, closeTo(400, 1));
    });
  });

  group('CtxMenuController keyboard', () {
    late CtxMenuController controller;
    late List<String> picked;
    final opener = FocusNode(debugLabel: 'opener');

    Future<void> openMenu(WidgetTester tester) async {
      controller = CtxMenuController();
      addTearDown(() => controller.dismiss(restoreFocus: false));
      picked = [];
      await tester.pumpWidget(
        themedApp(
          Builder(
            builder: (context) => ElevatedButton(
              focusNode: opener,
              onPressed: () => controller.show(context, Offset.zero, [
                CtxMenuItem(
                  icon: Icons.star,
                  label: 'First',
                  onTap: () => picked.add('First'),
                ),
                CtxMenuItem(
                  icon: Icons.star,
                  label: 'Second',
                  onTap: () => picked.add('Second'),
                ),
              ]),
              child: const Text('open'),
            ),
          ),
        ),
      );
      opener.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
    }

    testWidgets('Esc closes the menu and gives focus back', (tester) async {
      await openMenu(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(find.text('First'), findsNothing);
      expect(opener.hasFocus, isTrue);
    });

    testWidgets('arrow keys move between rows and Enter picks one', (
      tester,
    ) async {
      await openMenu(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(picked, ['Second']);
      expect(find.text('First'), findsNothing);
      expect(opener.hasFocus, isTrue);
    });
  });
}
