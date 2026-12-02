/// Cross-panel rules scrcpy checks at startup (app/src/cli.c, v5.0.1).
///
/// Same-panel requirements live on [ScrcpyCommand] (`...Available`): the
/// panel greys the option out and the command leaves it out. What remains
/// here are combinations the panels cannot prevent; the command panel lists
/// them and blocks Run until they are fixed.
library;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/scrcpy_command.dart';

const _audioOnlyFormats = {'m4a', 'mka', 'opus', 'aac', 'flac', 'wav'};

/// Audio-only formats that accept a single audio codec.
const _audioOnlyCodecs = {
  'opus': 'opus',
  'aac': 'aac',
  'flac': 'flac',
  'wav': 'raw',
};

/// Hardware decoders and the only OS each one exists on.
const hwdecPlatforms = {
  'vaapi': TargetPlatform.linux,
  'd3d11va': TargetPlatform.windows,
  'videotoolbox': TargetPlatform.macOS,
};

/// SDL render drivers that exist on one OS only; the others work everywhere.
const renderDriverPlatforms = {
  'direct3d': TargetPlatform.windows,
  'metal': TargetPlatform.macOS,
};

String _codec(String encoderPair, String kind, String fallback) =>
    RegExp('--$kind-codec=(\\w+)').firstMatch(encoderPair)?.group(1) ??
    fallback;

