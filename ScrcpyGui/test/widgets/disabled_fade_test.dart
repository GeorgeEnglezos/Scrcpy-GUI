import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/disabled_fade.dart';

void main() {
  Future<int> tapFade(WidgetTester tester, {required bool enabled}) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DisabledFade(
            enabled: enabled,
            child: TextButton(
              onPressed: () => taps++,
              child: const Text('Flex'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Flex'), warnIfMissed: false);
    return taps;
  }

  testWidgets('enabled passes taps through at full opacity', (tester) async {
    expect(await tapFade(tester, enabled: true), 1);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1.0);
  });

  testWidgets('disabled blocks taps and fades', (tester) async {
    expect(await tapFade(tester, enabled: false), 0);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, lessThan(1.0));
  });

  Future<String?> tooltipText(WidgetTester tester, String? reason) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OptionTooltip(
          message: 'Continuously resize the display.',
          disabledReason: reason,
          child: const Text('Flex'),
        ),
      ),
    );
    return tester
        .widget<Tooltip>(find.byType(Tooltip))
        .richMessage
        ?.toPlainText();
  }

  testWidgets('disabled tooltip leads with the reason, then the normal text', (
    tester,
  ) async {
    expect(
      await tooltipText(tester, 'Needs New Display to be enabled.'),
      'Needs New Display to be enabled.\nContinuously resize the display.',
    );
  });

  testWidgets('enabled tooltip shows only the normal text', (tester) async {
    expect(await tooltipText(tester, null), 'Continuously resize the display.');
  });
}
