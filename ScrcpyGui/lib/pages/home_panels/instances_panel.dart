import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/scrcpy_instance_model.dart';
import '../../services/command_notifier.dart';
import '../../services/device_manager_service.dart';
import '../../services/running_instances_service.dart';
import '../../services/scrcpy_shortcut_service.dart';
import '../../theme/app_theme_colors.dart';
import '../../utils/command_executor.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/confirm_destructive.dart';
import '../../widgets/instance_card.dart';
import '../../widgets/surrounding_panel.dart';

class InstancesPanel extends StatefulWidget {
  /// Show window and the shortcut buttons; they work on Windows only, the
  /// default.
  final bool? windowControls;

  /// Injectable for tests; built from [DeviceManagerService] otherwise.
  final RunningInstancesService? service;

  const InstancesPanel({super.key, this.windowControls, this.service});

  @override
  State<InstancesPanel> createState() => _InstancesPanelState();
}

class _InstancesPanelState extends State<InstancesPanel> {
  late final RunningInstancesService _service =
      widget.service ??
      RunningInstancesService(
        devices: () => context.read<DeviceManagerService>().devices,
      );
  late final bool _windowControls = widget.windowControls ?? Platform.isWindows;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onChanged);
    _service.start();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  /// Polls only while the panel is open; a collapsed panel shows nothing.
  void _onPanelExpandedChanged(bool expanded) =>
      expanded ? _service.start() : _service.stop();

  @override
  void dispose() {
    _service.removeListener(_onChanged);
    _service.stop();
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  void _showWindow(ScrcpyInstance instance) {
    if (ScrcpyShortcutService.showWindow(instance.pid)) return;
    showAppSnackBar(
      context,
      "Couldn't show the window. It may have none (No Window), or Windows "
      'kept another app in front.',
      type: AppSnackBarType.warning,
    );
  }

  Future<void> _copy(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Command copied',
      type: AppSnackBarType.neutral,
      duration: const Duration(seconds: 2),
    );
  }

  /// scrcpy writes a new recording over a file of the same name, so
  /// running a recording command again asks first.
  Future<bool> _confirmRerun(String? recordFile, String action) async {
    if (recordFile == null) return true;
    return confirmDestructive(
      context,
      title: '$action and record over $recordFile?',
      message:
          'This command records to $recordFile. Running it again replaces '
          'that file with a new recording.',
      action: action,
    );
  }

  Future<void> _restart(ScrcpyInstance instance, String command) async {
    if (!await _confirmRerun(instance.modes.recordFile, 'Restart')) return;
    await _service.close(instance.pid);
    if (!mounted) return;
    await CommandExecutor.executeCommand(
      context,
      command,
      source: 'Instances/Restart',
    );
  }

  Future<void> _reopen(InstanceExit exit, String command) async {
    if (!await _confirmRerun(exit.recordFile, 'Reopen')) return;
    _service.dismiss(exit);
    if (!mounted) return;
    await CommandExecutor.executeCommand(
      context,
      command,
      source: 'Instances/Reopen',
    );
  }

  Future<void> _confirmCloseAll() async {
    // The poll keeps running under the dialog; close exactly what was counted.
    final targets = [
      for (final i in _service.instances)
        if (!_service.isClosing(i.pid)) i.pid,
    ];
    final count = targets.length;
    final confirmed = await confirmDestructive(
      context,
      title: 'Close all instances?',
      message:
          'This closes $count running scrcpy instance${count == 1 ? '' : 's'}.',
      action: 'Close all',
    );
    if (confirmed) await _service.closeAll(targets);
  }

  Widget _exitAlert(InstanceExit exit) {
    final command = exit.fullCommand;
    return _ExitAlert(
      exit: exit,
      onReopen: command == null ? null : () => _reopen(exit, command),
      onDismiss: () => _service.dismiss(exit),
    );
  }

  InstanceActions _actionsFor(ScrcpyInstance instance) {
    final command = instance.fullCommand;
    return InstanceActions(
      onShowWindow: () => _showWindow(instance),
      onCopy: command == null ? null : () => _copy(command),
      onRestart: command == null ? null : () => _restart(instance, command),
      onClose: () => _service.close(instance.pid),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-reads phone names whenever adb's device list changes.
    context.watch<DeviceManagerService>();
    final instances = _service.instances;
    final now = DateTime.now();
    return LayoutBuilder(
      builder: (context, constraints) => SurroundingPanel(
        panelId: 'running',
        icon: Icons.phone_android,
        title: 'Running Instances',
        panelType: 'Running Instances',
        onExpandedChanged: _onPanelExpandedChanged,
        headerActions: _headerActions(
          count: instances.length,
          narrow: constraints.maxWidth < 560,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const SizedBox(height: 6),
            for (final exit in _service.exits) _exitAlert(exit),
            if (instances.isEmpty) const _EmptyState(),
            for (final instance in instances)
              _service.isClosing(instance.pid)
                  ? ClosingCard(
                      key: ValueKey(('closing', instance.pid)),
                      name: _service.displayName(instance),
                      recordFile: instance.modes.recordFile,
                      onForceClose: () => _service.forceClose(instance.pid),
                    )
                  : InstanceCard(
                      key: ValueKey(instance.pid),
                      instance: instance,
                      name: _service.displayName(instance),
                      now: now,
                      actions: _actionsFor(instance),
                      windowControls: _windowControls,
                    ),
          ],
        ),
      ),
    );
  }

  /// The count, Close all and Refresh. [narrow] trades Close all's word
  /// for an icon.
  List<Widget> _headerActions({required int count, required bool narrow}) {
    final red = Colors.red.shade300;
    return [
      if (count > 0) ...[
        ModeChip(label: '$count running', hue: context.appPrimary),
        const SizedBox(width: 10),
        if (narrow)
          IconButton(
            onPressed: _confirmCloseAll,
            icon: const Icon(Icons.delete_sweep, size: 20),
            color: red,
            tooltip: 'Close all',
          )
        else
          OutlinedButton(
            onPressed: _confirmCloseAll,
            style: OutlinedButton.styleFrom(
              foregroundColor: red,
              side: BorderSide(color: red.withValues(alpha: 0.45)),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Close all'),
          ),
      ],
      IconButton(
        icon: const Icon(Icons.refresh, size: 20),
        tooltip: 'Refresh',
        onPressed: _service.refresh,
      ),
    ];
  }
}