/// Messages for every rule [c] breaks that the panels cannot prevent.
/// Empty means scrcpy will accept the options.
List<String> commandConflicts(ScrcpyCommand c, {TargetPlatform? platform}) {
  final os = platform ?? defaultTargetPlatform;
  final camera = c.useCamera;
  final flex = c.newDisplay && c.flexDisplay;
  // scrcpy treats display 0 as "not set".
  final displayId = c.displayId.isNotEmpty && c.displayId != '0';
  final recording = c.recordEnabled;
  final format = c.outputFormat.isNotEmpty
      ? c.outputFormat
      : p.extension(c.recordingPath('')).replaceFirst('.', '');
  final audioCodec = _codec(
    c.audioOptionsAvailable ? c.audioCodecEncoderPair : '',
    'audio',
    'opus',
  );
  final videoCodec = _codec(c.videoCodecEncoderPair, 'video', 'h264');
  final hwdecOs = hwdecPlatforms[c.hwdec];
  // Only options that reach the command can conflict.
  final keyboardOption =
      c.keyboardSdkOptionsAvailable &&
      (c.preferText || c.rawKeyEvents || c.noKeyRepeat);
  final noMouseHover = c.noMouseHover && c.mouseSdkOptionsAvailable;
  final audioDup = c.audioDup && c.audioDupAvailable;
  final noVideo =
      c.noVideo ||
      c.extraParameters.split(RegExp(r'\s+')).contains('--no-video');
  // --no-window implies --no-video-playback (window.md).
  final noVideoPlayback = c.noPlayback || c.noVideoPlayback || c.noWindow;
  // scrcpy turns video and audio off when nothing consumes them.
  final videoOff =
      noVideo || (noVideoPlayback && !recording && c.v4l2Sink.isEmpty);
  final audioOff =
      c.noAudio || ((c.noPlayback || c.noAudioPlayback) && !recording);
  final mouseSdk = c.controlOptionsAvailable && c.mouseMode == 'sdk';
  final deviceSelectors = [
    c.selectUsb,
    c.selectTcpip,
    c.tcpip && c.tcpipAddress.isNotEmpty,
  ].where((on) => on).length;
  bool otgInput(String mode) =>
      mode.isEmpty || mode == 'aoa' || mode == 'disabled';

  return [
    if (flex && c.noControl)
      'Flex Display (Virtual Display) cannot be used with No Control (Input Control).',
    if (flex && c.crop.isNotEmpty)
      'Flex Display (Virtual Display) cannot be used with Crop Screen (General).',
    if (flex && (c.windowWidth.isNotEmpty || c.windowHeight.isNotEmpty))
      'Flex Display (Virtual Display) cannot be used with Window Width/Height (Display/Window). Set the size with Resolution instead.',
    if (flex && c.v4l2Sink.isNotEmpty)
      'Flex Display (Virtual Display) cannot be used with V4L2 Sink (Advanced).',
    if (c.newDisplay && camera)
      'New Display (Virtual Display) cannot be used with Camera options.',
    if (c.newDisplay && displayId)
      'New Display (Virtual Display) cannot be used with Display ID (Display/Window).',
    if (displayId && camera)
      'Display ID (Display/Window) cannot be used with Camera options.',
    if (c.noControl && c.keepActive)
      'Keep Active (Display/Window) cannot be used with No Control (Input Control).',
    if (c.noControl && c.turnScreenOff)
      'Screen Off (General) cannot be used with No Control (Input Control).',
    if (c.noControl && c.stayAwake)
      'Stay Awake (General) cannot be used with No Control (Input Control).',
    if (c.noControl && c.powerOffOnClose)
      'Power Off on Close (General) cannot be used with No Control (Input Control).',
    if (c.noControl && c.showTouches)
      'Show Touches (General) cannot be used with No Control (Input Control).',
    if (c.noControl && videoOff && audioOff && !c.otg)
      'No Control (Input Control) with no video and no audio leaves nothing to do. Turn on video, audio or Recording.',
    if (recording && noVideo && c.noAudio)
      'Recording with No Video (General) and No Audio (Audio) has nothing to record.',
    if (c.newDisplay && noVideo)
      'New Display (Virtual Display) cannot be used with No Video (General).',
    if (c.newDisplay && !noVideo && videoOff)
      'New Display (Virtual Display) needs video. With No Window, No Playback or No Video Playback (Display/Window), turn on Recording.',
    if (c.noControl && c.selectedPackage.isNotEmpty)
      'Start App (Applications) cannot be used with No Control (Input Control).',
    if (keyboardOption && (camera || c.otg))
      'Prefer Text Injection, Raw Key Events and No Key Repeat (Input Control) cannot be used with Camera or OTG.',
    if (noMouseHover && (camera || c.otg))
      'No Mouse Hover (Input Control) cannot be used with Camera or OTG.',
    if (noMouseHover && (noVideo || noVideoPlayback))
      'No Mouse Hover (Input Control) needs video playback. Untick No Video (General), No Window, No Playback and No Video Playback (Display/Window).',
    if (mouseSdk && (noVideo || noVideoPlayback))
      'Mouse Mode sdk (Input Control) needs video playback. Untick No Video (General), No Window, No Playback and No Video Playback (Display/Window), or pick another mouse mode.',
    if (c.v4l2Sink.isNotEmpty && os != TargetPlatform.linux)
      'V4L2 Sink (Advanced) is only available on Linux. Clear the Advanced panel.',
    if (audioDup && camera && c.audioSource.isEmpty)
      'Audio Duplication (Audio) needs Audio Source playback when using the Camera.',
    if (hwdecOs != null && hwdecOs != os)
      'Hardware Decoding ${c.hwdec} (General) is not available on this OS.',
    if (hwdecOs != null && c.v4l2Sink.isNotEmpty)
      'Hardware Decoding ${c.hwdec} (General) cannot be used with V4L2 Sink (Advanced).',
    if (hwdecOs != null && (noVideo || noVideoPlayback))
      'Hardware Decoding ${c.hwdec} (General) needs video playback. Untick No Video (General), No Window, No Playback and No Video Playback (Display/Window).',
    if (deviceSelectors > 1)
      'Use only one way to pick the device: Select USB Device, Select TCP/IP Device or a TCP/IP Address (Network/Connection).',
    if (recording && c.orientation.startsWith('flip'))
      'Orientation ${c.orientation} (Display/Window) cannot be used with Recording. Recordings only support 0, 90, 180 and 270.',
    if (camera && c.cameraId.isNotEmpty && c.cameraFacing.isNotEmpty)
      'Camera ID and Camera Facing (Camera) cannot both be set.',
    if (camera && c.cameraSize.isNotEmpty && c.maxSize.isNotEmpty)
      'Camera Size (Camera) cannot be used with Max Size (General).',
    if (camera && c.cameraSize.isNotEmpty && c.cameraAr.isNotEmpty)
      'Camera Size and Camera Aspect Ratio (Camera) cannot both be set.',
    if (recording && !recordFormats.contains(format))
      'Recording needs a format: pick one, or end the file name with .mp4 or .mkv.',
    if (recording && _audioOnlyFormats.contains(format) && !noVideo)
      'Recording format $format is audio-only and cannot hold video. Use mp4 or mkv.',
    if (recording &&
        noVideo &&
        _audioOnlyCodecs.containsKey(format) &&
        audioCodec != _audioOnlyCodecs[format])
      'Recording to $format needs the ${_audioOnlyCodecs[format]} audio codec (Audio).',
    if (recording &&
        (format == 'mp4' || format == 'm4a') &&
        audioCodec == 'raw')
      'Recording to $format does not support the raw audio codec (Audio).',
    if (recording && format == 'mp4' && videoCodec == 'vp8')
      'Recording to mp4 does not support the vp8 video codec (General).',
    if (c.otg && c.noControl)
      'OTG Mode cannot be used with No Control (Input Control).',
    if (c.otg && recording) 'OTG Mode cannot be used with Recording.',
    if (c.otg && c.showTouches)
      'OTG Mode cannot be used with Show Touches (General).',
    if (c.otg && c.turnScreenOff)
      'OTG Mode cannot be used with Screen Off (General).',
    if (c.otg && c.stayAwake)
      'OTG Mode cannot be used with Stay Awake (General).',
    if (c.otg && c.powerOffOnClose)
      'OTG Mode cannot be used with Power Off on Close (General).',
    if (c.otg && displayId)
      'OTG Mode cannot be used with Display ID (Display/Window).',
    if (c.otg && c.v4l2Sink.isNotEmpty)
      'OTG Mode cannot be used with V4L2 Sink (Advanced).',
    if (c.otg && !otgInput(c.keyboardMode))
      'OTG Mode only supports Keyboard Mode aoa or disabled (Input Control).',
    if (c.otg && !otgInput(c.mouseMode))
      'OTG Mode only supports Mouse Mode aoa or disabled (Input Control).',
    if (c.otg && !otgInput(c.gamepadMode))
      'OTG Mode only supports Gamepad Mode aoa or disabled (Input Control).',
    if (c.otg && c.keyboardMode == 'disabled' && c.mouseMode == 'disabled')
      'OTG Mode needs the keyboard or the mouse enabled (Input Control).',
  ];
}
