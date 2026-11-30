import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/advanced_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/audio_commands_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/camera_commands_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/common_commands_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/display_window_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/input_control_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/network_connection_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/otg_mode_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/recording_commands_panel.dart';
import 'package:scrcpy_gui_prod/pages/home_panels/virtual_display_commands_panel.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';
import 'package:scrcpy_gui_prod/widgets/panel_options.dart';

import '../../helpers/themed_app.dart';

/// Every bool on and every text field filled, so each option has a value.
ScrcpyCommand everythingSet() {
  final json = ScrcpyCommand.empty().toJson().map(
    (key, value) => MapEntry(key, switch (value) {
      bool() => true,
      String() => '1',
      _ => value,
    }),
  );
  return ScrcpyCommand.fromJson(json);
}

/// The scrcpy flags an option names, without the plain-text ids such as
/// `(extra parameters)`.
Iterable<String> flagsOf(PanelOption option) =>
    option.flag.split(' / ').where((f) => f.startsWith('--'));

bool hasFlag(String cli, String flag) =>
    RegExp('${RegExp.escape(flag)}(?=[= ]|\$)').hasMatch(cli);

// Hiding an option clears it through its onClear. For every panel: with all
// options set, clearing each one must leave nothing in use and none of the
// panel's flags in the command, so a wrong flag or a clear that resets the
// wrong field fails here.
void main() {
  final panels = <String, Widget>{
    'audio': const AudioCommandsPanel(),
    'common': const CommonCommandsPanel(),
    'camera': const CameraCommandsPanel(),
    'input': const InputControlPanel(),
    'display': const DisplayWindowPanel(),
    'network': const NetworkConnectionPanel(),
    'virtual': const VirtualDisplayCommandsPanel(),
    'recording': const RecordingCommandsPanel(),
    'advanced': const AdvancedPanel(),
    'otg': const OtgModePanel(),
  };

  tearDown(() => DeviceManagerService.devicesInfo.clear());

  for (final MapEntry(key: id, value: panel) in panels.entries) {
    testWidgets('$id: clearing every option removes all its flags', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final notifier = CommandNotifier()..update(everythingSet());
      addTearDown(notifier.dispose);
      const device = 'device-1';
      // Lists the '1' codec pair so the panels keep it instead of clearing
      // a codec the device does not have.
      DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
        deviceId: device,
        audioCodecs: const ['1'],
        videoCodecs: const ['1'],
      );
      final devices = DeviceManagerService(
        listDevices: () async => const [],
        fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
      )..selectedDevice = device;

      await tester.pumpWidget(
        themedApp(
          Scaffold(body: SingleChildScrollView(child: panel)),
          providers: [
            ChangeNotifierProvider<CommandNotifier>.value(value: notifier),
            ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
          ],
        ),
      );
      await tester.pump();

      List<PanelOption> options() =>
          tester.widget<PanelOptionGrid>(find.byType(PanelOptionGrid)).options;

      expect(
        [
          for (final o in options())
            if (!o.inUse) o.flag,
        ],
        isEmpty,
        reason: 'every option should be in use with everything set',
      );

      for (final o in options()) {
        o.onClear?.call();
      }
      await tester.pump();

      final cli = notifier.current.toCliString();
      expect(
        [
          for (final o in options())
            if (o.inUse) o.flag,
        ],
        isEmpty,
        reason: 'still in use after its clear',
      );
      expect(
        [
          for (final o in options())
            for (final f in flagsOf(o))
              if (hasFlag(cli, f)) f,
        ],
        isEmpty,
        reason: 'flag left in: $cli',
      );

      // Let timers the fields started run out before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 10));
    });
  }
}