/// No instances: says how to start one and offers to run the current
/// command.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<CommandNotifier>();
    final deviceManager = context.watch<DeviceManagerService>();
    final command = notifier.fullCommand;
    final blocked = notifier.conflicts.isNotEmpty
        ? 'Fix the issues listed in the Command panel first'
        : deviceManager.runBlockedReason(deviceManager.selectedDevice, command);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        spacing: 14,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: context.appPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.phone_android,
              size: 28,
              color: context.appPrimary,
            ),
          ),
          Text(
            'No mirrors running',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.appTextPrimary,
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              'Start one with Run in the Command panel. It shows up here '
              'with its shortcuts.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: context.appTextSecondary,
              ),
            ),
          ),
          Tooltip(
            message: blocked ?? '',
            child: FilledButton.icon(
              onPressed: blocked != null
                  ? null
                  : () => CommandExecutor.executeCommand(
                      context,
                      notifier.fullCommand,
                      source: 'Instances/Run',
                    ),
              icon: const Icon(Icons.play_arrow, size: 18),
              label: const Text('Run current command'),
              style: FilledButton.styleFrom(
                backgroundColor: context.appPrimary,
                foregroundColor: context.appOnPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A mirror that ended because its phone went away.
class _ExitAlert extends StatelessWidget {
  final InstanceExit exit;
  final VoidCallback? onReopen;
  final VoidCallback onDismiss;

  const _ExitAlert({
    required this.exit,
    required this.onReopen,
    required this.onDismiss,
  });

  static const _orange = Color(0xFFFF9F40);

  @override
  Widget build(BuildContext context) {
    final text = tintText(context, _orange);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tintFill(context, _orange),
          border: Border.all(color: _orange.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(Icons.warning_amber_rounded, size: 20, color: text),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    '${exit.name} closed on its own',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: text,
                    ),
                  ),
                  Text(
                    'The phone was disconnected. Plug it back in, then reopen.',
                    style: TextStyle(fontSize: 12.5, height: 1.45, color: text),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: onReopen,
                        style: FilledButton.styleFrom(
                          backgroundColor: _orange,
                          foregroundColor: const Color(0xFF2A1A08),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Reopen'),
                      ),
                      OutlinedButton(
                        onPressed: onDismiss,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: text,
                          side: BorderSide(
                            color: _orange.withValues(alpha: 0.4),
                          ),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
