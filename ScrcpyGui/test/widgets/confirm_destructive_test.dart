import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/confirm_destructive.dart';

import '../helpers/themed_app.dart';

void main() {
  // Callers delete or kill only on true, so every way out but the action
  // button must give false.
  Future<bool?> answer(
    WidgetTester tester,
    Future<void> Function() close,
  ) async {
    bool? result;
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await confirmDestructive(
                context,
                title: 'Delete it?',
                message: 'Gone for good.',
                action: 'Delete',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await close();
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('the action button returns true', (tester) async {
    expect(await answer(tester, () => tester.tap(find.text('Delete'))), true);
  });

  testWidgets('Cancel returns false', (tester) async {
    expect(await answer(tester, () => tester.tap(find.text('Cancel'))), false);
  });

  testWidgets('dismissing the dialog returns false', (tester) async {
    expect(await answer(tester, () => tester.tapAt(const Offset(5, 5))), false);
  });
}
