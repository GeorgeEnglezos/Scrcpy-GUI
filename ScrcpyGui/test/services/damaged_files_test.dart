import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/models/commands_model.dart';
import 'package:scrcpy_gui_prod/services/commands_service.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';

/// A damaged file must never stop the app or be silently overwritten: it is
/// kept as `<name>.bak`, defaults are used, and the user is told once.
void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scrcpy_gui_damaged_');
    SettingsService.debugSettingsDirectory = dir.path;
    SettingsService.debugReset();
  });

  tearDown(() {
    SettingsService.debugSettingsDirectory = null;
    SettingsService.debugReset();
    dir.deleteSync(recursive: true);
  });

  File file(String name) => File(p.join(dir.path, name));

  for (final damaged in {
    'truncated': '{"bootTab": "Ho',
    'empty': '',
    'not an object': '[]',
  }.entries) {
    test('loadSettings survives a ${damaged.key} settings file', () async {
      file('scrcpy_gui_settings.json').writeAsStringSync(damaged.value);

      final settings = await SettingsService().loadSettings();

      expect(settings.bootTab, 'Home');
      // An existing install, so the first-run wizard must not reopen.
      expect(settings.setupCompleted, isTrue);
      expect(
        file('scrcpy_gui_settings.json.bak').readAsStringSync(),
        damaged.value,
      );
      final warnings = SettingsService().takeLoadWarnings();
      expect(warnings.single, contains('scrcpy_gui_settings.json.bak'));
      expect(SettingsService().takeLoadWarnings(), isEmpty);
    });
  }

  test('loadAppDrawerSettings survives a truncated file', () async {
    file('app_drawer_settings.json').writeAsStringSync('{"groups": [');

    final drawer = await SettingsService().loadAppDrawerSettings();

    expect(drawer.includeSystemApps, isFalse);
    expect(
      file('app_drawer_settings.json.bak').readAsStringSync(),
      '{"groups": [',
    );
    expect(
      SettingsService().takeLoadWarnings().single,
      contains('app_drawer_settings.json.bak'),
    );
  });

  test('a newer damaged file replaces an older backup', () async {
    file('app_drawer_settings.json.bak').writeAsStringSync('old');
    file('app_drawer_settings.json').writeAsStringSync('new{');

    await SettingsService().loadAppDrawerSettings();

    expect(file('app_drawer_settings.json.bak').readAsStringSync(), 'new{');
  });

  // A directory at the .bak path makes the rename fail on every OS.
  test('a failed backup leaves the damaged original untouched', () async {
    Directory(p.join(dir.path, 'commands.json.bak')).createSync();
    Directory(p.join(dir.path, 'scrcpy_gui_settings.json.bak')).createSync();
    file('commands.json').writeAsStringSync('{"favorites": [');
    file('scrcpy_gui_settings.json').writeAsStringSync('{"bootTab": "Ho');

    final commands = await CommandsService().loadCommands();
    final settings = await SettingsService().loadSettings();

    expect(commands.favorites, CommandsData.defaultFavorites);
    expect(settings.setupCompleted, isTrue);
    expect(file('commands.json').readAsStringSync(), '{"favorites": [');
    expect(
      file('scrcpy_gui_settings.json').readAsStringSync(),
      '{"bootTab": "Ho',
    );
    final warnings = SettingsService().takeLoadWarnings();
    expect(warnings, hasLength(2));
    expect(warnings, everyElement(contains('left untouched')));
    expect(warnings, everyElement(isNot(contains('copy was kept'))));

    // Later saves (a Run, a window move) must not overwrite them either.
    await CommandsService().trackCommandExecution('scrcpy --no-audio');
    await SettingsService().saveSettings(settings);
    expect(file('commands.json').readAsStringSync(), '{"favorites": [');
    expect(
      file('scrcpy_gui_settings.json').readAsStringSync(),
      '{"bootTab": "Ho',
    );
    expect(SettingsService().takeLoadWarnings(), isEmpty);

    // With nowhere to save, changes still last for the session.
    await CommandsService().addToFavorites('scrcpy --turn-screen-off');
    expect(
      (await CommandsService().loadCommands()).favorites,
      contains('scrcpy --turn-screen-off'),
    );
  });

  test('resetting a damaged unbacked file makes saves work again', () async {
    Directory(p.join(dir.path, 'scrcpy_gui_settings.json.bak')).createSync();
    file('scrcpy_gui_settings.json').writeAsStringSync('{"bootTab": "Ho');
    await SettingsService().loadSettings();

    await SettingsService().resetAllSettings();

    expect(
      file('scrcpy_gui_settings.json').readAsStringSync(),
      isNot('{"bootTab": "Ho'),
    );
  });

  test('overlapping saves to one file all succeed, last one wins', () async {
    final target = file('scrcpy_gui_settings.json');

    await Future.wait([
      for (var i = 0; i < 5; i++)
        SettingsService().writeAtomically(target, 'v$i'),
    ]);

    expect(target.readAsStringSync(), 'v4');
  });

  test('missing settings files are not an error', () async {
    await SettingsService().loadSettings();
    await SettingsService().loadAppDrawerSettings();
    await CommandsService().loadCommands();

    expect(SettingsService().takeLoadWarnings(), isEmpty);
  });

  group('CommandsService.loadCommands', () {
    test('keeps a damaged commands.json as .bak and uses defaults', () async {
      file('commands.json').writeAsStringSync('{"favorites": ["scrcpy -');

      final commands = await CommandsService().loadCommands();

      expect(commands.favorites, CommandsData.defaultFavorites);
      expect(
        file('commands.json.bak').readAsStringSync(),
        '{"favorites": ["scrcpy -',
      );
      expect(SettingsService().takeLoadWarnings(), [
        'Your saved commands file was damaged and could not be read. '
            'A copy was kept as commands.json.bak.',
      ]);
    });

    test('reads a valid file untouched', () async {
      file('commands.json').writeAsStringSync(
        CommandsData(favorites: ['scrcpy --no-audio']).toJsonString(),
      );

      final commands = await CommandsService().loadCommands();

      expect(commands.favorites, ['scrcpy --no-audio']);
      expect(file('commands.json.bak').existsSync(), isFalse);
      expect(SettingsService().takeLoadWarnings(), isEmpty);
    });
  });
}
