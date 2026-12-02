import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/color_preset.dart';
import 'package:scrcpy_gui_prod/widgets/app_snackbar.dart';

void main() {
  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return context;
  }

  // A SnackBar with an action persists by default on this Flutter version,
  // which left Undo bars on screen forever.
  testWidgets('an Undo snackbar runs its action and still times out', (
    tester,
  ) async {
    final context = await pumpHost(tester);
    var undone = 0;

    showAppSnackBar(
      context,
      'Removed',
      duration: const Duration(seconds: 5),
      actionLabel: 'Undo',
      onAction: () => undone++,
    );
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, 1);

    showAppSnackBar(
      context,
      'Removed again',
      actionLabel: 'Undo',
      onAction: () {},
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Removed again'), findsNothing);
  });

  testWidgets('text reads on the background color', (tester) async {
    final context = await pumpHost(tester);

    showAppSnackBar(context, 'Careful', type: AppSnackBarType.warning);
    await tester.pumpAndSettle();

    final bar = tester.widget<SnackBar>(find.byType(SnackBar));
    final text = tester.widget<Text>(find.text('Careful'));
    expect(text.style?.color, onColor(bar.backgroundColor!));
  });
}
