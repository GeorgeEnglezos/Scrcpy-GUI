import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';

void main() {
  group('ScrcpyCommand.toCliString', () {
    test('empty command produces empty string', () {
      expect(const ScrcpyCommand().toCliString(), '');
    });

    test('one representative flag per group', () {
      // Expected flag spellings taken from Official-docs (video.md, audio.md,
      // recording.md, control.md, connection.md, video.md, otg.md).
      expect(
        const ScrcpyCommand(videoOrientation: '90').toCliString(),
        '--capture-orientation=90',
      );
      expect(
        const ScrcpyCommand(audioBitRate: '128K').toCliString(),
        '--audio-bit-rate=128K',
      );
      expect(
        const ScrcpyCommand(
          recordEnabled: true,
          outputFile: 'clip.mkv',
          recordOrientation: '180',
        ).toCliString(),
        '--record-orientation=180 --record=clip.mkv',
      );
      expect(
        const ScrcpyCommand(keyboardMode: 'uhid').toCliString(),
        '--keyboard=uhid',
      );
      expect(
        const ScrcpyCommand(rotation: '270').toCliString(),
        '--display-orientation=270',
      );
      expect(
        const ScrcpyCommand(
          tcpip: true,
          tcpipAddress: '192.168.1.5:5555',
        ).toCliString(),
        '--tcpip=192.168.1.5:5555',
      );
      expect(
        const ScrcpyCommand(verbosity: 'debug').toCliString(),
        '--verbosity=debug',
      );
      expect(const ScrcpyCommand(otg: true).toCliString(), '--otg');
      expect(
        const ScrcpyCommand(selectedPackage: 'org.videolan.vlc').toCliString(),
        '--start-app=org.videolan.vlc',
      );
    });

    test('boolean flags emit bare switches', () {
      expect(
        const ScrcpyCommand(
          fullscreen: true,
          turnScreenOff: true,
          noAudio: true,
        ).toCliString(),
        '--fullscreen --turn-screen-off --no-audio',
      );
    });

    group('camera', () {
      test('no camera fields → no --video-source', () {
        expect(const ScrcpyCommand().toCliString(), isNot(contains('camera')));
      });

      test('camera fields need Use Camera', () {
        expect(const ScrcpyCommand(cameraFacing: 'back').toCliString(), '');
        expect(
          const ScrcpyCommand(useCamera: true).toCliString(),
          '--video-source=camera',
        );
      });

      test('Use Camera emits --video-source=camera first', () {
        expect(
          const ScrcpyCommand(
            useCamera: true,
            cameraFacing: 'back',
          ).toCliString(),
          '--video-source=camera --camera-facing=back',
        );
        expect(
          const ScrcpyCommand(
            useCamera: true,
            cameraFps: '120',
            cameraHighSpeed: true,
          ).toCliString(),
          '--video-source=camera --camera-fps=120 --camera-high-speed',
        );
      });

      test('multiple camera fields keep documented order', () {
        expect(
          const ScrcpyCommand(
            useCamera: true,
            cameraFacing: 'back',
            cameraAr: '16:9',
            cameraFps: '120',
            cameraHighSpeed: true,
          ).toCliString(),
          '--video-source=camera --camera-facing=back --camera-fps=120 '
          '--camera-ar=16:9 --camera-high-speed',
        );
      });
    });

    group('--new-display forms (virtual-display.md)', () {
      test('bare', () {
        expect(
          const ScrcpyCommand(newDisplay: true).toCliString(),
          '--new-display',
        );
      });

      test('resolution only', () {
        expect(
          const ScrcpyCommand(
            newDisplay: true,
            resolution: '1920x1080',
          ).toCliString(),
          '--new-display=1920x1080',
        );
      });

      test('resolution and dpi', () {
        expect(
          const ScrcpyCommand(
            newDisplay: true,
            resolution: '1920x1080',
            dpi: '420',
          ).toCliString(),
          '--new-display=1920x1080/420',
        );
      });

      test('dpi only', () {
        expect(
          const ScrcpyCommand(newDisplay: true, dpi: '240').toCliString(),
          '--new-display=/240',
        );
      });

      test('resolution/dpi ignored when newDisplay is off', () {
        expect(
          const ScrcpyCommand(
            resolution: '1920x1080',
            dpi: '240',
          ).toCliString(),
          '',
        );
      });

      test('values survive New Display being unticked and come back', () {
        const on = ScrcpyCommand(
          newDisplay: true,
          resolution: '1920x1080',
          dpi: '420',
        );
        final off = on.copyWith(newDisplay: false);
        expect(off.toCliString(), '');
        expect(
          off.copyWith(newDisplay: true).toCliString(),
          '--new-display=1920x1080/420',
        );
      });

      // scrcpy rejects -x without --new-display (cli.c), so it must not leak.
      test('flex display only with newDisplay', () {
        expect(
          const ScrcpyCommand(
            newDisplay: true,
            flexDisplay: true,
          ).toCliString(),
          '--new-display --flex-display',
        );
        expect(const ScrcpyCommand(flexDisplay: true).toCliString(), '');
      });
    });

    // Flag spellings from Official-docs v5.0.1 (video.md, window.md, device.md).
    test('scrcpy v5 flags', () {
      const cmd = ScrcpyCommand(
        hwdec: 'disabled',
        minSizeAlignment: '8',
        renderFit: 'stretched',
        noWindowAspectRatioLock: true,
        keepActive: true,
      );
      final cli = cmd.toCliString().split(' ');
      expect(
        cli,
        containsAll([
          '--hwdec=disabled',
          '--min-size-alignment=8',
          '--render-fit=stretched',
          '--no-window-aspect-ratio-lock',
          '--keep-active',
        ]),
      );
    });

    group('--record', () {
      const dir = 'Recordings';
      String record(ScrcpyCommand c) => c.toCliString(
        recordingsDirectory: dir,
        now: DateTime(2026, 3, 4, 5, 6, 7),
      );

      test('file without format emits no extension', () {
        expect(
          record(
            const ScrcpyCommand(recordEnabled: true, outputFile: 'capture'),
          ),
          '--record=${p.join(dir, 'capture')}',
        );
      });

      test('format appends extension to file', () {
        expect(
          record(
            const ScrcpyCommand(
              recordEnabled: true,
              outputFile: 'capture',
              outputFormat: 'mkv',
            ),
          ),
          '--record-format=mkv --record=${p.join(dir, 'capture.mkv')}',
        );
      });

      test('extension not duplicated when file already has it', () {
        expect(
          record(
            const ScrcpyCommand(
              recordEnabled: true,
              outputFile: 'capture.mkv',
              outputFormat: 'mkv',
            ),
          ),
          '--record-format=mkv --record=${p.join(dir, 'capture.mkv')}',
        );
      });

      test('a known recording extension is replaced by the format', () {
        expect(
          record(
            const ScrcpyCommand(
              recordEnabled: true,
              outputFile: 'clip.mkv',
              outputFormat: 'mp4',
            ),
          ),
          endsWith('--record=${p.join(dir, 'clip.mp4')}'),
        );
      });

      test('an unknown extension is kept and the format appended', () {
        expect(
          record(
            const ScrcpyCommand(
              recordEnabled: true,
              outputFile: 'take.one',
              outputFormat: 'mp4',
            ),
          ),
          endsWith('--record=${p.join(dir, 'take.one.mp4')}'),
        );
      });

      test('an empty name records to the dated default name', () {
        expect(
          record(
            const ScrcpyCommand(recordEnabled: true, outputFormat: 'mp4'),
          ),
          endsWith(
            '--record=${p.join(dir, 'Scrcpy_2026_03_04_05_06_07.mp4')}',
          ),
        );
      });

      test('a path with a folder is used as typed', () {
        final typed = p.join('elsewhere', 'clip.mkv');
        expect(
          record(ScrcpyCommand(recordEnabled: true, outputFile: typed)),
          '--record=$typed',
        );
      });

      // The command runs through a shell, so a folder with a space must stay
      // one argument.
      test('a path with a space is quoted', () {
        expect(
          record(
            const ScrcpyCommand(recordEnabled: true, outputFile: 'my clip.mkv'),
          ),
          '--record="${p.join(dir, 'my clip.mkv')}"',
        );
      });

      // Windows "Copy as path" wraps the path in quotes, as in
      // "C:\My Videos\clip.mp4"; p.join keeps the test host-independent.
      test('quotes around a pasted path are dropped', () {
        final typed = p.join('My Videos', 'clip.mp4');
        expect(
          record(
            ScrcpyCommand(
              recordEnabled: true,
              outputFile: '"$typed"',
              outputFormat: 'mp4',
            ),
          ),
          '--record-format=mp4 --record="$typed"',
        );
      });

      test('nothing is recorded while Enable Recording is off', () {
        expect(
          record(
            const ScrcpyCommand(outputFile: 'clip.mkv', outputFormat: 'mkv'),
          ),
          '',
        );
      });
    });

    group('typed values', () {
      test('complete window positions and bit rates are emitted', () {
        expect(
          const ScrcpyCommand(
            windowX: '-40',
            windowY: '20',
            videoBitRate: '8M',
            audioBitRate: '128k',
          ).toCliString().split(' '),
          containsAll([
            '--window-x=-40',
            '--window-y=20',
            '--video-bit-rate=8M',
            '--audio-bit-rate=128k',
          ]),
        );
      });
    });

    group('--tcpip (connection.md)', () {
      test('bare when no address is given', () {
        expect(const ScrcpyCommand(tcpip: true).toCliString(), '--tcpip');
      });

      test('address only applies with Connect over TCP/IP', () {
        expect(
          const ScrcpyCommand(tcpipAddress: '192.168.1.1').toCliString(),
          '',
        );
      });
    });
  });

  group('ScrcpyCommand JSON round-trip', () {
    test('fully-populated command survives toJson → fromJson', () {
      // Every field set to a non-default value; a field missed in toJson,
      // fromJson, or the constructor defaults fails this test.
      const original = ScrcpyCommand(
        fullscreen: true,
        turnScreenOff: true,
        windowTitle: 'My Device',
        crop: '1224:1440:0:0',
        extraParameters: '--foo',
        videoOrientation: '90',
        videoCodecEncoderPair: '--video-codec=h265',
        stayAwake: true,
        windowBorderless: true,
        windowAlwaysOnTop: true,
        disableScreensaver: true,
        videoBitRate: '8M',
        maxFps: '60',
        maxSize: '1920',
        selectedPackage: 'org.videolan.vlc',
        printFps: true,
        timeLimit: '30',
        powerOffOnClose: true,
        audioBitRate: '128K',
        audioBuffer: '80',
        audioDup: true,
        noAudio: true,
        audioCodecOptions: 'flac-delay=50',
        audioCodecEncoderPair: '--audio-codec=opus',
        audioSource: 'playback',
        recordEnabled: true,
        outputFormat: 'mkv',
        outputFile: 'capture',
        recordOrientation: '180',
        newDisplay: true,
        resolution: '1920x1080',
        noVdDestroyContent: true,
        noVdSystemDecorations: true,
        flexDisplay: true,
        dpi: '420',
        useCamera: true,
        cameraId: '0',
        cameraSize: '1920x1080',
        cameraFacing: 'back',
        cameraFps: '120',
        cameraAr: '16:9',
        cameraHighSpeed: true,
        noControl: true,
        noMouseHover: true,
        legacyPaste: true,
        noKeyRepeat: true,
        rawKeyEvents: true,
        preferText: true,
        mouseBind: 'bhsn',
        keyboardMode: 'uhid',
        mouseMode: 'uhid',
        windowX: '100',
        windowY: '200',
        windowWidth: '800',
        windowHeight: '600',
        rotation: '270',
        displayId: '1',
        displayBuffer: '50',
        renderDriver: 'opengl',
        forceAdbForward: true,
        hwdec: 'd3d11va',
        minSizeAlignment: '16',
        renderFit: 'unscaled',
        noWindowAspectRatioLock: true,
        keepActive: true,
        tcpip: true,
        tcpipAddress: '5555',
        selectTcpip: true,
        tunnelHost: '192.168.1.2',
        tunnelPort: '5556',
        verbosity: 'debug',
        noCleanup: true,
        noDownsizeOnError: true,
        v4l2Sink: '/dev/video2',
        v4l2Buffer: '300',
        otg: true,
      );

      final restored = ScrcpyCommand.fromJson(original.toJson());
      expect(restored.toJson(), original.toJson());
      expect(restored.toCliString(), original.toCliString());
    });

    test('empty JSON restores all defaults', () {
      final restored = ScrcpyCommand.fromJson(const {});
      expect(restored.toJson(), const ScrcpyCommand().toJson());
    });

    // Files saved before these switches existed have no key for them; the
    // switch must come back on exactly when the old file was using it.
    test('switches missing from old JSON follow the old values', () {
      final old = ScrcpyCommand.fromJson(const {
        'outputFile': r'C:\Users\me\Recordings/Scrcpy_2025',
        'cameraFacing': 'back',
        'tcpipPort': '192.168.1.1',
      });
      expect(old.recordEnabled, isTrue);
      expect(old.useCamera, isTrue);
      expect(old.tcpip, isTrue);
      expect(old.tcpipAddress, '192.168.1.1');

      final blank = ScrcpyCommand.fromJson(const {});
      expect([
        blank.recordEnabled,
        blank.useCamera,
        blank.tcpip,
      ], everyElement(isFalse));
    });

    test('a saved switch wins over the derived default', () {
      final off = ScrcpyCommand.fromJson(const {
        'recordEnabled': false,
        'outputFile': 'clip',
        'useCamera': false,
        'cameraFacing': 'back',
        'tcpip': false,
        'tcpipPort': '192.168.1.1',
      });
      expect([
        off.recordEnabled,
        off.useCamera,
        off.tcpip,
      ], everyElement(isFalse));
    });
  });

  // A dependent option stays in state while its requirement is unmet, so the
  // user does not lose it mid-edit, but it never reaches the command.
  group('options with an unmet requirement are left out', () {
    final unmet = <String, ScrcpyCommand>{
      'vd flags without new display': const ScrcpyCommand(
        noVdDestroyContent: true,
        noVdSystemDecorations: true,
        flexDisplay: true,
      ),
      'record options without Enable Recording': const ScrcpyCommand(
        outputFile: 'clip',
        outputFormat: 'mp4',
        recordOrientation: '90',
      ),
      'audio options with no audio': const ScrcpyCommand(
        noAudio: true,
        audioBitRate: '64K',
        audioBuffer: '200',
        audioSource: 'mic',
        audioCodecEncoderPair: '--audio-codec=aac',
        audioCodecOptions: 'flac-compression-level=8',
      ),
      'input options with no control': const ScrcpyCommand(
        noControl: true,
        keyboardMode: 'uhid',
        mouseMode: 'uhid',
        legacyPaste: true,
        mouseBind: 'bhsn',
      ),
      'camera options without Use Camera': const ScrcpyCommand(
        cameraId: '0',
        cameraFps: '60',
        cameraHighSpeed: true,
      ),
      'keyboard options in a half-typed mode': const ScrcpyCommand(
        keyboardMode: 's',
        preferText: true,
        rawKeyEvents: true,
        noKeyRepeat: true,
      ),
      'keyboard options with no control': const ScrcpyCommand(
        noControl: true,
        preferText: true,
      ),
      'no mouse hover with uhid': const ScrcpyCommand(
        mouseMode: 'uhid',
        noMouseHover: true,
      ),
      'high speed without camera fps': const ScrcpyCommand(
        useCamera: true,
        cameraHighSpeed: true,
      ),
      'audio dup with mic': const ScrcpyCommand(
        audioSource: 'mic',
        audioDup: true,
      ),
      'audio dup with no audio': const ScrcpyCommand(
        noAudio: true,
        audioDup: true,
      ),
      'v4l2 buffer without sink': const ScrcpyCommand(v4l2Buffer: '50'),
      // --orientation sets both, so the separate values would be overridden.
      'display and record orientation with Orientation': const ScrcpyCommand(
        orientation: '90',
        rotation: '180',
        recordEnabled: true,
        outputFile: 'clip.mp4',
        recordOrientation: '270',
      ),
      // Half-typed values scrcpy would reject.
      'window position with only a minus': const ScrcpyCommand(
        windowX: '-',
        windowY: '-',
      ),
      'bit rates with only a suffix': const ScrcpyCommand(
        videoBitRate: 'M',
        audioBitRate: 'k',
      ),
    };
    final base = <String, String>{
      'audio options with no audio': '--no-audio',
      'input options with no control': '--no-control',
      'high speed without camera fps': '--video-source=camera',
      'keyboard options in a half-typed mode': '--keyboard=s',
      'keyboard options with no control': '--no-control',
      'no mouse hover with uhid': '--mouse=uhid',
      'audio dup with mic': '--audio-source=mic',
      'audio dup with no audio': '--no-audio',
      'display and record orientation with Orientation':
          '--record=clip.mp4 --orientation=90',
    };
    unmet.forEach((name, cmd) {
      test(name, () => expect(cmd.toCliString(), base[name] ?? ''));
    });

    test('the value comes back once the requirement is met', () {
      const typing = ScrcpyCommand(keyboardMode: 's', preferText: true);
      expect(
        typing.copyWith(keyboardMode: 'sdk').toCliString(),
        '--keyboard=sdk --prefer-text',
      );
    });
  });

  // The reason is what the greyed-out option's tooltip shows first, so each
  // branch must name the option that unblocks it.
  group('blocked reasons', () {
    final cases = <String, (String?, String)>{
      'vd options without new display': (
        const ScrcpyCommand().virtualDisplayOptionsBlocked,
        'New Display',
      ),
      'recording options without Enable Recording': (
        const ScrcpyCommand(outputFile: 'clip').recordingOptionsBlocked,
        'Enable Recording',
      ),
      'audio options with no audio': (
        const ScrcpyCommand(noAudio: true).audioOptionsBlocked,
        'No Audio is on',
      ),
      'input options with no control': (
        const ScrcpyCommand(noControl: true).controlOptionsBlocked,
        'No Control is on',
      ),
      'camera options without Use Camera': (
        const ScrcpyCommand(cameraFacing: 'back').cameraOptionsBlocked,
        'Needs Use Camera',
      ),
      'tcpip address without Connect over TCP/IP': (
        const ScrcpyCommand().tcpipAddressBlocked,
        'Connect over TCP/IP',
      ),
      'keyboard options with no control': (
        const ScrcpyCommand(noControl: true).keyboardSdkOptionsBlocked,
        'No Control',
      ),
      'keyboard options with uhid': (
        const ScrcpyCommand(keyboardMode: 'uhid').keyboardSdkOptionsBlocked,
        'Keyboard Mode sdk',
      ),
      'mouse hover with no control': (
        const ScrcpyCommand(noControl: true).mouseSdkOptionsBlocked,
        'No Control',
      ),
      'mouse hover with uhid': (
        const ScrcpyCommand(mouseMode: 'uhid').mouseSdkOptionsBlocked,
        'Mouse Mode sdk',
      ),
      'high speed without fps': (
        const ScrcpyCommand(useCamera: true).cameraHighSpeedBlocked,
        'Camera FPS',
      ),
      'audio dup with no audio': (
        const ScrcpyCommand(noAudio: true).audioDupBlocked,
        'No Audio',
      ),
      'audio dup with mic': (
        const ScrcpyCommand(audioSource: 'mic').audioDupBlocked,
        'Audio Source playback',
      ),
      'v4l2 buffer without sink': (
        const ScrcpyCommand().v4l2BufferBlocked,
        'V4L2 Sink',
      ),
      'display orientation with Orientation': (
        const ScrcpyCommand(orientation: '90').separateOrientationBlocked,
        'Orientation is set',
      ),
      'record orientation with Orientation': (
        const ScrcpyCommand(
          recordEnabled: true,
          orientation: '90',
        ).recordOrientationBlocked,
        'Orientation is set',
      ),
    };
    cases.forEach((name, entry) {
      test(name, () => expect(entry.$1, contains(entry.$2)));
    });

    test('no reason once the requirement is met', () {
      const cmd = ScrcpyCommand(
        newDisplay: true,
        recordEnabled: true,
        keyboardMode: 'sdk',
        useCamera: true,
        cameraFps: '60',
        tcpip: true,
        audioSource: 'playback',
        v4l2Sink: '/dev/video2',
      );
      expect([
        cmd.virtualDisplayOptionsBlocked,
        cmd.recordingOptionsBlocked,
        cmd.audioOptionsBlocked,
        cmd.controlOptionsBlocked,
        cmd.cameraOptionsBlocked,
        cmd.tcpipAddressBlocked,
        cmd.keyboardSdkOptionsBlocked,
        cmd.mouseSdkOptionsBlocked,
        cmd.cameraHighSpeedBlocked,
        cmd.audioDupBlocked,
        cmd.v4l2BufferBlocked,
        cmd.separateOrientationBlocked,
        cmd.recordOrientationBlocked,
      ], everyElement(isNull));
    });
  });
}
