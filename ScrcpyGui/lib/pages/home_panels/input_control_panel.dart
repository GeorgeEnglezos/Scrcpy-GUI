/// Input control settings panel for keyboard and mouse configuration.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../theme/app_theme_colors.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_searchbar.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class InputControlPanel extends StatefulWidget {
  const InputControlPanel({super.key});

  @override
  State<InputControlPanel> createState() => _InputControlPanelState();
}

class _InputControlPanelState extends State<InputControlPanel> {
  /// What each suggestion does, read from mouse.md.
  final Map<String, String> mouseBindOptions = const {
    '++++:++++': 'Forward every click, with or without Shift.',
    'bhsn': 'Right BACK, middle HOME, 4th APP_SWITCH, 5th notifications, also with Shift.',
    'bhsn:++++': 'Default for the SDK mouse: shortcuts on click, Shift+click forwards.',
    '++++:bhsn': 'Default for AOA and UHID: click forwards, Shift+click for shortcuts.',
    '++bh:++sn': 'Forward right and middle; 4th BACK, 5th HOME; Shift+4th APP_SWITCH, Shift+5th notifications.',
    'b+++': 'Right click is BACK; the other clicks are forwarded.',
    '----': 'Ignore every secondary click.',
  };

  final List<String> keyboardModeOptions = ['sdk', 'uhid', 'aoa', 'disabled'];
  final List<String> mouseModeOptions = ['sdk', 'uhid', 'aoa', 'disabled'];
  final List<String> gamepadModeOptions = ['disabled', 'uhid', 'aoa'];

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;
    final blocked = cmd.controlOptionsBlocked;

