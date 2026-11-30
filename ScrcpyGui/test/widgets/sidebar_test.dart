import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/sidebar.dart';

import '../helpers/themed_app.dart';

void main() {
  testWidgets('items are reachable by keyboard and activate with Enter', (
    tester,
  ) async {
    final picked = <int>[];
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Sidebar(selectedIndex: 0, onItemSelected: picked.add),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(picked, [1]);
    expect(
      tester.getSemantics(find.text('Home')),
      matchesSemantics(
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
        label: 'Home',
      ),
    );
  });
}
