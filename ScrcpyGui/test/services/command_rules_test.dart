import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/services/command_rules.dart';

List<String> conflicts(ScrcpyCommand c) =>
    commandConflicts(c, platform: TargetPlatform.windows);

void main() {
  // Each combination was rejected by scrcpy 5.0.1 on a real device; the
  // substring is the part of our message that names the rule.
  final rejected = <String, (ScrcpyCommand, String)>{
    'flex + no control': (
      const ScrcpyCommand(newDisplay: true, flexDisplay: true, noControl: true),
      'Flex Display',
    ),
    'flex + crop': (
      const ScrcpyCommand(
        newDisplay: true,
        flexDisplay: true,
        crop: '500:500:0:0',
      ),
      'Crop',
    ),
    'flex + window width': (
      const ScrcpyCommand(
        newDisplay: true,
        flexDisplay: true,
        windowWidth: '600',
      ),
      'Window Width',
    ),
    'flex + v4l2': (
      const ScrcpyCommand(
        newDisplay: true,
        flexDisplay: true,
        v4l2Sink: '/dev/video2',
      ),
      'Flex Display (Virtual Display) cannot be used with V4L2',
    ),
    'new display + camera': (
      const ScrcpyCommand(newDisplay: true, cameraFacing: 'back'),
      'New Display (Virtual Display) cannot be used with Camera',
    ),
    'new display + display id': (
      const ScrcpyCommand(newDisplay: true, displayId: '2'),
      'Display ID',
    ),
    'display id + camera': (
      const ScrcpyCommand(displayId: '2', cameraFacing: 'back'),
      'Display ID (Display/Window) cannot be used with Camera',
    ),
    'keep active + no control': (
      const ScrcpyCommand(keepActive: true, noControl: true),
      'Keep Active',
    ),
    'turn screen off + no control': (
      const ScrcpyCommand(turnScreenOff: true, noControl: true),
      'Screen Off',
    ),
    'stay awake + no control': (
      const ScrcpyCommand(stayAwake: true, noControl: true),
      'Stay Awake',
    ),
    'power off on close + no control': (
      const ScrcpyCommand(powerOffOnClose: true, noControl: true),
      'Power Off on Close',
    ),
    'start app + no control': (
      const ScrcpyCommand(
        selectedPackage: 'com.android.settings',
        noControl: true,
      ),
      'Start App',
    ),
    'prefer text + camera': (
      const ScrcpyCommand(preferText: true, cameraFacing: 'back'),
      'Prefer Text',
    ),
    'no mouse hover + otg': (
      const ScrcpyCommand(noMouseHover: true, otg: true),
      'No Mouse Hover',
    ),
    'audio dup + camera with auto source': (
      const ScrcpyCommand(audioDup: true, cameraFacing: 'back'),
      'Audio Duplication',
    ),
    'hwdec of another OS': (
      const ScrcpyCommand(hwdec: 'vaapi'),
      'not available on this OS',
    ),
    'hwdec + v4l2': (
      const ScrcpyCommand(hwdec: 'd3d11va', v4l2Sink: '/dev/video2'),
      'Hardware Decoding d3d11va (General) cannot be used with V4L2',
    ),
    'camera id + facing': (
      const ScrcpyCommand(cameraId: '0', cameraFacing: 'back'),
      'Camera ID and Camera Facing',
    ),
    'camera size + max size': (
      const ScrcpyCommand(cameraSize: '1920x1080', maxSize: '1024'),
      'Max Size',
    ),
    'camera size + aspect ratio': (
      const ScrcpyCommand(cameraSize: '1920x1080', cameraAr: '16:9'),
      'Camera Aspect Ratio',
    ),
    'record without format or extension': (
      const ScrcpyCommand(outputFile: 'clip'),
      'Recording needs a format',
    ),
    'record audio-only format': (
      const ScrcpyCommand(outputFile: 'clip', outputFormat: 'opus'),
      'audio-only',
    ),
    'record aac without the aac codec': (
      const ScrcpyCommand(
        outputFile: 'clip',
        outputFormat: 'aac',
        extraParameters: '--no-video',
      ),
      'needs the aac audio codec',
    ),
    'record mp4 + raw audio': (
      const ScrcpyCommand(
        outputFile: 'clip.mp4',
        audioCodecEncoderPair: '--audio-codec=raw',
      ),
      'raw audio',
    ),
    'record mp4 + vp8': (
      const ScrcpyCommand(
        outputFile: 'clip',
        outputFormat: 'mp4',
        videoCodecEncoderPair: '--video-codec=vp8 --video-encoder=c2.vp8',
      ),
      'vp8',
    ),
    'otg + no control': (
      const ScrcpyCommand(otg: true, noControl: true),
      'OTG Mode cannot be used with No Control',
    ),
    'otg + record': (
      const ScrcpyCommand(otg: true, outputFile: 'clip.mkv'),
      'OTG Mode cannot be used with Recording',
    ),
    'otg + turn screen off': (
      const ScrcpyCommand(otg: true, turnScreenOff: true),
      'OTG Mode cannot be used with Screen Off',
    ),
    'otg + stay awake': (
      const ScrcpyCommand(otg: true, stayAwake: true),
      'OTG Mode cannot be used with Stay Awake',
    ),
    'otg + power off on close': (
      const ScrcpyCommand(otg: true, powerOffOnClose: true),
      'OTG Mode cannot be used with Power Off',
    ),
    'otg + display id': (
      const ScrcpyCommand(otg: true, displayId: '2'),
      'OTG Mode cannot be used with Display ID',
    ),
    'otg + v4l2': (
      const ScrcpyCommand(otg: true, v4l2Sink: '/dev/video2'),
      'OTG Mode cannot be used with V4L2',
    ),
    'otg + keyboard sdk': (
      const ScrcpyCommand(otg: true, keyboardMode: 'sdk'),
      'Keyboard Mode aoa or disabled',
    ),
    'otg + mouse uhid': (
      const ScrcpyCommand(otg: true, mouseMode: 'uhid'),
      'Mouse Mode aoa or disabled',
    ),
    'audio-only format with --no-video-playback': (
      const ScrcpyCommand(
        outputFile: 'clip',
        outputFormat: 'opus',
        extraParameters: '--no-video-playback',
      ),
      'audio-only',
    ),
    'otg with every input disabled': (
      const ScrcpyCommand(
        otg: true,
        keyboardMode: 'disabled',
        mouseMode: 'disabled',
      ),
      'keyboard or the mouse enabled',
    ),
  };

  group('commandConflicts flags', () {
    rejected.forEach((name, entry) {
      test(name, () {
        expect(conflicts(entry.$1), contains(contains(entry.$2)));
      });
    });
  });

  // A false positive blocks Run, so these combinations, all accepted by
  // scrcpy 5.0.1 on a real device, must stay clean.
  group('commandConflicts accepts', () {
    final accepted = <String, ScrcpyCommand>{
      'empty command': ScrcpyCommand.empty(),
      'new display with options': const ScrcpyCommand(
        newDisplay: true,
        resolution: '800x600',
        dpi: '160',
        noVdSystemDecorations: true,
      ),
      'new display + flex': const ScrcpyCommand(
        newDisplay: true,
        flexDisplay: true,
      ),
      'new display + display id 0': const ScrcpyCommand(
        newDisplay: true,
        displayId: '0',
      ),
      'keep active alone': const ScrcpyCommand(keepActive: true),
      'hwdec d3d11va on windows': const ScrcpyCommand(hwdec: 'd3d11va'),
      'hwdec disabled': const ScrcpyCommand(hwdec: 'disabled'),
      'audio dup + playback': const ScrcpyCommand(
        audioDup: true,
        audioSource: 'playback',
      ),
      'audio dup + auto source': const ScrcpyCommand(audioDup: true),
      'record mp4 via panel defaults': const ScrcpyCommand(
        outputFile: 'C:/Videos/Scrcpy_2026',
        outputFormat: 'mp4',
      ),
      'record mkv by extension': const ScrcpyCommand(outputFile: 'clip.mkv'),
      'audio-only format with --no-video': const ScrcpyCommand(
        outputFile: 'clip',
        outputFormat: 'opus',
        extraParameters: '--no-video',
      ),
      'record wav with raw audio and --no-video': const ScrcpyCommand(
        outputFile: 'clip.wav',
        extraParameters: '--no-video',
        audioCodecEncoderPair: '--audio-codec=raw',
      ),
      'otg alone': const ScrcpyCommand(otg: true),
      'otg + aoa keyboard': const ScrcpyCommand(otg: true, keyboardMode: 'aoa'),
    };
    accepted.forEach((name, cmd) {
      test(name, () => expect(conflicts(cmd), isEmpty));
    });
  });
}
