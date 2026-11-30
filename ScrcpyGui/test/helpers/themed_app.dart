import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:scrcpy_gui_prod/models/app_drawer_settings_model.dart';
import 'package:scrcpy_gui_prod/models/color_preset.dart';
import 'package:scrcpy_gui_prod/services/app_icon_controller.dart';
import 'package:scrcpy_gui_prod/services/color_theme_notifier.dart';

/// A [MaterialApp] showing [home] under the Dark preset's colors, which the
/// app's widgets read through [ColorThemeNotifier]. [providers] are added
/// next to it.
Widget themedApp(
  Widget home, {
  List<SingleChildWidget> providers = const [],
  ThemeData? theme,
  TransitionBuilder? builder,
}) {
  // fromJson with only name/brightness fills every color with defaults.
  final preset = ColorPreset.fromJson({'name': 'Dark', 'brightness': 'dark'});
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ColorThemeNotifier>(
        create: (_) =>
            ColorThemeNotifier(presets: [preset], selectedName: 'Dark'),
      ),
      ...providers,
    ],
    child: MaterialApp(theme: theme, builder: builder, home: home),
  );
}

/// Keeps every mutator off disk: the real [saveSettings] writes
/// app_drawer_settings.json under APPDATA.
class InMemoryController extends AppIconController {
  InMemoryController(List<AppGroup> groups)
    : super(appDrawerSettings: AppDrawerSettings(groups: groups));

  @override
  Future<void> saveSettings() async => notifyListeners();
}
