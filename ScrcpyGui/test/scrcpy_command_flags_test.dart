import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';

void main() {
  // Spellings from scrcpy 5.0.1 --help and Official-docs; the command string
  // is what scrcpy parses, so a typo here breaks the run.
  final emitted = <String, (ScrcpyCommand, String)>{
    'show touches': (const ScrcpyCommand(showTouches: true), '--show-touches'),
    'no power on': (const ScrcpyCommand(noPowerOn: true), '--no-power-on'),
    'screen off timeout': (
      const ScrcpyCommand(screenOffTimeout: '300'),
      '--screen-off-timeout=300',
    ),
    'angle': (const ScrcpyCommand(angle: '23'), '--angle=23'),
    'no video': (const ScrcpyCommand(noVideo: true), '--no-video'),
    'video codec options': (
      const ScrcpyCommand(videoCodecOptions: 'profile=1'),
      '--video-codec-options=profile=1',
    ),
    'audio output buffer': (
      const ScrcpyCommand(audioOutputBuffer: '5'),
      '--audio-output-buffer=5',
    ),
    'no audio playback': (
      const ScrcpyCommand(noAudioPlayback: true),
      '--no-audio-playback',
    ),
    'require audio': (
      const ScrcpyCommand(requireAudio: true),
      '--require-audio',
    ),
    'camera torch': (
      const ScrcpyCommand(useCamera: true, cameraTorch: true),
      '--video-source=camera --camera-torch',
    ),
    'camera zoom': (
      const ScrcpyCommand(useCamera: true, cameraZoom: '1.5'),
      '--video-source=camera --camera-zoom=1.5',
    ),
    'gamepad': (const ScrcpyCommand(gamepadMode: 'uhid'), '--gamepad=uhid'),
    'push target': (
      const ScrcpyCommand(pushTarget: '/sdcard/Movies/'),
      '--push-target=/sdcard/Movies/',
    ),
    // The command runs through a shell, so a space must not split the path.
    'push target with a space': (
      const ScrcpyCommand(pushTarget: '/sdcard/My Files/'),
      '--push-target="/sdcard/My Files/"',
    ),
    'no clipboard autosync': (
      const ScrcpyCommand(noClipboardAutosync: true),
      '--no-clipboard-autosync',
    ),
    'orientation': (
      const ScrcpyCommand(orientation: 'flip90'),
      '--orientation=flip90',
    ),
    'background color': (
      const ScrcpyCommand(backgroundColor: '#234567'),
      '--background-color=#234567',
    ),
    'no terminal title': (
      const ScrcpyCommand(noTerminalTitle: true),
      '--no-terminal-title',
    ),
    'no window': (const ScrcpyCommand(noWindow: true), '--no-window'),
    'no playback': (const ScrcpyCommand(noPlayback: true), '--no-playback'),
    'no video playback': (
      const ScrcpyCommand(noVideoPlayback: true),
      '--no-video-playback',
    ),
    'select usb': (const ScrcpyCommand(selectUsb: true), '--select-usb'),
    'port range': (
      const ScrcpyCommand(port: '27183:27199'),
      '--port=27183:27199',
    ),
    'kill adb on close': (
      const ScrcpyCommand(killAdbOnClose: true),
      '--kill-adb-on-close',
    ),
    'no mipmaps': (const ScrcpyCommand(noMipmaps: true), '--no-mipmaps'),
    'ignore video encoder constraints': (
      const ScrcpyCommand(ignoreVideoEncoderConstraints: true),
      '--ignore-video-encoder-constraints',
    ),
    'display ime policy on a new display': (
      const ScrcpyCommand(newDisplay: true, displayImePolicy: 'local'),
      '--new-display --display-ime-policy=local',
    ),
    'display ime policy on a display id': (
      const ScrcpyCommand(displayId: '1', displayImePolicy: 'hide'),
      '--display-id=1 --display-ime-policy=hide',
    ),
  };

  group('new flags', () {
    emitted.forEach((name, entry) {
      test(name, () => expect(entry.$1.toCliString(), entry.$2));
    });
  });

  group('blocked flags keep their value but are not emitted', () {
    final blocked = <String, ScrcpyCommand>{
      'audio options under No Audio': const ScrcpyCommand(
        noAudio: true,
        audioOutputBuffer: '5',
        requireAudio: true,
        noAudioPlayback: true,
      ),
      'camera options without Use Camera': const ScrcpyCommand(
        cameraTorch: true,
        cameraZoom: '2',
      ),
      'control options under No Control': const ScrcpyCommand(
        noControl: true,
        gamepadMode: 'aoa',
        pushTarget: '/sdcard/',
        noClipboardAutosync: true,
      ),
      'playback options under No Playback': const ScrcpyCommand(
        noPlayback: true,
        noVideoPlayback: true,
        noAudioPlayback: true,
      ),
      'video playback under No Window': const ScrcpyCommand(
        noWindow: true,
        noVideoPlayback: true,
      ),
      'IME policy on the main display': const ScrcpyCommand(
        displayId: '0',
        displayImePolicy: 'local',
      ),
    };
    blocked.forEach((name, cmd) {
      test(name, () {
        final cli = cmd.toCliString();
        for (final flag in [
          '--audio-output-buffer',
          '--require-audio',
          '--no-audio-playback',
          '--camera-torch',
          '--camera-zoom',
          '--gamepad',
          '--push-target',
          '--no-clipboard-autosync',
          '--no-video-playback',
          '--display-ime-policy',
        ]) {
          expect(cli, isNot(contains(flag)));
        }
        // The value survives so it applies again once unblocked.
        expect(ScrcpyCommand.fromJson(cmd.toJson()).toJson(), cmd.toJson());
      });
    });

    test('reasons name the switch that blocks', () {
      expect(
        const ScrcpyCommand(noPlayback: true).noVideoPlaybackBlocked,
        contains('No Playback'),
      );
      expect(
        const ScrcpyCommand(noWindow: true).noVideoPlaybackBlocked,
        contains('No Window'),
      );
      expect(
        const ScrcpyCommand(noAudio: true).noAudioPlaybackBlocked,
        contains('No Audio'),
      );
      expect(const ScrcpyCommand().displayImePolicyBlocked, isNotNull);
      expect(
        const ScrcpyCommand(newDisplay: true).displayImePolicyBlocked,
        isNull,
      );
    });
  });

  test('angle is sent only as a complete number', () {
    expect(const ScrcpyCommand(angle: '-12.5').toCliString(), '--angle=-12.5');
    for (final half in ['-', '12.', 'x-2y0']) {
      expect(ScrcpyCommand(angle: half).toCliString(), isEmpty, reason: half);
    }
  });

  test('a saved command from before these flags loads with them unset', () {
    expect(
      ScrcpyCommand.fromJson(const {
        'fullscreen': true,
        'maxFps': '60',
      }).toCliString(),
      '--fullscreen --max-fps=60',
    );
  });
}
