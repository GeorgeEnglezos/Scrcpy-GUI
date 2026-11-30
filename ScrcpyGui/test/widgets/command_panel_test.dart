import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/command_panel.dart';

import '../helpers/themed_app.dart';

void main() {
  Future<void> pumpPanel(
    WidgetTester tester, {
    required VoidCallback onRun,
    required bool runOnRowTap,
  }) => tester.pumpWidget(
    themedApp(
      Scaffold(
        body: CommandPanel(
          command: 'winget uninstall --exact Genymobile.scrcpy',
          onRun: onRun,
          runOnRowTap: runOnRowTap,
        ),
      ),
    ),
  );

  // Uninstall rows: a stray click on the row must not run the command.
  testWidgets('with runOnRowTap off only the Run button runs', (tester) async {
    var runs = 0;
    await pumpPanel(tester, onRun: () => runs++, runOnRowTap: false);

    await tester.tap(find.byType(RichText).first);
    expect(runs, 0);

    await tester.tap(find.text('Run'));
    expect(runs, 1);
  });
}
