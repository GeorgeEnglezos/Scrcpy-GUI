import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';

void main() {
  late List<AdbDevice> listed;
  late List<String> fetched;
  late DeviceManagerService manager;

  setUp(() {
    listed = [];
    fetched = [];
    manager = DeviceManagerService(
      listDevices: () async => listed,
      fetchDeviceInfo: (id) async {
        fetched.add(id);
        return PhoneInfoModel(deviceId: id, packages: ['pkg.$id']);
      },
    );
  });

  tearDown(() {
    manager.dispose();
    DeviceManagerService.devicesInfo.clear();
  });

  test('an unauthorized phone is listed and selected but not queried',
      () async {
    listed = [const AdbDevice(serial: 'A', state: 'unauthorized')];

    await manager.refreshDevices();

    expect(manager.devices.single.serial, 'A');
    expect(manager.selectedDevice, 'A');
    expect(fetched, isEmpty);
    expect(manager.blockedReason('A'),
        'Accept the USB debugging prompt on your phone');
  });

  // Same serial, new state: panels that read data on selection must hear
  // about it even though the selection itself did not change.
  test('accepting the prompt loads the data and re-notifies the selection',
      () async {
    listed = [const AdbDevice(serial: 'A', state: 'unauthorized')];
    await manager.refreshDevices();
    var selectionEvents = 0;
    manager.selectedDeviceNotifier.addListener(() => selectionEvents++);

    listed = [const AdbDevice(serial: 'A', state: 'device')];
    await manager.refreshDevices();

    expect(fetched, ['A']);
    expect(DeviceManagerService.devicesInfo['A']?.packages, ['pkg.A']);
    expect(manager.blockedReason('A'), isNull);
    expect(selectionEvents, greaterThan(0));
  });

  test('prefers a ready device when choosing a selection', () async {
    listed = [
      const AdbDevice(serial: 'A', state: 'offline'),
      const AdbDevice(serial: 'B', state: 'device'),
    ];

    await manager.refreshDevices();

    expect(manager.selectedDevice, 'B');
    expect(fetched, ['B']);
  });

  test('an unchanged list does not query the phone again', () async {
    listed = [const AdbDevice(serial: 'A', state: 'device')];
    await manager.refreshDevices();
    await manager.refreshDevices();

    expect(fetched, ['A']);
  });

  test('reloadDevice queries the phone again, but not a blocked one',
      () async {
    listed = [
      const AdbDevice(serial: 'A', state: 'device'),
      const AdbDevice(serial: 'B', state: 'unauthorized'),
    ];
    await manager.refreshDevices();

    await manager.reloadDevice('A');
    await manager.reloadDevice('B');

    expect(fetched, ['A', 'A']);
  });

  // testWidgets runs on fake time, so the 30 second timeout passes at once.
  testWidgets('a phone that never answers times out and polling goes on',
      (tester) async {
    final hanging = DeviceManagerService(
      listDevices: () async => listed,
      fetchDeviceInfo: (_) => Completer<PhoneInfoModel>().future,
    );
    listed = [const AdbDevice(serial: 'A', state: 'device')];

    final refresh = hanging.refreshDevices();
    await tester.pump(const Duration(seconds: 31));
    await refresh;

    expect(DeviceManagerService.devicesInfo.containsKey('A'), isFalse);
    expect(hanging.selectedDevice, 'A');

    // The guard is released: a changed list is picked up by the next poll.
    listed = [];
    await hanging.refreshDevices();
    expect(hanging.devices, isEmpty);
    hanging.dispose();
  });

  test('a removed device drops its data and the selection moves on',
      () async {
    listed = [
      const AdbDevice(serial: 'A', state: 'device'),
      const AdbDevice(serial: 'B', state: 'device'),
    ];
    await manager.refreshDevices();
    expect(manager.selectedDevice, 'A');

    listed = [const AdbDevice(serial: 'B', state: 'device')];
    await manager.refreshDevices();

    expect(manager.selectedDevice, 'B');
    expect(DeviceManagerService.devicesInfo.containsKey('A'), isFalse);
  });

  group('runBlockedReason', () {
    test('says nothing while devices are still loading', () {
      expect(manager.runBlockedReason(null, 'scrcpy'), isNull);
    });

    test('blocks a run when no device is connected', () async {
      await manager.refreshDevices();

      expect(manager.runBlockedReason(null, 'scrcpy'), 'No device connected');
    });

    test('lets a command that picks its own device run with none listed',
        () async {
      await manager.refreshDevices();

      expect(manager.runBlockedReason(null, 'scrcpy --tcpip=1.2.3.4'), isNull);
      expect(manager.runBlockedReason(null, 'scrcpy -d'), isNull);
    });

    test('falls back to the selected device state', () async {
      listed = [const AdbDevice(serial: 'A', state: 'offline')];
      await manager.refreshDevices();

      expect(manager.runBlockedReason('A', 'scrcpy'), 'Device is offline');
    });
  });
}
