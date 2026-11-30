import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/models/settings_model.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/package_selector_panel.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';

import '../../helpers/themed_app.dart';

void main() {
  late Directory iconDir;

  setUp(() {
    // The panel reads the icon cache; keep it in a temp folder.
    iconDir = Directory.systemTemp.createTempSync('package_selector_test');
    SettingsService.debugSetSettings(
      AppSettings.defaultSettings().copyWith(appIconsDirectory: iconDir.path),
    );
  });

  tearDown(() {
    DeviceManagerService.devicesInfo.clear();
    SettingsService.debugSetSettings(null);
    iconDir.deleteSync(recursive: true);
  });

  // Cache reads resume only when the test pumps, so let real time pass.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  testWidgets('the field is disabled while the list reloads from the phone', (
    tester,
  ) async {
    Completer<PhoneInfoModel>? reload;
    final devices = DeviceManagerService(
      listDevices: () async => const [AdbDevice(serial: 'A', state: 'device')],
      fetchDeviceInfo: (id) {
        // The first load answers at once; the reload waits for the test.
        if (DeviceManagerService.devicesInfo[id] == null) {
          return Future.value(PhoneInfoModel(deviceId: id, packages: ['p']));
        }
        return (reload = Completer<PhoneInfoModel>()).future;
      },
    );
    addTearDown(devices.dispose);
    await devices.refreshDevices();
    final notifier = CommandNotifier();
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      themedApp(
        const Scaffold(
          body: SingleChildScrollView(child: PackageSelectorPanel()),
        ),
        providers: [
          ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
          ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
        ],
      ),
    );
    await settle(tester);

    bool fieldEnabled() =>
        tester.widget<TextField>(find.byType(TextField)).enabled ?? true;
    expect(fieldEnabled(), isTrue);

    await tester.tap(find.byTooltip('Reload list'));
    await tester.pump();
    expect(reload, isNotNull);
    expect(fieldEnabled(), isFalse);

    reload!.complete(PhoneInfoModel(deviceId: 'A', packages: ['p', 'q']));
    await settle(tester);
    expect(fieldEnabled(), isTrue);
    // Disabling started the search bar's 150 ms close timer. Its hide() must
    // still reach the suggestion overlay after the disabled tooltip came and
    // went (it used to be detached and trip an overlay assertion).
    await tester.pump(const Duration(milliseconds: 200));
  });
}
