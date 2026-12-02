/// Advanced/Developer settings panel for scrcpy command configuration.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../theme/app_theme_colors.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class AdvancedPanel extends StatefulWidget {
  const AdvancedPanel({super.key});

  @override
  State<AdvancedPanel> createState() => _AdvancedPanelState();
}

class _AdvancedPanelState extends State<AdvancedPanel> {
  final List<String> verbosityOptions = [
    'verbose',
    'debug',
    'info',
    'warn',
    'error',
  ];

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--verbosity',
        label: 'Verbosity Level',
        description:
            'Set the log level (verbose, debug, info, warn or error). Default is info.',
        inUse: cmd.verbosity.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(verbosity: '')),
        build: (o) => CustomSearchBar(
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.verbosity.isEmpty ? null : cmd.verbosity,
          suggestions: verbosityOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(verbosity: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-cleanup',
        label: 'No Cleanup',
        description:
            'By default, scrcpy removes the server binary from the device and restores the device state on exit. This option disables this cleanup.',
        inUse: cmd.noCleanup,
        onClear: () => notifier.update(notifier.current.copyWith(noCleanup: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noCleanup,
          onChanged: (val) => notifier.update(cmd.copyWith(noCleanup: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-downsize-on-error',
        label: 'No Downsize on Error',
        description:
            'By default, on MediaCodec error, scrcpy automatically tries again with a lower definition. This option disables this behavior.',
        inUse: cmd.noDownsizeOnError,
        onClear: () => notifier.update(notifier.current.copyWith(noDownsizeOnError: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noDownsizeOnError,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noDownsizeOnError: val)),
          tooltip: o.description,
        ),
      ),
      // V4L2 exists on Linux only (v4l2.md).
      if (defaultTargetPlatform == TargetPlatform.linux) ...[
        PanelOption(
          flag: '--v4l2-sink',
          label: 'V4L2 Sink',
          description: 'Output to v4l2loopback device (e.g., /dev/videoN).',
          inUse: cmd.v4l2Sink.isNotEmpty,
          onClear: () => notifier.update(notifier.current.copyWith(v4l2Sink: '')),
          build: (o) => CustomTextField(
            label: o.label,
            value: cmd.v4l2Sink,
            onChanged: (val) => notifier.update(cmd.copyWith(v4l2Sink: val)),
            tooltip: o.description,
          ),
        ),
        PanelOption(
          flag: '--v4l2-buffer',
          label: 'V4L2 Buffer (ms)',
          description:
              'Add a buffering delay (in milliseconds) before pushing frames. This increases latency to compensate for jitter. Default is 0 (no buffering).',
          inUse: cmd.v4l2Buffer.isNotEmpty,
          onClear: () => notifier.update(notifier.current.copyWith(v4l2Buffer: '')),
          build: (o) => CustomTextField(
            disabledReason: cmd.v4l2BufferBlocked,
            label: o.label,
            inputFormatters: CustomTextField.digitsOnly,
            value: cmd.v4l2Buffer,
            onChanged: (val) =>
                notifier.update(cmd.copyWith(v4l2Buffer: val)),
            tooltip: o.description,
          ),
        ),
      ],
    ];

    return SurroundingPanel(
      icon: Icons.settings_applications,
      title: 'Advanced/Developer',
      panelType: 'Advanced',
      panelId: 'advanced',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'advanced',
        title: 'Advanced/Developer',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        verbosity: '',
        noCleanup: false,
        noDownsizeOnError: false,
        v4l2Sink: '',
        v4l2Buffer: '',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'advanced', options: options),
          const SizedBox(height: 16),
          Text(
            'Advanced options for debugging and specialized use cases.',
            style: TextStyle(
              fontSize: 12,
              color: context.appTextSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
