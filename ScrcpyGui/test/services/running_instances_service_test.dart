import 'package:flutter_test/flutter_test.dart';

import 'package:scrcpy_gui_prod/models/scrcpy_instance_model.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/running_instances_service.dart';

ScrcpyInstance _mirror(int pid, {String? serial = 'abc', String? title}) =>
    ScrcpyInstance(pid: pid, serial: serial, windowTitle: title);

void main() {
  late List<ScrcpyInstance> running;
  late List<AdbDevice> devices;
  late List<int> closed;
  late List<int> forced;
  late RunningInstancesService service;

  setUp(() {
    running = [_mirror(1)];
    devices = [
      const AdbDevice(serial: 'abc', state: 'device', model: 'Pixel 8'),
    ];
    closed = [];
    forced = [];
    service = RunningInstancesService(
      devices: () => devices,
      lister: () async => List.of(running),
      closer: (pid) async {
        closed.add(pid);
        running.removeWhere((i) => i.pid == pid);
      },
      forceCloser: (pid) async => forced.add(pid),
      pollInterval: const Duration(hours: 1),
    );
  });

  tearDown(() => service.dispose());

  Future<void> started() async {
    service.start();
    await Future<void>.delayed(Duration.zero);
  }

  group('closed on its own', () {
    test('a mirror whose phone was unplugged raises an alert', () async {
      await started();
      running = [];
      devices = [];
      await service.refresh();
      expect(service.exits.single.name, 'Pixel 8');
    });

    test('closing the window yourself keeps the phone, so no alert', () async {
      await started();
      running = [];
      await service.refresh();
      await service.refresh();
      expect(service.exits, isEmpty);
    });

    test('adb noticing the unplug a poll late still raises it', () async {
      await started();
      running = [];
      await service.refresh(); // phone still listed
      devices = [];
      await service.refresh();
      expect(service.exits.single.name, 'Pixel 8');
    });

    test('a mirror closed from the panel raises none', () async {
      await started();
      devices = [];
      await service.close(1);
      expect(closed, [1]);
      expect(service.exits, isEmpty);
    });

    test(
      'a mirror left waiting after an unplug alerts on the 2nd poll',
      () async {
        // --pause-on-exit keeps scrcpy alive, waiting for Enter.
        await started();
        devices = [];
        await service.refresh();
        expect(service.exits, isEmpty);
        await service.refresh();
        expect(service.exits.single.name, 'Pixel 8');
        await service.refresh();
        running = [];
        await service.refresh();
        expect(service.exits, hasLength(1));
      },
    );

    test('nothing is compared across a pause', () async {
      await started();
      service.stop();
      running = [];
      devices = [];
      await started();
      expect(service.exits, isEmpty);
    });
  });

  test('close marks the mirror as closing until it is gone', () async {
    await started();
    final done = service.close(1);
    expect(service.isClosing(1), isTrue);
    await done;
    expect(service.isClosing(1), isFalse);
    expect(service.instances, isEmpty);
  });

  test('closing twice runs one close; force close closes at once', () async {
    await started();
    await Future.wait([service.close(1), service.close(1)]);
    expect(closed, [1]);
    await service.forceClose(1);
    expect(forced, [1]);
  });

  group('displayName', () {
    test('uses the phone model for its serial', () {
      expect(service.displayName(_mirror(1)), 'Pixel 8');
    });

    test('without a serial uses the only connected phone', () {
      expect(service.displayName(_mirror(1, serial: null)), 'Pixel 8');
      devices = [...devices, const AdbDevice(serial: 'x', state: 'device')];
      expect(
        service.displayName(_mirror(1, serial: null, title: 'Mine')),
        'Mine',
      );
    });

    test('falls back to the serial when the phone is unknown', () {
      devices = [];
      expect(service.displayName(_mirror(1)), 'abc');
    });
  });
}
