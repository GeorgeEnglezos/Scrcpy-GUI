import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/services/adb_service.dart';

void main() {
  group('AdbService.checkAdb', () {
    // The wizard runs this on open. Without the debugSkipProcessChecks guard
    // every widget test that pumps the wizard would spawn a real adb process,
    // which fake async cannot complete.
    test('reports a working adb without spawning a process in tests', () async {
      AdbService.debugSkipProcessChecks = true;
      addTearDown(() => AdbService.debugSkipProcessChecks = false);

      final status = await AdbService.checkAdb();

      expect(status.reachable, isTrue);
      expect(status.deviceCount, 0);
    });
  });

  group('AdbService.applySerial', () {
    test('adds no serial when the command already picks a device', () {
      for (final flag in [
        '--select-usb',
        '--select-tcpip',
        '--tcpip=192.168.1.5',
        '-d',
        '-e',
      ]) {
        expect(AdbService.applySerial('scrcpy $flag', 'ABC123'), 'scrcpy $flag');
      }
      expect(
        AdbService.applySerial('scrcpy --tcpip', 'ABC123'),
        'scrcpy --tcpip --serial=ABC123',
      );
    });

    test('appends the serial when the command has none', () {
      expect(
        AdbService.applySerial('scrcpy --turn-screen-off', 'ABC123'),
        'scrcpy --turn-screen-off --serial=ABC123',
      );
    });

    test('replaces a baked-in serial with the current device', () {
      final result =
          AdbService.applySerial('scrcpy --serial=OLD --window-title=X', 'NEW');

      expect(result, contains('--serial=NEW'));
      expect(result, isNot(contains('OLD')));
      // Exactly one --serial, never both the old and the new.
      expect('--serial='.allMatches(result).length, 1);
      expect(result, contains('--window-title=X'));
    });

    test('drops the serial when none is selected, so scrcpy auto-selects', () {
      // A single connected device needs no -s; a stored serial must not linger.
      expect(
        AdbService.applySerial('scrcpy --serial=OLD --window-title=X', null),
        'scrcpy --window-title=X',
      );
      expect(
        AdbService.applySerial('scrcpy --window-title=X', ''),
        'scrcpy --window-title=X',
      );
    });
  });

  group('AdbService.hasDeviceSelector', () {
    test('ignores a selector inside a quoted window title', () {
      expect(
        AdbService.hasDeviceSelector('scrcpy --window-title="a --select-usb b"'),
        isFalse,
      );
      expect(
        AdbService.hasDeviceSelector('scrcpy --window-title="x" -d'),
        isTrue,
      );
    });

    test('a flag that only starts like a short form is not a selector', () {
      expect(AdbService.hasDeviceSelector('scrcpy --display-id=2'), isFalse);
    });
  });

  group('AdbService.hasScrcpyIn', () {
    test('is false for an empty folder, true once the executable exists',
        () async {
      final dir = Directory.systemTemp.createTempSync('adb_service_test');
      addTearDown(() => dir.deleteSync(recursive: true));

      expect(await AdbService.hasScrcpyIn(dir.path), isFalse);

      final exeName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
      File(p.join(dir.path, exeName)).createSync();

      expect(await AdbService.hasScrcpyIn(dir.path), isTrue);
    });
  });

  // A running process keeps the PATH it inherited at launch. WinGet installs
  // scrcpy into a directory stamped with the version number and rewrites PATH
  // to match, so an app that was already open both misses the new entry and
  // keeps a stale one pointing at the previous version's deleted folder. PATH
  // therefore cannot confirm an install the user just performed, and we look
  // on disk instead.
  group('AdbService.findScrcpyDirectory', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('winget_packages'));
    tearDown(() => root.deleteSync(recursive: true));

    String exeName() => Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';

    Directory makePackage(String versionFolder) {
      final dir = Directory(p.join(
        root.path,
        'Genymobile.scrcpy_Microsoft.Winget.Source_8wekyb3d8bbwe',
        versionFolder,
      ));
      dir.createSync(recursive: true);
      return dir;
    }

    test('finds scrcpy in a winget package folder', () async {
      final versionDir = makePackage('scrcpy-win64-v4.1');
      File(p.join(versionDir.path, exeName())).createSync();

      expect(
        await AdbService.findScrcpyDirectory(wingetPackagesRoot: root.path),
        versionDir.path,
      );
    });

    test('returns null when no package folder holds the executable', () async {
      makePackage('scrcpy-win64-v4.1');

      expect(
        await AdbService.findScrcpyDirectory(wingetPackagesRoot: root.path),
        isNull,
      );
    });

    test('returns null when the packages root does not exist', () async {
      expect(
        await AdbService.findScrcpyDirectory(
          wingetPackagesRoot: p.join(root.path, 'nope'),
        ),
        isNull,
      );
    });

    test('ignores unrelated packages', () async {
      final other = Directory(p.join(root.path, 'SomeoneElse.tool', 'bin'))
        ..createSync(recursive: true);
      File(p.join(other.path, exeName())).createSync();

      expect(
        await AdbService.findScrcpyDirectory(wingetPackagesRoot: root.path),
        isNull,
      );
    });
  });

  group('AdbService.scrcpyAvailable', () {
    tearDown(() => AdbService.debugScrcpyOnPath = null);

    // scrcpyExecutable always uses a configured folder, so scrcpy on PATH
    // cannot rescue a folder that a WinGet upgrade deleted.
    test('checks only the configured folder, even when PATH has scrcpy',
        () async {
      AdbService.debugScrcpyOnPath = true;
      final dir = Directory.systemTemp.createTempSync('adb_service_test');
      addTearDown(() => dir.deleteSync(recursive: true));

      expect(await AdbService.scrcpyAvailable(dir.path), isFalse);

      File(p.join(dir.path, Platform.isWindows ? 'scrcpy.exe' : 'scrcpy'))
          .createSync();
      expect(await AdbService.scrcpyAvailable(dir.path), isTrue);
    });

    test('falls back to PATH when no folder is configured', () async {
      AdbService.debugScrcpyOnPath = false;
      expect(await AdbService.scrcpyAvailable(''), isFalse);
      AdbService.debugScrcpyOnPath = true;
      expect(await AdbService.scrcpyAvailable(''), isTrue);
    });
  });

  group('AdbService.parseDevices', () {
    // Real `adb devices -l` output: space padded, not tab separated.
    const output = '''
List of devices attached
28ff090                unauthorized usb:1-1 transport_id:3
192.168.1.20:5555      device product:panther model:Pixel_7 device:panther transport_id:4
emulator-5554          offline transport_id:5

''';

    test('reads serial, state and model', () {
      final devices = AdbService.parseDevices(output);

      expect(devices.map((d) => d.serial),
          ['28ff090', '192.168.1.20:5555', 'emulator-5554']);
      expect(devices.map((d) => d.state),
          ['unauthorized', 'device', 'offline']);
      expect(devices[0].model, isNull);
      expect(devices[1].model, 'Pixel 7');
    });

    test('ignores daemon start-up lines and blank output', () {
      expect(
        AdbService.parseDevices(
          '* daemon not running; starting now at tcp:5037\n'
          '* daemon started successfully\n'
          'List of devices attached\n',
        ),
        isEmpty,
      );
      expect(AdbService.parseDevices(''), isEmpty);
    });

    test('only a device in state "device" is ready', () {
      final devices = AdbService.parseDevices(output);

      expect(devices.map((d) => d.isReady), [false, true, false]);
      expect(devices[0].blockedReason,
          'Accept the USB debugging prompt on your phone');
      expect(devices[1].blockedReason, isNull);
      expect(devices[2].blockedReason, 'Device is offline');
    });

    test('labels show the model when known and flag unusable states', () {
      final devices = AdbService.parseDevices(output);

      expect(devices[0].label, '28ff090 (unauthorized)');
      expect(devices[1].label, 'Pixel 7 (192.168.1.20:5555)');
      expect(devices[2].label, 'emulator-5554 (offline)');
    });
  });
}
