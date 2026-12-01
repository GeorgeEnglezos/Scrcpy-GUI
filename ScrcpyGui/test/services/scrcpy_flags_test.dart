import 'package:flutter_test/flutter_test.dart';

import 'package:scrcpy_gui_prod/services/scrcpy_flags.dart';

void main() {
  group('scrcpyOptions', () {
    test('reads --flag=value, --flag value, short values and clusters', () {
      final opts = scrcpyOptions(
        'scrcpy --serial=abc --record out.mp4 -m 1024 -nK',
      );
      expect(opts['--serial'], 'abc');
      expect(opts['--record'], 'out.mp4');
      expect(opts['-m'], '1024');
      expect(opts.containsKey('-n'), isTrue);
      expect(opts.containsKey('-K'), isTrue);
    });

    test('a short switch before another flag takes no value', () {
      final opts = scrcpyOptions('scrcpy -n --no-audio');
      expect(opts['-n'], '');
      expect(opts.containsKey('--no-audio'), isTrue);
    });
  });

  group('instanceModes', () {
    test('finds the recording file in every spelling', () {
      for (final cmd in [
        r'scrcpy --record=C:\Videos\a.mp4',
        'scrcpy --record a.mp4',
        'scrcpy -r a.mp4',
        r'scrcpy --record="C:\My Videos\a.mp4"',
      ]) {
        expect(instanceModes(cmd).recordFile, 'a.mp4', reason: cmd);
      }
      expect(instanceModes('scrcpy').recordFile, isNull);
    });

    test('virtual display keeps only the size, empty for the default', () {
      expect(
        instanceModes('scrcpy --new-display=1920x1080/420').virtualDisplay,
        '1920x1080',
      );
      expect(instanceModes('scrcpy --new-display').virtualDisplay, '');
      expect(instanceModes('scrcpy').virtualDisplay, isNull);
    });

    test('reads camera, view-only, no window, OTG and audio only', () {
      final m = instanceModes(
        'scrcpy --video-source=camera -n --no-window --otg --no-video',
      );
      expect([
        m.camera,
        m.viewOnly,
        m.noWindow,
        m.otg,
        m.audioOnly,
      ], everyElement(isTrue));
      final none = instanceModes('scrcpy -s abc');
      expect([
        none.camera,
        none.viewOnly,
        none.noWindow,
        none.otg,
        none.audioOnly,
      ], everyElement(isFalse));
    });
  });
}
