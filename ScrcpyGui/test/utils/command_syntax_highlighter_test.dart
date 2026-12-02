import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/services/color_theme_service.dart';
import 'package:scrcpy_gui_prod/services/command_notifier.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';
import 'package:scrcpy_gui_prod/utils/command_syntax_highlighter.dart';

const _command = Color(0xFF000001);
const _value = Color(0xFF000002);
const _unknown = Color(0xFF000003);
const _primary = Color(0xFF000004);
// Dark enough that readableOn leaves the panel hues as they are.
const _darkSurface = Color(0xFF000000);

List<(String, Color?)> colorize(
  String command, {
  Color primary = _primary,
  Color surface = _darkSurface,
}) =>
    CommandSyntaxHighlighter.getColorizedSpans(
          command,
          commandColor: _command,
          valueColor: _value,
          unknownFlagColor: _unknown,
          primaryColor: primary,
          surfaceColor: surface,
        )
        .cast<TextSpan>()
        .map((s) => (s.text!.trim(), s.style?.color))
        .toList();

/// Every field switched on, built from toJson so a new field is covered
/// without editing this test. Master switches hide other flags, so a second
/// pass turns them off.
ScrcpyCommand everything({required bool masters}) {
  final json = const ScrcpyCommand().toJson().map(
    (k, v) => MapEntry(k, v is bool ? true : 'x'),
  );
  json
    ..['videoCodecEncoderPair'] = '--video-codec=h264 --video-encoder=enc'
    ..['audioCodecEncoderPair'] = '--audio-codec=opus --audio-encoder=enc'
    ..['extraParameters'] = '';
  if (!masters) {
    json
      ..['noAudio'] = false
      ..['noControl'] = false
      ..['noPlayback'] = false
      ..['noWindow'] = false
      ..['keyboardMode'] = ''
      ..['mouseMode'] = ''
      ..['audioSource'] = '';
  }
  return ScrcpyCommand.fromJson(json);
}

void main() {
  test('every flag the app emits has a panel color', () {
    final notifier = CommandNotifier(appRecordingsDirectory: 'Recordings');
    addTearDown(notifier.dispose);
    final flags = <String>{};
    for (final masters in [true, false]) {
      notifier.update(everything(masters: masters));
      // Serial and shortcut mod need a device and settings, absent here.
      final full = '${notifier.fullCommand} --serial=abc --shortcut-mod=lalt';
      for (final (part, color) in colorize(full)) {
        if (!part.startsWith('--')) continue;
        flags.add(part.split('=').first);
        expect(color, isNot(_unknown), reason: '$part has no panel in the map');
      }
    }
    // Guards against the passes silently emitting almost nothing.
    expect(flags.length, greaterThan(90));
  });

  test('a flag is looked up by its name, not a prefix', () {
    final colors = {
      for (final (part, color) in colorize(
        'scrcpy --record=a.mp4 --record-format=mp4 --camera-id=0 --video-codec-options=x --bogus value',
      ))
        part: color,
    };
    expect(colors['--record=a.mp4'], colors['--record-format=mp4']);
    expect(colors['--video-codec-options=x'], isNot(_unknown));
    // Camera has no hue of its own; it uses the preset primary.
    expect(colors['--camera-id=0'], _primary);
    expect(colors['--bogus'], _unknown);
    expect(colors['value'], _value);
    expect(colors['scrcpy'], _command);
  });

  group('contrast on the built-in presets', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('scrcpy_gui_presets_');
      SettingsService.debugSettingsDirectory = dir.path;
    });
    tearDown(() {
      SettingsService.debugSettingsDirectory = null;
      dir.deleteSync(recursive: true);
    });

    test('every panel color reaches 4.5:1 on light command surfaces', () async {
      final presets = await ColorThemeService.loadPresets();
      final light = presets.where((p) => p.brightness == 'light').toList();
      expect(light, isNotEmpty);
      final command = 'scrcpy ${commandFlagPanels.keys.join(' ')}';
      for (final preset in light) {
        for (final (part, color) in colorize(
          command,
          primary: preset.primary,
          surface: preset.commandSurface,
        ).skip(1)) {
          expect(
            contrastRatio(color!, preset.commandSurface),
            greaterThanOrEqualTo(4.5),
            reason: '$part on ${preset.name}',
          );
        }
      }
    });

    test('dark presets keep the panel hues unchanged', () async {
      final presets = await ColorThemeService.loadPresets();
      final dark = presets.firstWhere((p) => p.brightness == 'dark');
      final plain = colorize('--record=x --otg', primary: dark.primary);
      final onSurface = colorize(
        '--record=x --otg',
        primary: dark.primary,
        surface: dark.commandSurface,
      );
      expect(onSurface, plain);
    });
  });
}