    final options = [
      PanelOption(
        flag: '--keyboard',
        label: 'Keyboard Mode',
        description:
            'Select how to send keyboard inputs: disabled, sdk (Android API), uhid (physical HID keyboard), or aoa (AOAv2 protocol, USB only).',
        inUse: cmd.keyboardMode.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(keyboardMode: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.keyboardMode.isEmpty ? null : cmd.keyboardMode,
          suggestions: keyboardModeOptions,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(keyboardMode: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--mouse',
        label: 'Mouse Mode',
        description:
            'Select how to send mouse inputs: disabled, sdk (Android API), uhid (physical HID mouse), or aoa (AOAv2 protocol, USB only).',
        inUse: cmd.mouseMode.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(mouseMode: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.mouseMode.isEmpty ? null : cmd.mouseMode,
          suggestions: mouseModeOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(mouseMode: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-control',
        label: 'No Control (View Only)',
        description: 'Disable device control (mirror the device in read-only).',
        inUse: cmd.noControl,
        onClear: () => notifier.update(notifier.current.copyWith(noControl: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.noControl,
          onChanged: (val) => notifier.update(cmd.copyWith(noControl: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-mouse-hover',
        label: 'No Mouse Hover',
        description:
            'Do not forward mouse hover (mouse motion without any clicks) events.',
        inUse: cmd.noMouseHover,
        onClear: () => notifier.update(notifier.current.copyWith(noMouseHover: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.mouseSdkOptionsBlocked,
          label: o.label,
          value: cmd.noMouseHover,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noMouseHover: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--legacy-paste',
        label: 'Legacy Paste',
        description:
            'Inject computer clipboard text as a sequence of key events on Ctrl+v. This is a workaround for some devices not behaving as expected when setting the device clipboard programmatically.',
        inUse: cmd.legacyPaste,
        onClear: () => notifier.update(notifier.current.copyWith(legacyPaste: false)),
        build: (o) => CustomCheckbox(
          disabledReason: blocked,
          label: o.label,
          value: cmd.legacyPaste,
          onChanged: (val) => notifier.update(cmd.copyWith(legacyPaste: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-key-repeat',
        label: 'No Key Repeat',
        description:
            'Do not forward repeated key events when a key is held down.',
        inUse: cmd.noKeyRepeat,
        onClear: () => notifier.update(notifier.current.copyWith(noKeyRepeat: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.keyboardSdkOptionsBlocked,
          label: o.label,
          value: cmd.noKeyRepeat,
          onChanged: (val) => notifier.update(cmd.copyWith(noKeyRepeat: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--raw-key-events',
        label: 'Raw Key Events',
        description:
            'Inject key events for all input keys, and ignore text events.',
        inUse: cmd.rawKeyEvents,
        onClear: () => notifier.update(notifier.current.copyWith(rawKeyEvents: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.keyboardSdkOptionsBlocked,
          label: o.label,
          value: cmd.rawKeyEvents,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(rawKeyEvents: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--prefer-text',
        label: 'Prefer Text Injection',
        description:
            'Inject alpha characters and space as text events instead of key events. This avoids issues when combining multiple keys to enter a special character, but breaks the expected behavior of alpha keys in games (typically WASD).',
        inUse: cmd.preferText,
        onClear: () => notifier.update(notifier.current.copyWith(preferText: false)),
        build: (o) => CustomCheckbox(
          disabledReason: cmd.keyboardSdkOptionsBlocked,
          label: o.label,
          value: cmd.preferText,
          onChanged: (val) => notifier.update(cmd.copyWith(preferText: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--mouse-bind',
        label: 'Mouse Bind',
        description:
            'Configure bindings of secondary mouse buttons. Format: PRIMARY:SECONDARY (4 chars each) for right, middle, 4th, 5th button. Each char: + (forward), - (ignore), b (BACK), h (HOME), s (APP_SWITCH), n (notifications). Example: ++++:++++ forwards all secondary clicks.',
        span: 2,
        inUse: cmd.mouseBind.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(mouseBind: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          value: cmd.mouseBind.isEmpty ? null : cmd.mouseBind,
          suggestions: mouseBindOptions.keys.toList(),
          suggestionLeadingBuilder: (bind) => Tooltip(
            message: mouseBindOptions[bind],
            child: Icon(
              Icons.info_outline,
              size: 16,
              color: context.appTextSecondary,
            ),
          ),
          onChanged: (val) => notifier.update(cmd.copyWith(mouseBind: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--gamepad',
        label: 'Gamepad Mode',
        description:
            'Select how to send gamepad inputs: disabled (default), uhid (simulates physical HID gamepads with the UHID kernel module; may not work on old Android versions), or aoa (AOAv2 protocol, USB only; on Windows it may only work in OTG mode).',
        inUse: cmd.gamepadMode.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(gamepadMode: '')),
        build: (o) => CustomSearchBar(
          disabledReason: blocked,
          label: o.label,
          restrictToSuggestions: true,
          value: cmd.gamepadMode.isEmpty ? null : cmd.gamepadMode,
          suggestions: gamepadModeOptions,
          onChanged: (val) => notifier.update(cmd.copyWith(gamepadMode: val)),
          onClear: o.onClear,
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--push-target',
        label: 'Push Target',
        description:
            'Device folder that files dragged onto the scrcpy window are pushed to (e.g. /sdcard/Movies/). Default is /sdcard/Download/.',
        inUse: cmd.pushTarget.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(pushTarget: '')),
        build: (o) => CustomTextField(
          disabledReason: blocked,
          label: o.label,
          hint: '/sdcard/Download/',
          value: cmd.pushTarget,
          onChanged: (val) => notifier.update(cmd.copyWith(pushTarget: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--no-clipboard-autosync',
        label: 'No Clipboard Autosync',
        description:
            'Disable the automatic clipboard sync. By default, the computer clipboard is copied to the device before Ctrl+v, and the device clipboard is copied to the computer whenever it changes.',
        inUse: cmd.noClipboardAutosync,
        onClear: () =>
            notifier.update(notifier.current.copyWith(noClipboardAutosync: false)),
        build: (o) => CustomCheckbox(
          disabledReason: blocked,
          label: o.label,
          value: cmd.noClipboardAutosync,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(noClipboardAutosync: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.gamepad,
      title: 'Input Control',
      panelType: 'Input Control',
      panelId: 'input',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'input',
        title: 'Input Control',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        keyboardMode: '',
        mouseMode: '',
        noControl: false,
        noMouseHover: false,
        legacyPaste: false,
        noKeyRepeat: false,
        rawKeyEvents: false,
        preferText: false,
        mouseBind: '',
        gamepadMode: '',
        pushTarget: '',
        noClipboardAutosync: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'input', options: options),
        ],
      ),
    );
  }
}
