import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_instance_model.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/instances_panel.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';
import 'package:scrcpy_gui_prod/services/running_instances_service.dart';
import 'package:scrcpy_gui_prod/services/scrcpy_flags.dart';

import '../../helpers/themed_app.dart';

ScrcpyInstance _mirror(int pid, String command) => ScrcpyInstance(
  pid: pid,
  serial: 'A',
  fullCommand: command,
  modes: instanceModes(command),
);

void main() {
  tearDown(DeviceManagerService.devicesInfo.clear);

  late List<ScrcpyInstance> running;
  late List<AdbDevice> adbList;
  late RunningInstancesService service;

  Future<void> pumpPanel(WidgetTester tester, {double width = 900}) async {
    final devices = DeviceManagerService(
      listDevices: () async => adbList,
      fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
    );
    addTearDown(devices.dispose);
    await devices.refreshDevices();
    final notifier = CommandNotifier();
    addTearDown(notifier.dispose);
    service = RunningInstancesService(
      devices: () => adbList,
      lister: () async => List.of(running),
      closer: (_) async {},
      forceCloser: (_) async {},
      pollInterval: const Duration(hours: 1),
    );
    addTearDown(service.dispose);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: width,
              child: InstancesPanel(windowControls: true, service: service),
            ),
          ),
        ),
        providers: [
          ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
          ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
        ],
      ),
    );
    await tester.pump();
  }

  setUp(() {
    running = [];
    adbList = const [AdbDevice(serial: 'A', state: 'device', model: 'Pixel 8')];
  });

  testWidgets('with nothing running it shows how to start a mirror', (
    tester,
  ) async {
    await pumpPanel(tester);
    expect(find.text('No mirrors running'), findsOneWidget);
    expect(find.text('Run current command'), findsOneWidget);
    expect(find.text('Close all'), findsNothing);
  });

  testWidgets('cards show the phone model, count and modes', (tester) async {
    running = [_mirror(1, 'scrcpy -s A --record=a.mp4')];
    await pumpPanel(tester);
    expect(find.text('Pixel 8'), findsOneWidget);
    expect(find.text('1 running'), findsOneWidget);
    expect(find.text('● Recording · a.mp4'), findsOneWidget);
    expect(find.text('Compact'), findsNothing);
  });

  testWidgets('a mirror whose phone was unplugged leaves an alert', (
    tester,
  ) async {
    running = [_mirror(1, 'scrcpy -s A')];
    await pumpPanel(tester);
    running = [];
    adbList = [];
    await service.refresh();
    await tester.pump();
    expect(find.text('Pixel 8 closed on its own'), findsOneWidget);

    await tester.tap(find.text('Dismiss'));
    await tester.pump();
    expect(find.text('Pixel 8 closed on its own'), findsNothing);
  });

  testWidgets('fits a narrow panel without overflow', (tester) async {
    running = [
      _mirror(1, 'scrcpy -s A --record=a.mp4 --new-display=1920x1080'),
      _mirror(2, 'scrcpy -s A -n --video-source=camera'),
    ];
    await pumpPanel(tester, width: 480);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Close all'), findsOneWidget);
  });
}
