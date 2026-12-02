/// OTG (On-The-Go) mode configuration panel for scrcpy.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../theme/app_theme_colors.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class OtgModePanel extends StatefulWidget {
  const OtgModePanel({super.key});

  @override
  State<OtgModePanel> createState() => _OtgModePanelState();
}

class _OtgModePanelState extends State<OtgModePanel> {
  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--otg',
        label: 'Enable OTG Mode',
        description:
            'Run in OTG mode: simulate physical keyboard and mouse, as if the computer keyboard and mouse were plugged directly to the device via an OTG cable. In this mode, adb (USB debugging) is not necessary, and mirroring is disabled. Keyboard (--keyboard=aoa) and mouse (--mouse=aoa) are implicitly enabled.',
        inUse: cmd.otg,
        onClear: () => notifier.update(notifier.current.copyWith(otg: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.otg,
          onChanged: (val) => notifier.update(cmd.copyWith(otg: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.usb,
      title: 'OTG Mode',
      panelType: 'OTG Mode',
      panelId: 'otg',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'otg',
        title: 'OTG Mode',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(otg: false),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'otg', options: options),
          const SizedBox(height: 16),
          Text(
            'OTG mode allows control of the device via USB On-The-Go.\n'
            'This mode simulates physical keyboard and mouse input without video streaming.\n'
            'Note: --keyboard=aoa and --mouse=aoa are implicitly set by --otg.',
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
