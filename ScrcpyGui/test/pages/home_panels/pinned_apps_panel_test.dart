import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/app_drawer_settings_model.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/models/settings_model.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/pinned_apps_panel.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/app_icon_controller.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';
import 'package:scrcpy_gui_prod/widgets/app_tile.dart';

import '../../helpers/themed_app.dart';

const _emptyText = 'Pin apps in the App Drawer to launch them here.';

void main() {
  const device = 'device-1';
  late Directory iconDir;

  setUp(() {
    // The panel reads the icon cache; keep it in a temp folder.
    iconDir = Directory.systemTemp.createTempSync('pinned_apps_test');
    SettingsService.debugSetSettings(
      AppSettings.defaultSettings().copyWith(appIconsDirectory: iconDir.path),
    );
  });

  tearDown(() {
    DeviceManagerService.devicesInfo.clear();
    SettingsService.debugSetSettings(null);
    iconDir.deleteSync(recursive: true);
  });

  Future<void> pumpPanel(
    WidgetTester tester, {
    required AppIconController controller,
    String? selected = device,
    DeviceManagerService? devices,
  }) async {
    devices ??= DeviceManagerService(
      listDevices: () async => const [],
      fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
    )..selectedDevice = selected;
    final notifier = CommandNotifier();
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      themedApp(
        const Scaffold(body: SingleChildScrollView(child: PinnedAppsPanel())),
        providers: [
          ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
          ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
          ChangeNotifierProvider<AppIconController>.value(value: controller),
        ],
      ),
    );
    // Cache reads resume only when the test pumps, so let real time pass.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  testWidgets('shows pinned apps on the device, not hidden or absent ones', (
    tester,
  ) async {
    DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
      deviceId: device,
      packages: const ['a', 'b', 'hidden', 'other'],
      packageLabels: const {'a': 'Alpha', 'b': 'b'},
    );
    final controller = AppIconController(
      appDrawerSettings: AppDrawerSettings(
        favorites: const ['b', 'hidden', 'absent', 'a'],
        hiddenApps: const ['hidden'],
      ),
    );
    // Device label is the raw package name, so the controller's label wins.
    controller.labels['b'] = 'Beta';

    await pumpPanel(tester, controller: controller);

    final tiles = tester.widgetList<AppTile>(find.byType(AppTile)).toList();
    expect(tiles.map((t) => t.packageName), ['b', 'a']);
    expect(tiles.map((t) => t.label), ['Beta', 'Alpha']);
    expect(tiles.every((t) => !t.isFavorite), isTrue);
    expect(find.text(_emptyText), findsNothing);
  });

  testWidgets('a part-filled last row starts at the left edge', (
    tester,
  ) async {
    // Seven tiles in an 800 px test window wrap onto a second, shorter row.
    const pins = ['a', 'b', 'c', 'd', 'e', 'f', 'g'];
    DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
      deviceId: device,
      packages: pins,
    );
    final controller = AppIconController(
      appDrawerSettings: AppDrawerSettings(favorites: pins),
    );

    await pumpPanel(tester, controller: controller);

    final corners = find
        .byType(AppTile)
        .evaluate()
        .map((e) => tester.getTopLeft(find.byWidget(e.widget)))
        .toList();
    final lastRow = corners.where((c) => c.dy == corners.last.dy);
    expect(corners.last.dy, greaterThan(corners.first.dy));
    expect(lastRow.map((c) => c.dx).reduce(min), corners.first.dx);
  });

  testWidgets('shows the empty line when nothing pinned is on the device', (
    tester,
  ) async {
    DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
      deviceId: device,
      packages: const ['a'],
    );
    final controller = AppIconController(
      appDrawerSettings: AppDrawerSettings(favorites: const ['absent']),
    );

    await pumpPanel(tester, controller: controller);

    expect(find.byType(AppTile), findsNothing);
    expect(find.text(_emptyText), findsOneWidget);
  });

  testWidgets('shows the empty line with no device selected', (tester) async {
    final controller = AppIconController(
      appDrawerSettings: AppDrawerSettings(favorites: const ['a']),
    );

    await pumpPanel(tester, controller: controller, selected: null);

    expect(find.byType(AppTile), findsNothing);
    expect(find.text(_emptyText), findsOneWidget);
  });

  testWidgets('a tap on an offline device shows why instead of running', (
    tester,
  ) async {
    final controller = AppIconController(
      appDrawerSettings: AppDrawerSettings(favorites: const ['a']),
    );
    final devices = DeviceManagerService(
      listDevices: () async => const [
        AdbDevice(serial: device, state: 'offline'),
      ],
      fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
    );
    await devices.refreshDevices();
    // Refresh drops an offline device's data, so it is set afterwards.
    DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
      deviceId: device,
      packages: const ['a'],
    );
    await pumpPanel(tester, controller: controller, devices: devices);

    await tester.tap(find.byType(AppTile));
    await tester.pump();

    expect(find.text('Device is offline'), findsOneWidget);
  });
}
