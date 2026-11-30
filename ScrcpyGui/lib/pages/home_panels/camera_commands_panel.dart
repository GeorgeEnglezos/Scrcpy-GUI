/// Camera settings panel for scrcpy command configuration.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../services/device_manager_service.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class CameraCommandsPanel extends StatefulWidget {
  const CameraCommandsPanel({super.key});

  @override
  State<CameraCommandsPanel> createState() => _CameraCommandsPanelState();
}

class _CameraCommandsPanelState extends State<CameraCommandsPanel> {
  final List<String> cameraFacingOptions = ['front', 'back', 'external'];
  final List<String> cameraSizeOptions = [
    '1920x1080',
    '1280x720',
    '640x480',
    '320x240',
  ];
  final List<String> cameraFpsOptions = ['15', '30', '60', '120', '240'];
  final List<String> cameraArOptions = ['sensor', '16:9', '4:3', '1:1'];

  DeviceManagerService? _deviceManager;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deviceManager = context.read<DeviceManagerService>();
      _deviceManager?.selectedDeviceNotifier.addListener(_onDeviceChanged);
    });
  }

  void _onDeviceChanged() => setState(() {});

  @override
  void dispose() {
    _deviceManager?.selectedDeviceNotifier.removeListener(_onDeviceChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;
    final blocked = cmd.cameraOptionsBlocked;

    final options = [
      PanelOption(
        flag: '--video-source=camera',
        label: 'Use Camera',
        description:
            'Mirror a device camera instead of the screen (--video-source=camera). The audio source then defaults to the microphone.',
        inUse: cmd.useCamera,
        onClear: () => notifier.update(notifier.current.copyWith(useCamera: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.useCamera,
          onChanged: (val) => notifier.update(cmd.copyWith(useCamera: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-id',
        label: 'Camera ID',
        description:
            'Specify the device camera id to mirror. The available camera ids can be listed by: scrcpy --list-cameras',
        inUse: cmd.cameraId.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraId: '')),
        build: (o) => CustomTextField(
          disabledReason: blocked,
          label: o.label,
          value: cmd.cameraId,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraId: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-size',
        label: 'Camera Size',
        description:
            'Specify an explicit camera capture size (e.g., 1920x1080).',
        inUse: cmd.cameraSize.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraSize: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          value: cmd.cameraSize.isEmpty ? null : cmd.cameraSize,
          suggestions: cameraSizeOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraSize: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-facing',
        label: 'Camera Facing',
        description:
            'Select the device camera by its facing direction. Possible values are "front", "back" and "external".',
        inUse: cmd.cameraFacing.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraFacing: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.cameraFacing.isEmpty ? null : cmd.cameraFacing,
          suggestions: cameraFacingOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(cameraFacing: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-fps',
        label: 'Camera FPS',
        description:
            "Specify the camera capture frame rate. If not specified, Android's default frame rate (30 fps) is used. For 120 or 240, see High Speed Mode.",
        inUse: cmd.cameraFps.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraFps: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.cameraFps.isEmpty ? null : cmd.cameraFps,
          suggestions: cameraFpsOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraFps: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-ar',
        label: 'Camera Aspect Ratio',
        description:
            'Select the camera size by its aspect ratio (+/- 10%). Possible values are "sensor" (use the camera sensor aspect ratio), "<num>:<den>" (e.g. "4:3") or "<value>" (e.g. "1.6").',
        inUse: cmd.cameraAr.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraAr: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          value: cmd.cameraAr.isEmpty ? null : cmd.cameraAr,
          suggestions: cameraArOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraAr: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-high-speed',
        label: 'High Speed Mode',
        description:
            'Enable high-speed camera capture mode. This mode is restricted to specific resolutions and frame rates, listed by --list-camera-sizes.',
        inUse: cmd.cameraHighSpeed,
        onClear: () => notifier.update(notifier.current.copyWith(cameraHighSpeed: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.cameraHighSpeedBlocked,
          label: o.label,
          value: cmd.cameraHighSpeed,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(cameraHighSpeed: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-zoom',
        label: 'Camera Zoom',
        description:
            'Initial camera zoom (e.g. 1.5). It can be adjusted while running with MOD+Up and MOD+Down.',
        inUse: cmd.cameraZoom.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(cameraZoom: '')),
        build: (o) => CustomTextField(
          disabledReason: blocked,
          label: o.label,
          value: cmd.cameraZoom,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraZoom: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--camera-torch',
        label: 'Camera Torch',
        description:
            'Turn on the camera torch when the camera starts. It can be turned on and off while running with MOD+t and MOD+Shift+t.',
        inUse: cmd.cameraTorch,
        onClear: () => notifier.update(notifier.current.copyWith(cameraTorch: false)),
        build: (o) => CustomCheckbox(
          disabledReason: blocked,
          label: o.label,
          value: cmd.cameraTorch,
          onChanged: (val) => notifier.update(cmd.copyWith(cameraTorch: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.camera_alt,
      title: 'Camera',
      panelType: 'Camera',
      panelId: 'camera',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'camera',
        title: 'Camera',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        useCamera: false,
        cameraId: '',
        cameraSize: '',
        cameraFacing: '',
        cameraFps: '',
        cameraAr: '',
        cameraHighSpeed: false,
        cameraTorch: false,
        cameraZoom: '',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'camera', options: options),
        ],
      ),
    );
  }
}
