/// General settings panel for commonly used scrcpy command options.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../services/command_rules.dart';
import '../../services/device_manager_service.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class CommonCommandsPanel extends StatefulWidget {
  const CommonCommandsPanel({super.key});

  @override
  State<CommonCommandsPanel> createState() => _CommonCommandsPanelState();
}

class _CommonCommandsPanelState extends State<CommonCommandsPanel> {
  List<String> videoCodecOptions = [];

  final List<String> orientationOptions = [
    '0',
    '90',
    '180',
    '270',
    'flip0',
    'flip90',
    'flip180',
    'flip270',
    '@',
    '@0',
    '@90',
    '@180',
    '@270',
    '@flip0',
    '@flip90',
    '@flip180',
    '@flip270',
  ];

  /// Only the hardware decoder of the current OS (video.md).
  final List<String> hwdecOptions = [
    'auto',
    'disabled',
    for (final MapEntry(:key, :value) in hwdecPlatforms.entries)
      if (value == defaultTargetPlatform) key,
  ];

  final List<String> minSizeAlignmentOptions = ['1', '2', '4', '8', '16'];

  DeviceManagerService? _deviceManager;

  @override
  void initState() {
    super.initState();
    _loadVideoCodecs();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deviceManager = context.read<DeviceManagerService>();
      _deviceManager?.selectedDeviceNotifier.addListener(_onDeviceChanged);
    });
  }

  void _onDeviceChanged() => _loadVideoCodecs();

  Future<void> _loadVideoCodecs() async {
    final deviceManager = context.read<DeviceManagerService>();
    final deviceId = deviceManager.selectedDevice;

    if (deviceId == null) {
      setState(() => videoCodecOptions = []);
      return;
    }

    final info = DeviceManagerService.devicesInfo[deviceId];
    setState(() => videoCodecOptions = info?.videoCodecs ?? []);

    // If the current codec is no longer valid for this device, clear it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = context.read<CommandNotifier>();
      if (notifier.current.videoCodecEncoderPair.isNotEmpty &&
          !videoCodecOptions.contains(notifier.current.videoCodecEncoderPair)) {
        notifier.update(notifier.current.copyWith(videoCodecEncoderPair: ''));
      }
    });
  }

  @override
  void dispose() {
    _deviceManager?.selectedDeviceNotifier.removeListener(_onDeviceChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;
    final hasDevices = videoCodecOptions.isNotEmpty;

    final options = [
      PanelOption(
        flag: '--window-title',
        label: 'Window Title',
        description: 'Set a custom window title.',
        inUse: cmd.windowTitle.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(windowTitle: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.windowTitle,
          onChanged: (val) => notifier.update(cmd.copyWith(windowTitle: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--fullscreen',
        label: 'Fullscreen',
        description: 'Start in fullscreen.',
        inUse: cmd.fullscreen,
        onClear: () => notifier.update(notifier.current.copyWith(fullscreen: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.fullscreen,
          onChanged: (val) => notifier.update(cmd.copyWith(fullscreen: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--turn-screen-off',
        label: 'Screen off',
        description: 'Turn the device screen off immediately.',
        inUse: cmd.turnScreenOff,
        onClear: () => notifier.update(notifier.current.copyWith(turnScreenOff: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.turnScreenOff,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(turnScreenOff: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--stay-awake',
        label: 'Stay Awake',
        description:
            'Keep the device on while scrcpy is running, when the device is plugged in.',
        inUse: cmd.stayAwake,
        onClear: () => notifier.update(notifier.current.copyWith(stayAwake: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.stayAwake,
          onChanged: (val) => notifier.update(cmd.copyWith(stayAwake: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--crop',
        label: 'Crop Screen (W:H:X:Y)',
        description:
            'Crop the device screen on the server. The values are expressed in the device natural orientation (typically, portrait for a phone, landscape for a tablet).',
        inUse: cmd.crop.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(crop: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.crop,
          onChanged: (val) => notifier.update(cmd.copyWith(crop: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--capture-orientation',
        label: 'Orientation',
        description:
            'Set the capture orientation (server-side). Affects both mirroring and recording. Values: 0, 90, 180, 270 (rotation), flip0/flip90/flip180/flip270 (mirrored), or prefix with @ to lock against device rotation (@ alone locks to the initial orientation).',
        inUse: cmd.videoOrientation.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(videoOrientation: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.videoOrientation.isEmpty ? null : cmd.videoOrientation,
          suggestions: orientationOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(videoOrientation: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--window-borderless',
        label: 'Window Borderless',
        description: 'Disable window decorations (display borderless window).',
        inUse: cmd.windowBorderless,
        onClear: () => notifier.update(notifier.current.copyWith(windowBorderless: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.windowBorderless,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(windowBorderless: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--always-on-top',
        label: 'Window Always on Top',
        description: 'Make scrcpy window always on top (above other windows).',
        inUse: cmd.windowAlwaysOnTop,
        onClear: () => notifier.update(notifier.current.copyWith(windowAlwaysOnTop: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.windowAlwaysOnTop,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(windowAlwaysOnTop: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--disable-screensaver',
        label: 'Disable Screensaver',
        description: 'Disable screensaver while scrcpy is running.',
        inUse: cmd.disableScreensaver,
        onClear: () =>
            notifier.update(notifier.current.copyWith(disableScreensaver: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.disableScreensaver,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(disableScreensaver: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--video-bit-rate',
        label: 'Video Bit Rate',
        description:
            "Encode the video at the given bit rate, expressed in bits/s. Unit suffixes are supported: 'K' (x1000) and 'M' (x1000000). Default is 8M (8000000).",
        inUse: cmd.videoBitRate.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(videoBitRate: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.bitRate,
          value: cmd.videoBitRate,
          onChanged: (val) => notifier.update(cmd.copyWith(videoBitRate: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--max-fps',
        label: 'Max FPS',
        description:
            'Limit the frame rate of screen capture. Affects both mirroring and recording. Officially supported since Android 10.',
        inUse: cmd.maxFps.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(maxFps: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.maxFps,
          onChanged: (val) => notifier.update(cmd.copyWith(maxFps: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--max-size',
        label: 'Max Size',
        description:
            'Limit both the width and height of the video to this value. The other dimension is scaled to preserve aspect ratio. Affects both mirroring and recording.',
        inUse: cmd.maxSize.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(maxSize: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.maxSize,
          onChanged: (val) => notifier.update(cmd.copyWith(maxSize: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--video-codec / --video-encoder',
        label: 'Video Codec and Encoder',
        description:
            'Select a video codec (h264, h265, av1, vp8 or vp9). Default is h264. The available encoders can be listed from the device.',
        inUse: cmd.videoCodecEncoderPair.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(videoCodecEncoderPair: '')),
        build: (o) => CustomSearchBar(
          disabledReason: hasDevices ? null : 'Needs a connected device.',
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.videoCodecEncoderPair.isEmpty
              ? null
              : cmd.videoCodecEncoderPair,
          suggestions: videoCodecOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(videoCodecEncoderPair: val)),
          onClear: o.onClear,
          onReload: _loadVideoCodecs,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--hwdec',
        label: 'Hardware Decoding',
        description:
            'Configure hardware video decoding on the computer: auto (first available hardware decoder, software otherwise), disabled (software decoding), or the hardware decoder of this OS (vaapi on Linux, d3d11va on Windows, videotoolbox on macOS). Default is auto.',
        inUse: cmd.hwdec.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(hwdec: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.hwdec.isEmpty ? null : cmd.hwdec,
          suggestions: hwdecOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(hwdec: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--min-size-alignment',
        label: 'Min Size Alignment',
        description:
            'Force the video width and height to be multiples of this value (1, 2, 4, 8 or 16). The actual alignment is the maximum of this value and the codec requirement. Default is 1.',
        inUse: cmd.minSizeAlignment.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(minSizeAlignment: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.minSizeAlignment.isEmpty ? null : cmd.minSizeAlignment,
          suggestions: minSizeAlignmentOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(minSizeAlignment: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--print-fps',
        label: 'Print FPS',
        description:
            'Start FPS counter, to print framerate logs to the console. It can be started or stopped at any time with MOD+i.',
        inUse: cmd.printFps,
        onClear: () => notifier.update(notifier.current.copyWith(printFps: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.printFps,
          onChanged: (val) => notifier.update(cmd.copyWith(printFps: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--power-off-on-close',
        label: 'Power Off on Close',
        description: 'Turn the device screen off when closing scrcpy.',
        inUse: cmd.powerOffOnClose,
        onClear: () => notifier.update(notifier.current.copyWith(powerOffOnClose: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.powerOffOnClose,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(powerOffOnClose: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--time-limit',
        label: 'Time Limit (seconds)',
        description: 'Set the maximum mirroring time, in seconds.',
        inUse: cmd.timeLimit.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(timeLimit: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.timeLimit,
          onChanged: (val) => notifier.update(cmd.copyWith(timeLimit: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--show-touches',
        label: 'Show Touches',
        description:
            'Enable "show touches" on the device on start, and restore the initial value on exit. It only shows physical touches (by a finger on the device), not clicks from scrcpy.',
        inUse: cmd.showTouches,
        onClear: () => notifier.update(notifier.current.copyWith(showTouches: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.showTouches,
          onChanged: (val) => notifier.update(cmd.copyWith(showTouches: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-power-on',
        label: 'No Power On',
        description:
            'Do not power on the device on start. By default, the device is powered on.',
        inUse: cmd.noPowerOn,
        onClear: () => notifier.update(notifier.current.copyWith(noPowerOn: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noPowerOn,
          onChanged: (val) => notifier.update(cmd.copyWith(noPowerOn: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--screen-off-timeout',
        label: 'Screen Off Timeout (seconds)',
        description:
            'Change the delay after which the device screen turns off while scrcpy runs, in seconds (e.g. 300). The initial value is restored on exit.',
        inUse: cmd.screenOffTimeout.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(screenOffTimeout: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.screenOffTimeout,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(screenOffTimeout: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--angle',
        label: 'Angle (degrees)',
        description:
            'Rotate the video content by a custom angle, in degrees clockwise (e.g. 23). The center of rotation is the center of the visible area. Applied after Crop and Orientation.',
        inUse: cmd.angle.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(angle: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.angle,
          inputFormatters: CustomTextField.signedDecimal,
          onChanged: (val) => notifier.update(cmd.copyWith(angle: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-video',
        label: 'No Video',
        description:
            'Disable video forwarding, so that only audio is forwarded. Needed to record to an audio-only format.',
        inUse: cmd.noVideo,
        onClear: () => notifier.update(notifier.current.copyWith(noVideo: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noVideo,
          onChanged: (val) => notifier.update(cmd.copyWith(noVideo: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--video-codec-options',
        label: 'Video Codec Options',
        description:
            'Comma-separated key[:type]=value options for the device video encoder (Android MediaFormat keys). Type is int (default), long, float or string.',
        inUse: cmd.videoCodecOptions.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(videoCodecOptions: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.videoCodecOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(videoCodecOptions: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--ignore-video-encoder-constraints',
        label: 'Ignore Encoder Limits',
        description:
            'Ignore what the device says its video encoder can do. Useful when the reported limits are wrong. Setting Min Size Alignment may also help.',
        inUse: cmd.ignoreVideoEncoderConstraints,
        onClear: () => notifier.update(
          notifier.current.copyWith(ignoreVideoEncoderConstraints: false),
        ),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.ignoreVideoEncoderConstraints,
          onChanged: (val) => notifier.update(
            cmd.copyWith(ignoreVideoEncoderConstraints: val),
          ),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '(extra parameters)',
        label: 'Extra Parameters',
        description:
            'Add any additional scrcpy command-line parameters not covered by the GUI options above.',
        span: 3,
        inUse: cmd.extraParameters.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(extraParameters: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.extraParameters,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(extraParameters: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.desktop_windows,
      title: 'General',
      panelType: 'General',
      panelId: 'common',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'common',
        title: 'General',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        windowTitle: '',
        fullscreen: false,
        turnScreenOff: false,
        stayAwake: false,
        crop: '',
        videoOrientation: '',
        windowBorderless: false,
        windowAlwaysOnTop: false,
        disableScreensaver: false,
        videoBitRate: '',
        maxFps: '',
        maxSize: '',
        videoCodecEncoderPair: '',
        extraParameters: '',
        printFps: false,
        timeLimit: '',
        powerOffOnClose: false,
        hwdec: '',
        minSizeAlignment: '',
        showTouches: false,
        noPowerOn: false,
        screenOffTimeout: '',
        angle: '',
        noVideo: false,
        videoCodecOptions: '',
        ignoreVideoEncoderConstraints: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'common', options: options),
        ],
      ),
    );
  }
}
