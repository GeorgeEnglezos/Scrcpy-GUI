/// Virtual display configuration panel for scrcpy.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class VirtualDisplayCommandsPanel extends StatefulWidget {
  const VirtualDisplayCommandsPanel({super.key});

  @override
  State<VirtualDisplayCommandsPanel> createState() =>
      _VirtualDisplayCommandsPanelState();
}

class _VirtualDisplayCommandsPanelState
    extends State<VirtualDisplayCommandsPanel> {
  final List<String> resolutionOptions = [
    '1920x1080',
    '1280x720',
    '2560x1440',
    '3840x2160',
    '1024x768',
  ];
  final List<String> imePolicyOptions = ['local', 'fallback', 'hide'];

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--new-display',
        label: 'New Display',
        description:
            'Create a new display with the specified resolution and density. If not provided, they default to the main display dimensions and DPI.',
        inUse: cmd.newDisplay,
        onClear: () => notifier.update(notifier.current.copyWith(newDisplay: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.newDisplay,
          // Unticking keeps the options (greyed out) for next time.
          onChanged: (val) => notifier.update(
            val
                ? cmd.copyWith(
                    newDisplay: true,
                    resolution: cmd.resolution.isEmpty
                        ? resolutionOptions.first
                        : cmd.resolution,
                  )
                : cmd.copyWith(newDisplay: false),
          ),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '(new display resolution)',
        label: 'Resolution',
        description:
            'Set the resolution for the new display (e.g., 1920x1080). Defaults to the main display dimensions.',
        inUse: cmd.resolution.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(resolution: '')),
        build: (o) => CustomSearchBar(
          disabledReason: cmd.virtualDisplayOptionsBlocked,
          label: o.label,
          suggestions: resolutionOptions,
          value: cmd.resolution,
          onChanged: (val) => notifier.update(cmd.copyWith(resolution: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-vd-destroy-content',
        label: "Don't Destroy Content",
        description:
            'Disable virtual display "destroy content on removal" flag. With this option, when the virtual display is closed, the running apps are moved to the main display rather than being destroyed.',
        inUse: cmd.noVdDestroyContent,
        onClear: () =>
            notifier.update(notifier.current.copyWith(noVdDestroyContent: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.virtualDisplayOptionsBlocked,
          label: o.label,
          value: cmd.noVdDestroyContent,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noVdDestroyContent: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-vd-system-decorations',
        label: 'No Display Decorations',
        description: 'Disable virtual display system decorations flag.',
        inUse: cmd.noVdSystemDecorations,
        onClear: () =>
            notifier.update(notifier.current.copyWith(noVdSystemDecorations: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.virtualDisplayOptionsBlocked,
          label: o.label,
          value: cmd.noVdSystemDecorations,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noVdSystemDecorations: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '(new display dpi)',
        label: 'Dots Per Inch (DPI)',
        description:
            'Set the DPI for the new display. Defaults to the main display DPI.',
        inUse: cmd.dpi.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(dpi: '')),
        build: (o) => CustomTextField(
          disabledReason: cmd.virtualDisplayOptionsBlocked,
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.dpi,
          onChanged: (val) => notifier.update(cmd.copyWith(dpi: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--flex-display',
        label: 'Flex Display',
        description:
            'Continuously resize the virtual display to match the window size.',
        inUse: cmd.flexDisplay,
        onClear: () => notifier.update(notifier.current.copyWith(flexDisplay: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.virtualDisplayOptionsBlocked,
          label: o.label,
          value: cmd.flexDisplay,
          onChanged: (val) => notifier.update(cmd.copyWith(flexDisplay: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--display-ime-policy',
        label: 'Display IME Policy',
        description:
            'Where the on-screen keyboard (IME) of a new display or a Display ID appears: local (on that display), fallback (on the default display) or hide (hidden). By default it appears on the default display.',
        inUse: cmd.displayImePolicy.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(displayImePolicy: '')),
        build: (o) => CustomSearchBar(
          disabledReason: cmd.displayImePolicyBlocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.displayImePolicy.isEmpty ? null : cmd.displayImePolicy,
          suggestions: imePolicyOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(displayImePolicy: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.monitor,
      title: 'Virtual Display',
      panelType: 'Virtual Display',
      panelId: 'virtual',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'virtual',
        title: 'Virtual Display',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        newDisplay: false,
        resolution: '',
        dpi: '',
        noVdDestroyContent: false,
        noVdSystemDecorations: false,
        flexDisplay: false,
        displayImePolicy: '',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'virtual', options: options),
        ],
      ),
    );
  }
}
