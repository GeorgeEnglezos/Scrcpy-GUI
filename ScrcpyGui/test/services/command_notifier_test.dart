import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';

void main() {
  final recordings = p.join('base', 'ScrcpyGui', 'Recordings');

  // No settings are loaded in tests, so the Recordings setting is empty and
  // the app's own recordings folder must be used instead.
  test('bare recording names go to the app recordings folder', () {
    final notifier = CommandNotifier(appRecordingsDirectory: recordings);
    addTearDown(notifier.dispose);

    notifier.update(
      const ScrcpyCommand(
        recordEnabled: true,
        outputFile: 'myclip',
        outputFormat: 'mp4',
      ),
    );

    expect(notifier.recordingsDirectory, recordings);
    expect(
      notifier.fullCommand,
      endsWith('--record=${p.join(recordings, 'myclip.mp4')}'),
    );
  });

  // Pinned Apps launches an app with Home's options without touching the
  // Applications panel's selection.
  test('commandFor builds an override without changing current', () {
    final notifier = CommandNotifier();
    addTearDown(notifier.dispose);
    notifier.update(const ScrcpyCommand(selectedPackage: 'com.selected'));

    final cmd = notifier.commandFor(
      notifier.current.copyWith(selectedPackage: 'com.pinned'),
    );

    expect(cmd, contains('--start-app=com.pinned'));
    expect(cmd, isNot(contains('com.selected')));
    expect(notifier.current.selectedPackage, 'com.selected');
    expect(notifier.fullCommand, contains('--start-app=com.selected'));
  });

  // An empty File Name is resolved when Run is pressed, so two runs never
  // write the same file.
  test('an empty file name gives a new path on every run', () {
    var now = DateTime(2026, 3, 4, 5, 6, 7);
    final notifier = CommandNotifier(
      appRecordingsDirectory: recordings,
      clock: () => now,
    );
    addTearDown(notifier.dispose);
    notifier.update(
      const ScrcpyCommand(recordEnabled: true, outputFormat: 'mp4'),
    );

    final first = notifier.fullCommand;
    now = now.add(const Duration(seconds: 1));
    final second = notifier.fullCommand;

    expect(
      first,
      endsWith('--record=${p.join(recordings, 'Scrcpy_2026_03_04_05_06_07.mp4')}'),
    );
    expect(
      second,
      endsWith('--record=${p.join(recordings, 'Scrcpy_2026_03_04_05_06_08.mp4')}'),
    );
  });
}
