import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/recording_commands_panel.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/widgets/custom_checkbox.dart';

import '../../helpers/themed_app.dart';

// The Enable Recording walkthrough: what turning recording on shows and sets.
void main() {
  final recordings = p.join('base', 'ScrcpyGui', 'Recordings');

  Future<CommandNotifier> pumpPanel(WidgetTester tester) async {
    final notifier = CommandNotifier(appRecordingsDirectory: recordings);
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      themedApp(
        const Scaffold(
          body: SingleChildScrollView(child: RecordingCommandsPanel()),
        ),
        providers: [
          ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
        ],
      ),
    );
    return notifier;
  }

  testWidgets('recording follows the checkbox, not the file name', (
    tester,
  ) async {
    final notifier = await pumpPanel(tester);
    final checkbox = find.widgetWithText(CustomCheckbox, 'Enable Recording');
    final fileName = find.widgetWithText(TextField, 'File Name');

    // 1. Tick: File Name stays empty, so every Run gets a fresh dated name;
    // the placeholder says so and the line under it says where it goes.
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(notifier.current.recordEnabled, isTrue);
    expect(notifier.current.outputFile, isEmpty);
    expect(notifier.current.outputFormat, 'mp4');
    expect(find.text('Scrcpy_(date and time)'), findsOneWidget);
    expect(find.text('Saved in: $recordings'), findsOneWidget);
    expect(notifier.fullCommand, contains('--record='));

    // 2. Type a name: it lands in the recordings folder.
    await tester.enterText(fileName, 'myclip');
    await tester.pump();
    expect(
      notifier.fullCommand,
      endsWith('--record=${p.join(recordings, 'myclip.mp4')}'),
    );

    // 3. Untick and tick again: the typed name is kept.
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(notifier.current.outputFile, 'myclip');
  });

  testWidgets('Saved in shows the folder of a full path', (tester) async {
    final notifier = await pumpPanel(tester);
    await tester.tap(find.widgetWithText(CustomCheckbox, 'Enable Recording'));
    await tester.pumpAndSettle();

    final folder = p.join('D:', 'Videos');
    await tester.enterText(
      find.widgetWithText(TextField, 'File Name'),
      p.join(folder, 'clip.mp4'),
    );
    await tester.pump();

    expect(notifier.current.outputFile, p.join(folder, 'clip.mp4'));
    expect(find.text('Saved in: $folder'), findsOneWidget);
  });
}
