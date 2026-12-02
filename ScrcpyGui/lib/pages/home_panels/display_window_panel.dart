/// Display and window configuration panel for scrcpy.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../services/command_rules.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class DisplayWindowPanel extends StatefulWidget {
  const DisplayWindowPanel({super.key});

  @override
  State<DisplayWindowPanel> createState() => _DisplayWindowPanelState();
}

class _DisplayWindowPanelState extends State<DisplayWindowPanel> {
  final List<String> rotationOptions = [
    '0',
    '90',
    '180',
    '270',
    'flip0',
    'flip90',
    'flip180',
    'flip270',
  ];
  /// Drivers tied to one OS are listed only on that OS.
  final List<String> renderDriverOptions = [
    for (final driver in [
      'direct3d',
      'opengl',
      'opengles',
      'opengles2',
      'metal',
      'software',
    ])
      if ((renderDriverPlatforms[driver] ?? defaultTargetPlatform) ==
          defaultTargetPlatform)
        driver,
  ];
  final List<String> renderFitOptions = ['letterbox', 'unscaled', 'stretched'];

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--window-x',
        label: 'Window X Position',
        description:
            'Set the initial window horizontal position. Default is "auto".',
        inUse: cmd.windowX.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(windowX: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.signedDigits,
          value: cmd.windowX,
          onChanged: (val) => notifier.update(cmd.copyWith(windowX: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--window-y',
        label: 'Window Y Position',
        description:
            'Set the initial window vertical position. Default is "auto".',
        inUse: cmd.windowY.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(windowY: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.signedDigits,
          value: cmd.windowY,
          onChanged: (val) => notifier.update(cmd.copyWith(windowY: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--window-width',
        label: 'Window Width',
        description: 'Set the initial window width. Default is 0 (automatic).',
        inUse: cmd.windowWidth.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(windowWidth: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.windowWidth,
          onChanged: (val) => notifier.update(cmd.copyWith(windowWidth: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--window-height',
        label: 'Window Height',
        description:
            'Set the initial window height. Default is 0 (automatic).',
        inUse: cmd.windowHeight.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(windowHeight: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.windowHeight,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(windowHeight: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--display-orientation',
        label: 'Display Orientation',
        description:
            'Set the display orientation: 0, 90, 180, 270 (clockwise), or flip0/flip90/flip180/flip270 (mirrored). This only affects the client-side display, not recordings.',
        inUse: cmd.rotation.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(rotation: '')),
        build: (o) => CustomSearchBar(
          disabledReason: cmd.separateOrientationBlocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.rotation.isEmpty ? null : cmd.rotation,
          suggestions: rotationOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(rotation: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--display-id',
        label: 'Display ID',
        description:
            'Specify the device display id to mirror. The available display ids can be listed by: scrcpy --list-displays. Default is 0.',
        inUse: cmd.displayId.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(displayId: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.displayId,
          onChanged: (val) => notifier.update(cmd.copyWith(displayId: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--video-buffer',
        label: 'Display Buffer (ms)',
        description:
            'Add a buffering delay (in milliseconds) before displaying video frames. This increases latency to compensate for jitter. Default is 0 (no buffering).',
        inUse: cmd.displayBuffer.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(displayBuffer: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.displayBuffer,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(displayBuffer: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--render-driver',
        label: 'Render Driver',
        description:
            'Request SDL to use the given render driver (this is just a hint). Supported names: direct3d (Windows), opengl, opengles2, opengles, metal (macOS), software.',
        span: 2,
        inUse: cmd.renderDriver.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(renderDriver: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.renderDriver.isEmpty ? null : cmd.renderDriver,
          suggestions: renderDriverOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(renderDriver: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--force-adb-forward',
        label: 'Force ADB Forward',
        description:
            'Do not attempt to use "adb reverse" to connect to the device.',
        inUse: cmd.forceAdbForward,
        onClear: () => notifier.update(notifier.current.copyWith(forceAdbForward: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.forceAdbForward,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(forceAdbForward: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--render-fit',
        label: 'Render Fit',
        description:
            'How the video fits the window: letterbox (keep aspect ratio, add black bars), stretched (fill the window, ignore aspect ratio), unscaled (no scaling). Default is letterbox, or unscaled with Flex Display.',
        inUse: cmd.renderFit.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(renderFit: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.renderFit.isEmpty ? null : cmd.renderFit,
          suggestions: renderFitOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(renderFit: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-window-aspect-ratio-lock',
        label: 'No Aspect Ratio Lock',
        description:
            'Let the window be resized freely instead of keeping the device aspect ratio.',
        inUse: cmd.noWindowAspectRatioLock,
        onClear: () =>
            notifier.update(notifier.current.copyWith(noWindowAspectRatioLock: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noWindowAspectRatioLock,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noWindowAspectRatioLock: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--keep-active',
        label: 'Keep Active',
        description:
            'Keep the device screen on by periodically simulating user activity. Cannot be used with No Control.',
        inUse: cmd.keepActive,
        onClear: () => notifier.update(notifier.current.copyWith(keepActive: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.keepActive,
          onChanged: (val) => notifier.update(cmd.copyWith(keepActive: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--orientation',
        label: 'Orientation',
        description:
            'Orient the video on the computer: sets the display and the record orientation at once. Values: 0, 90, 180, 270 (clockwise), flip0/flip90/flip180/flip270 (mirrored). Recordings only support 0, 90, 180 and 270.',
        inUse: cmd.orientation.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(orientation: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.orientation.isEmpty ? null : cmd.orientation,
          suggestions: rotationOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(orientation: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--background-color',
        label: 'Background Color',
        description:
            'Color of the padding around the device (with No Aspect Ratio Lock or in fullscreen), as #RGB or #RRGGBB; the # is optional. Default is #222 (dark gray).',
        inUse: cmd.backgroundColor.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(backgroundColor: '')),
        build: (o) => CustomTextField(
          label: o.label,
          hint: '#222',
          value: cmd.backgroundColor,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(backgroundColor: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-terminal-title',
        label: 'No Terminal Title',
        description:
            'Do not update the terminal title. By default, the window title also updates the terminal title.',
        inUse: cmd.noTerminalTitle,
        onClear: () => notifier.update(notifier.current.copyWith(noTerminalTitle: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noTerminalTitle,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noTerminalTitle: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-window',
        label: 'No Window',
        description:
            'Disable the scrcpy window, for example to record or to play audio only. Implies No Video Playback and No Control.',
        inUse: cmd.noWindow,
        onClear: () => notifier.update(notifier.current.copyWith(noWindow: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noWindow,
          onChanged: (val) => notifier.update(cmd.copyWith(noWindow: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-playback',
        label: 'No Playback',
        description:
            'Do not play video or audio on the computer (same as No Video Playback and No Audio Playback). Useful when recording or with V4L2.',
        inUse: cmd.noPlayback,
        onClear: () => notifier.update(notifier.current.copyWith(noPlayback: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noPlayback,
          onChanged: (val) => notifier.update(cmd.copyWith(noPlayback: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-video-playback',
        label: 'No Video Playback',
        description:
            'Do not play the video on the computer, but keep audio playback.',
        inUse: cmd.noVideoPlayback,
        onClear: () => notifier.update(notifier.current.copyWith(noVideoPlayback: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.noVideoPlaybackBlocked,
          label: o.label,
          value: cmd.noVideoPlayback,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noVideoPlayback: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-mipmaps',
        label: 'No Mipmaps',
        description:
            'Turn off mipmaps, which smooth the picture when the window is smaller than the device screen. Only applies when the renderer is OpenGL 3.0+ or OpenGL ES 2.0+.',
        inUse: cmd.noMipmaps,
        onClear: () => notifier.update(notifier.current.copyWith(noMipmaps: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noMipmaps,
          onChanged: (val) => notifier.update(cmd.copyWith(noMipmaps: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.crop_square,
      title: 'Display/Window',
      panelType: 'Display/Window',
      panelId: 'display',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'display',
        title: 'Display/Window',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        windowX: '',
        windowY: '',
        windowWidth: '',
        windowHeight: '',
        rotation: '',
        displayId: '',
        displayBuffer: '',
        renderDriver: '',
        forceAdbForward: false,
        renderFit: '',
        noWindowAspectRatioLock: false,
        keepActive: false,
        orientation: '',
        backgroundColor: '',
        noTerminalTitle: false,
        noWindow: false,
        noPlayback: false,
        noVideoPlayback: false,
        noMipmaps: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'display', options: options),
        ],
      ),
    );
  }
}
