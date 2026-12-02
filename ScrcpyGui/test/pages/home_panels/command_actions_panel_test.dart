import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/command_actions_panel.dart';
import 'package:scrcpy_gui_prod/services/adb_service.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/command_rules.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';

import '../../helpers/themed_app.dart';

void main() {
  tearDown(DeviceManagerService.devicesInfo.clear);

  // Buttons are checked through onPressed, never tapped: Run and BAT would
  // start real scrcpy or write a file.
  VoidCallback? onPressedOf(WidgetTester tester, IconData icon) => tester
      .widget<IconButton>(find.widgetWithIcon(IconButton, icon))
      .onPressed;

  testWidgets('conflicts block Run, Save and BAT until they are fixed', (
    tester,
  ) async {
    // A ready device, so only the conflict can block Run.
    final devices = DeviceManagerService(
      listDevices: () async => const [AdbDevice(serial: 'A', state: 'device')],
      fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
    );
    addTearDown(devices.dispose);
    await devices.refreshDevices();
    final notifier = CommandNotifier();
    addTearDown(notifier.dispose);
    const conflicting = ScrcpyCommand(keepActive: true, noControl: true);
    final message = commandConflicts(conflicting).single;
    notifier.update(conflicting);

    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: SingleChildScrollView(
            child: CommandActionsPanel(onFavorite: () {}),
          ),
        ),
        providers: [
          ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
          ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
        ],
      ),
    );

    expect(find.text(message), findsOneWidget);
    expect(onPressedOf(tester, Icons.play_arrow), isNull);
    expect(onPressedOf(tester, Icons.save), isNull);
    expect(onPressedOf(tester, Icons.download), isNull);

    notifier.update(const ScrcpyCommand(keepActive: true));
    await tester.pump();

    expect(find.text(message), findsNothing);
    expect(onPressedOf(tester, Icons.play_arrow), isNotNull);
    expect(onPressedOf(tester, Icons.save), isNotNull);
    expect(onPressedOf(tester, Icons.download), isNotNull);
  });
}
