/// Screen recording settings panel for scrcpy.
library;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../models/scrcpy_command.dart';
import '../../services/command_notifier.dart';
import '../../theme/app_theme_colors.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class RecordingCommandsPanel extends StatefulWidget {
  const RecordingCommandsPanel({super.key});

  @override
  State<RecordingCommandsPanel> createState() => _RecordingCommandsPanelState();
}

class _RecordingCommandsPanelState extends State<RecordingCommandsPanel> {
  final List<String> orientations = ['0', '90', '180', '270'];

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--record',
        label: 'Enable Recording',
        description:
            'Record screen to file. The format is determined by the --record-format option if set, or by the file extension.',
        inUse: cmd.recordEnabled,
        onClear: () => notifier.update(notifier.current.copyWith(recordEnabled: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.recordEnabled,
          // The name stays as typed; an empty one is dated at Run.
          onChanged: (val) => notifier.update(
            val
                ? cmd.copyWith(
                    recordEnabled: true,
                    outputFormat: cmd.outputFormat.isEmpty
                        ? 'mp4'
                        : cmd.outputFormat,
                  )
                : cmd.copyWith(recordEnabled: false),
          ),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '(record file name)',
        label: 'File Name',
        description:
            'A name is saved in the Recordings folder; a full path is used as typed. Left empty, the date and time are used. The format comes from the Format option or the file extension.',
        span: 2,
        inUse: cmd.outputFile.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(outputFile: '')),
        build: (o) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomTextField(
              disabledReason: cmd.recordingOptionsBlocked,
              label: o.label,
              hint: 'Scrcpy_(date and time)',
              value: cmd.outputFile,
              onChanged: (val) =>
                  notifier.update(cmd.copyWith(outputFile: val)),
              tooltip: o.description,
            ),
            const SizedBox(height: 4),
            Text(
              'Saved in: ${p.dirname(cmd.recordingPath(notifier.recordingsDirectory))}',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: context.appTextSecondary,
              ),
            ),
          ],
        ),
      ),
      PanelOption(
        flag: '--record-format',
        label: 'Format',
        description:
            'Force recording format (mp4, mkv, m4a, mka, opus, aac, flac or wav).',
        span: 3,
        // Recording needs a format to run, so Format stays on screen while
        // recording is on, even when hidden.
        inUse: cmd.outputFormat.isNotEmpty || cmd.recordEnabled,
        onClear: () => notifier.update(notifier.current.copyWith(outputFormat: '')),
        build: (o) => CustomSearchBar(
          disabledReason: cmd.recordingOptionsBlocked,
          label: o.label,
          restrictToSuggestions: true,
          suggestions: recordFormats,
          value: cmd.outputFormat.isEmpty ? null : cmd.outputFormat,
          onChanged: (val) => notifier.update(cmd.copyWith(outputFormat: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--record-orientation',
        label: 'Record Orientation',
        description:
            'Set the record orientation. The number represents the clockwise rotation in degrees (0, 90, 180, 270). Default is 0.',
        inUse: cmd.recordOrientation.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(recordOrientation: '')),
        build: (o) => CustomSearchBar(
          disabledReason: cmd.recordOrientationBlocked,
          label: o.label,
          restrictToSuggestions: true,
          suggestions: orientations,
          value: cmd.recordOrientation.isEmpty ? null : cmd.recordOrientation,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(recordOrientation: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.videocam,
      title: 'Recording',
      panelType: 'Recording',
      panelId: 'recording',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'recording',
        title: 'Recording',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        recordEnabled: false,
        outputFile: '',
        outputFormat: '',
        recordOrientation: '',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'recording', options: options),
        ],
      ),
    );
  }
}
