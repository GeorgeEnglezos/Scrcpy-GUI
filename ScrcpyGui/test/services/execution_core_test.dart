import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/models/settings_model.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/scrcpy_process_service.dart';
import 'package:scrcpy_gui_prod/services/shell_runner.dart';
import 'package:scrcpy_gui_prod/utils/command_executor.dart';

import '../helpers/themed_app.dart';

void main() {
  // Inline run (Open CMD windows off). A run that exits 0 with no output is a
  // success, not "Failed to run command": success is the exit code, never
  // whether there was output. Harmless shell commands stand in for scrcpy.
  group('CommandExecutor.executeCommand inline run', () {
    late BuildContext ctx;

    Future<void> pumpHost(WidgetTester tester) {
      return tester.pumpWidget(
        themedApp(
          Scaffold(
            body: Builder(
              builder: (c) {
                ctx = c;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
    }

    Future<void> runAndWait(WidgetTester tester, String command) async {
      await tester.runAsync(() async {
        CommandExecutor.lastExitReport = null;
        await CommandExecutor.executeCommand(ctx, command);
        // The exit is reported in the background; wait for that report.
        await CommandExecutor.lastExitReport?.timeout(
          const Duration(seconds: 20),
        );
      });
      await tester.pump();
    }

    tearDown(() => ScrcpyProcessService.lastUserKill = null);

    testWidgets('silent success shows Started and no failure', (tester) async {
      await pumpHost(tester);
      await runAndWait(tester, Platform.isWindows ? 'exit /b 0' : 'true');

      expect(find.text('Started'), findsOneWidget);
      expect(find.textContaining('Failed'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('non-zero exit opens the failure dialog with the output', (
      tester,
    ) async {
      await pumpHost(tester);
      await runAndWait(
        tester,
        Platform.isWindows ? 'echo boom & exit /b 3' : 'echo boom; exit 3',
      );

      expect(
        find.textContaining('Command failed (exit code 3)'),
        findsOneWidget,
      );
      expect(find.text('boom'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('failure dialog shows stdout and stderr', (tester) async {
      await pumpHost(tester);
      await runAndWait(
        tester,
        Platform.isWindows
            ? 'echo out& echo err 1>&2& exit /b 3'
            : 'echo out; echo err 1>&2; exit 3',
      );

      expect(find.text('out\nerr'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('exit right after a user kill shows no failure dialog', (
      tester,
    ) async {
      await pumpHost(tester);
      ScrcpyProcessService.lastUserKill = DateTime.now();
      await runAndWait(tester, Platform.isWindows ? 'exit /b 1' : 'exit 1');

      expect(find.byType(AlertDialog), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  // Inline runs have no console, so scrcpy's "Press Enter to continue..."
  // would wait forever and the exit would never be reported.
  group('CommandExecutor.withoutPauseOnExit', () {
    test('removes the bare flag', () {
      expect(
        CommandExecutor.withoutPauseOnExit('scrcpy --pause-on-exit -f'),
        'scrcpy -f',
      );
    });

    test('removes the flag with a value', () {
      expect(
        CommandExecutor.withoutPauseOnExit(
          'scrcpy --pause-on-exit=if-error --no-audio',
        ),
        'scrcpy --no-audio',
      );
      expect(
        CommandExecutor.withoutPauseOnExit(
          'scrcpy --pause-on-exit=true --no-audio',
        ),
        'scrcpy --no-audio',
      );
    });

    test('removes the flag at the end', () {
      expect(
        CommandExecutor.withoutPauseOnExit(
          'scrcpy --no-audio --pause-on-exit=if-error',
        ),
        'scrcpy --no-audio',
      );
    });

    test('leaves the text inside a quoted window title alone', () {
      const cmd = 'scrcpy --window-title="a --pause-on-exit b" -f';
      expect(CommandExecutor.withoutPauseOnExit(cmd), cmd);
    });

    test('leaves a similar flag name alone', () {
      const cmd = 'scrcpy --pause-on-exit-later';
      expect(CommandExecutor.withoutPauseOnExit(cmd), cmd);
    });
  });

  group('CommandExecutor.deriveScriptBaseName', () {
    test('returns scrcpy when no flags present', () {
      expect(
        CommandExecutor.deriveScriptBaseName('scrcpy --pause-on-exit=if-error'),
        equals('scrcpy'),
      );
    });

    test('returns recording when only --record flag present', () {
      expect(
        CommandExecutor.deriveScriptBaseName(
          'scrcpy --pause-on-exit=if-error --record=gameplay.mp4',
        ),
        equals('recording'),
      );
    });

    test('returns package name when only --start-app flag present', () {
      expect(
        CommandExecutor.deriveScriptBaseName(
          'scrcpy --pause-on-exit=if-error --start-app=com.example.app',
        ),
        equals('com.example.app'),
      );
    });

    test('returns recording_package when both flags present', () {
      expect(
        CommandExecutor.deriveScriptBaseName(
          'scrcpy --record=gameplay.mp4 --start-app=com.example.app',
        ),
        equals('recording_com.example.app'),
      );
    });

    test('handles --start-app= with quoted value', () {
      expect(
        CommandExecutor.deriveScriptBaseName(
          r'scrcpy --start-app=\"com.example.app\"',
        ),
        equals('com.example.app'),
      );
    });

    test('handles --start-app with space-separated value', () {
      expect(
        CommandExecutor.deriveScriptBaseName(
          'scrcpy --start-app com.example.app',
        ),
        equals('com.example.app'),
      );
    });
  });

  group('ShellRunner.tokenizeCommand', () {
    test('splits a plain command on spaces', () {
      expect(
        ShellRunner.tokenizeCommand('scrcpy --serial=ABC123'),
        equals(['scrcpy', '--serial=ABC123']),
      );
    });

    test('keeps a quoted value with spaces as a single token', () {
      // Regression for issue #24: window titles with spaces must survive
      // as one argv token instead of splitting at the space.
      expect(
        ShellRunner.tokenizeCommand(
          'scrcpy --window-title="A14 Last" --shortcut-mod=lctrl',
        ),
        equals(['scrcpy', '--window-title=A14 Last', '--shortcut-mod=lctrl']),
      );
    });

    test('preserves backslashes in Windows paths', () {
      expect(
        ShellRunner.tokenizeCommand(r'scrcpy --record="C:\vids\my clip.mp4"'),
        equals(['scrcpy', r'--record=C:\vids\my clip.mp4']),
      );
    });

    test('treats escaped quote as a literal quote, not a delimiter', () {
      expect(
        ShellRunner.tokenizeCommand(r'scrcpy --window-title="A \"B\" C"'),
        equals(['scrcpy', '--window-title=A "B" C']),
      );
    });

    test('empty string yields no tokens', () {
      expect(ShellRunner.tokenizeCommand(''), isEmpty);
    });

    test('runs of spaces do not produce empty tokens', () {
      expect(ShellRunner.tokenizeCommand('a   b'), equals(['a', 'b']));
    });

    test('empty quoted pair produces an empty token', () {
      expect(ShellRunner.tokenizeCommand('a "" b'), equals(['a', '', 'b']));
    });

    test('quoted executable path with spaces stays one token', () {
      expect(
        ShellRunner.tokenizeCommand(
          r'"C:\Program Files\scrcpy\scrcpy.exe" --fullscreen',
        ),
        equals([r'C:\Program Files\scrcpy\scrcpy.exe', '--fullscreen']),
      );
    });
  });

  group('AdbService.normalizeScrcpyExecutable', () {
    tearDown(() => SettingsService.debugSetSettings(null));

    String exeFor(String dir) =>
        p.join(dir, Platform.isWindows ? 'scrcpy.exe' : 'scrcpy');

    void setDirectory(String dir) {
      SettingsService.debugSetSettings(
        AppSettings.defaultSettings().copyWith(scrcpyDirectory: dir),
      );
    }

    test('no configured directory leaves bare scrcpy untouched', () {
      SettingsService.debugSetSettings(null);
      expect(
        AdbService.normalizeScrcpyExecutable('scrcpy --fullscreen'),
        equals('scrcpy --fullscreen'),
      );
    });

    test('bare scrcpy gets the configured path', () {
      final dir = p.join('C:', 'Tools', 'scrcpy');
      setDirectory(dir);
      expect(
        AdbService.normalizeScrcpyExecutable('scrcpy --fullscreen'),
        equals('${exeFor(dir)} --fullscreen'),
      );
    });

    test('scrcpy.exe prefix is replaced too', () {
      final dir = p.join('C:', 'Tools', 'scrcpy');
      setDirectory(dir);
      expect(
        AdbService.normalizeScrcpyExecutable('scrcpy.exe --no-audio'),
        equals('${exeFor(dir)} --no-audio'),
      );
    });

    test('quoted stale full path is rewritten', () {
      final dir = p.join('C:', 'Tools', 'scrcpy');
      setDirectory(dir);
      expect(
        AdbService.normalizeScrcpyExecutable(
          r'"C:\old path\scrcpy.exe" --no-audio',
        ),
        equals('${exeFor(dir)} --no-audio'),
      );
    });

    test('unquoted stale full path is rewritten', () {
      final dir = p.join('C:', 'Tools', 'scrcpy');
      setDirectory(dir);
      expect(
        AdbService.normalizeScrcpyExecutable(r'C:\old\scrcpy.exe --no-audio'),
        equals('${exeFor(dir)} --no-audio'),
      );
    });

    test('directory with spaces emits a quoted executable', () {
      final dir = p.join('C:', 'Program Files', 'scrcpy');
      setDirectory(dir);
      expect(
        AdbService.normalizeScrcpyExecutable('scrcpy --fullscreen'),
        equals('"${exeFor(dir)}" --fullscreen'),
      );
    });

    test('non-scrcpy commands are untouched', () {
      setDirectory(p.join('C:', 'Tools', 'scrcpy'));
      expect(
        AdbService.normalizeScrcpyExecutable('adb devices'),
        equals('adb devices'),
      );
    });
  });
}
