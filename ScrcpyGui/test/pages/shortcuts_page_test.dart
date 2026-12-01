import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_shortcut.dart';
import 'package:scrcpy_gui_prod/pages/shortcuts_page.dart';

import '../helpers/themed_app.dart';

void main() {
  testWidgets('every shortcut category shows with its own icon', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(themedApp(const ShortcutsPage()));
    await tester.pump();

    for (final category in scrcpyShortcutCategories) {
      expect(find.text(category.title), findsOneWidget);
    }
    // The page header is the only keyboard icon; a category whose title has
    // no icon entry would fall back to it.
    expect(find.byIcon(Icons.keyboard), findsOneWidget);
  });
}
