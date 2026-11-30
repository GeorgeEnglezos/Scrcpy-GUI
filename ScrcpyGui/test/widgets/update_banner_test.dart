import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/update_banner.dart';

import '../helpers/themed_app.dart';

void main() {
  // The test font is wider than the app's, so the 800px default overflows.
  void useWideView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1600, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('shows the version and each button calls its callback', (
    tester,
  ) async {
    useWideView(tester);
    final calls = <String>[];
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: UpdateBanner(
            version: '1.8.0',
            accent: Colors.orange,
            onDownload: () => calls.add('download'),
            onSkip: () => calls.add('skip'),
            onDismiss: () => calls.add('dismiss'),
          ),
        ),
      ),
    );

    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('v1.8.0'), findsOneWidget);

    await tester.tap(find.text('Download Update'));
    await tester.tap(find.text('Skip this version'));
    await tester.tap(find.byTooltip('Dismiss'));
    expect(calls, ['download', 'skip', 'dismiss']);
  });

  testWidgets('a nightly version gets nightly texts and no skip button', (
    tester,
  ) async {
    useWideView(tester);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: UpdateBanner(
            version: '1.8.0-nightly.20261130',
            accent: Colors.orange,
            onDownload: () {},
            onDismiss: () {},
          ),
        ),
      ),
    );

    expect(find.text('Nightly Build Available'), findsOneWidget);
    expect(find.text('Download Nightly'), findsOneWidget);
    expect(find.text('Skip this version'), findsNothing);
  });
}
