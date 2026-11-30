import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:scrcpy_gui_prod/services/shell_runner.dart';

void main() {
  // The macOS Terminal launcher is unverifiable on a non-Mac, so the string it
  // hands to osascript is pinned here instead. These guard the two things that
  // actually break scrcpy on macOS: a PATH that misses a package manager, and
  // an unescaped quote that ends the AppleScript string early.
  group('macTerminalDoScript', () {
    test('includes the MacPorts bin dir in the PATH export', () {
      // Lead 1 regression guard: a MacPorts scrcpy/adb lives in /opt/local/bin,
      // which a Finder-launched macOS app won't have on PATH unless we add it.
      final script = ShellRunner.macTerminalDoScript('scrcpy');
      expect(script, contains('/opt/local/bin'));
      expect(script, contains('scrcpy'));
    });

    test('wraps the command in a single Terminal do-script statement', () {
      final script = ShellRunner.macTerminalDoScript('scrcpy');
      expect(script, startsWith('tell application "Terminal" to do script "'));
      expect(script, endsWith('"'));
    });

    test('escapes inner double quotes so quoted args survive AppleScript', () {
      final script = ShellRunner.macTerminalDoScript(
        'scrcpy --window-title="A B"',
      );
      // The user's quotes must reach the shell as \" inside the AppleScript
      // literal; a bare " would terminate the do-script string.
      expect(script, contains(r'--window-title=\"A B\"'));
    });

    test('escapes backslashes before quotes', () {
      final script = ShellRunner.macTerminalDoScript(r'echo a\b');
      expect(script, contains(r'echo a\\b'));
    });
  });

  group('hostFileExists (off Flatpak, the plain File branch)', () {
    late Directory tempDir;

    setUp(() => tempDir = Directory.systemTemp.createTempSync('host_exists'));
    tearDown(() => tempDir.deleteSync(recursive: true));

    test('true for a file that exists', () async {
      final file = File(p.join(tempDir.path, 'scrcpy'))..createSync();
      expect(await ShellRunner.hostFileExists(file.path), isTrue);
    });

    test('false for a path that does not exist', () async {
      final missing = p.join(tempDir.path, 'nope', 'scrcpy');
      expect(await ShellRunner.hostFileExists(missing), isFalse);
    });
  });

  group('runCommandInNewTerminal', () {
    // The failure this guards: the launcher used to return void, so callers
    // reported "opened a terminal" even when no emulator was found. It must
    // report false instead. Only the Linux branch has a reachable no-terminal
    // path, so this runs there; the bogus candidate never resolves, so no
    // window is spawned.
    test(
      'returns false when no terminal emulator is available',
      () async {
        ShellRunner.debugLinuxTerminalCandidates = [
          'scrcpygui-no-such-terminal-xyz',
        ];
        addTearDown(() => ShellRunner.debugLinuxTerminalCandidates = null);

        expect(await ShellRunner.runCommandInNewTerminal('true'), isFalse);
      },
      skip: Platform.isLinux ? false : 'Linux terminal-detection branch only',
    );
  });

  group('startCaptured', () {
    // Stands in for scrcpy's --pause-on-exit=if-error: the command waits for a
    // line on stdin and then fails. With stdin left open it would hang forever,
    // so finishing inside the timeout proves stdin is closed.
    test(
      'a command waiting for input cannot hang; exit code is kept',
      () async {
        final done = await ShellRunner.startCaptured(
          Platform.isWindows ? 'set /p x= & exit /b 3' : 'read x; exit 3',
        );
        final result = await done.timeout(const Duration(seconds: 10));
        expect(result.exitCode, 3);
      },
    );

    test('a silent success reports exit code 0 and empty output', () async {
      final done = await ShellRunner.startCaptured(
        Platform.isWindows ? 'exit /b 0' : 'true',
      );
      final result = await done.timeout(const Duration(seconds: 10));
      expect(result.exitCode, 0);
      expect(result.stdout, isEmpty);
    });

    test('stderr is captured', () async {
      final done = await ShellRunner.startCaptured(
        Platform.isWindows
            ? 'echo oops 1>&2 & exit /b 2'
            : 'echo oops >&2; exit 2',
      );
      final result = await done.timeout(const Duration(seconds: 10));
      expect(result.exitCode, 2);
      expect(result.stderr, 'oops');
    });

    // scrcpy 5 prints this with no device attached and then never exits, so
    // the inline run would sit on "Started" with no failure dialog.
    group('fatalStderr', () {
      late List<int> killed;

      setUp(() {
        killed = [];
        ShellRunner.fatalGrace = const Duration(milliseconds: 200);
        ShellRunner.killTree = (process) {
          killed.add(process.pid);
          process.kill();
        };
      });
      tearDown(() {
        ShellRunner.fatalGrace = const Duration(seconds: 2);
        ShellRunner.killTree = ShellRunner.killProcessTree;
      });

      test('stops a process that keeps running after the fatal line', () async {
        final done = await ShellRunner.startCaptured(
          Platform.isWindows
              // A cmd builtin loop: a child process would keep the pipes
              // open after the fake kill, which only stops cmd.
              ? 'echo ERROR: Server connection failed 1>&2 & for /L %i in (1,1,100000000) do rem'
              : 'echo "ERROR: Server connection failed" >&2; exec sleep 10',
          fatalStderr: 'Server connection failed',
        );
        final result = await done.timeout(const Duration(seconds: 8));
        expect(killed, hasLength(1));
        expect(result.exitCode, isNot(0));
        expect(result.stderr, contains('Server connection failed'));
      });

      test('leaves a process alone that exits by itself', () async {
        final done = await ShellRunner.startCaptured(
          Platform.isWindows
              ? 'echo ERROR: Server connection failed 1>&2 & exit /b 1'
              : 'echo "ERROR: Server connection failed" >&2; exit 1',
          fatalStderr: 'Server connection failed',
        );
        final result = await done.timeout(const Duration(seconds: 8));
        await Future<void>.delayed(const Duration(milliseconds: 400));
        expect(result.exitCode, 1);
        expect(killed, isEmpty);
      });
    });
  });

  // Runs real processes: a windowless scrcpy is stopped this way so its
  // recording is finished, and only consoles this app started may get it.
  group('sendCtrlBreak', () {
    Future<int> childPid(String marker) async {
      for (var i = 0; i < 40; i++) {
        final r = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          "(Get-CimInstance Win32_Process | Where-Object { \$_.CommandLine -like '*$marker*' -and \$_.Name -eq 'waitfor.exe' }).ProcessId",
        ]);
        final pid = int.tryParse(
          '${r.stdout}'.trim().split(RegExp(r'\s+')).first,
        );
        if (pid != null) return pid;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      throw StateError('no child for $marker');
    }

    test('stops a child running in a console from startCaptured', () async {
      final done = await ShellRunner.startCaptured(
        'waitfor /t 61 ScrcpyGuiTest61',
      );
      final pid = await childPid('ScrcpyGuiTest61');
      expect(await ShellRunner.sendCtrlBreak(pid), isTrue);
      await done.timeout(const Duration(seconds: 10));
    });

    test('allows children of the target in the console', () async {
      // scrcpy keeps an adb child in its console; here the target is the
      // inner cmd and waitfor is its child.
      final done = await ShellRunner.startCaptured(
        'cmd /c waitfor /t 63 ScrcpyGuiTest63',
      );
      final child = await childPid('ScrcpyGuiTest63');
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        '(Get-CimInstance Win32_Process -Filter "ProcessId=$child").ParentProcessId',
      ]);
      final target = int.parse('${r.stdout}'.trim());
      expect(await ShellRunner.sendCtrlBreak(target), isTrue);
      await done.timeout(const Duration(seconds: 10));
    });

    test('leaves a console it did not start alone', () async {
      final shell = await Process.start('cmd', [
        '/c',
        'waitfor /t 62 ScrcpyGuiTest62',
      ]);
      final pid = await childPid('ScrcpyGuiTest62');
      expect(await ShellRunner.sendCtrlBreak(pid), isFalse);
      await Process.run('taskkill', ['/F', '/T', '/PID', '${shell.pid}']);
    });
  }, skip: !Platform.isWindows);
}
