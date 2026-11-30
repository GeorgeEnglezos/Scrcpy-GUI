import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/command_panel.dart';
import '../../widgets/surrounding_panel.dart';
import '../../services/command_notifier.dart';
import '../../services/device_manager_service.dart';
import '../../services/adb_service.dart';
import '../../utils/command_executor.dart';
import '../../services/commands_service.dart';
import '../../services/log_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_constants.dart';
import '../../theme/app_theme_colors.dart';
import 'package:provider/provider.dart';

class CommandActionsPanel extends StatefulWidget {
  final VoidCallback? onFavorite;

  const CommandActionsPanel({
    super.key,
    this.onFavorite,
  });

  @override
  State<CommandActionsPanel> createState() => _CommandActionsPanelState();
}

class _CommandActionsPanelState extends State<CommandActionsPanel> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController(
    text: '5555',
  );
  bool _isConnecting = false;

  @override
  void initState() {
    super.initState();
    _ipController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CommandNotifier>(
      builder: (context, commandNotifier, _) {
        final command = commandNotifier.fullCommand;
        final displayCmd = commandNotifier.displayCommand;
        final conflicts = commandNotifier.conflicts;
        final canRun = conflicts.isEmpty;
        const blockedTip = 'Fix the issues listed above first';

        return SurroundingPanel(
          icon: Icons.terminal,
          title: 'Command',
          panelType: 'Default',
          panelId: 'actions',
          showButton: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              CommandPanel(
                command: command,
                displayCommand: displayCmd,
                showDelete: false,
                downloadEnabled: canRun,
                onDownload: () =>
                    CommandExecutor.generateScript(context, command),
              ),
              if (!canRun) ...[
                const SizedBox(height: 8),
                _ConflictList(conflicts: conflicts),
              ],
              const SizedBox(height: 12),
              Consumer<DeviceManagerService>(
                builder: (context, deviceManager, _) {
                  final devices =
                      DeviceManagerService.devicesInfo.values.toList();
                  final rawSelected = deviceManager.selectedDevice;
                  final selected = (rawSelected != null &&
                          devices.any((d) => d.deviceId == rawSelected))
                      ? rawSelected
                      : null;
                  final isDeviceSelected =
                      selected != null && selected.isNotEmpty;
                  final isDropdownEnabled = devices.length > 1;

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final bool showIpField =
                          SettingsService.currentSettings?.showManualIpInput ??
                          false;
                      final bool showDivider =
                          constraints.maxWidth > (showIpField ? 677 : 535);

                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 170),
                            // FormField variant so the field picks up the app's
                            // InputDecorationTheme; a bare DropdownButton is not
                            // an InputDecorator and would keep Material's
                            // underline next to the outlined IP/port fields.
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: selected,
                              style: TextStyle(color: context.appTextPrimary, fontSize: kFontSize),
                              dropdownColor: context.appSurface,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: context.appInputFill,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: kRowHorizontalPadding,
                                  vertical: kRowVerticalPadding / 2,
                                ),
                              ),
                              hint: Text(
                                'Select Device',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: context.appTextSecondary, fontSize: kFontSize),
                              ),
                              items: devices.map((device) {
                                return DropdownMenuItem<String>(
                                  value: device.deviceId,
                                  child: Text(
                                    device.deviceId,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: context.appTextPrimary, fontSize: kFontSize),
                                  ),
                                );
                              }).toList(),
                              onChanged: isDropdownEnabled
                                  ? (value) {
                                      if (value != null) {
                                        deviceManager.selectedDevice = value;
                                      }
                                    }
                                  : null,
                            ),
                          ),
                          IconButton(
                            onPressed: canRun
                                ? () => CommandExecutor.executeCommand(
                                      context,
                                      command,
                                      source: 'CommandPanel/Run',
                                    )
                                : null,
                            icon: const Icon(Icons.play_arrow, size: 22),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.runGreen,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade300,
                              disabledForegroundColor: Colors.grey.shade500,
                              padding: const EdgeInsets.all(12),
                              elevation: 2,
                              shadowColor:
                                  AppColors.runGreen.withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            tooltip: canRun ? 'Run Command' : blockedTip,
                          ),
                          IconButton(
                            onPressed: canRun
                                ? (widget.onFavorite ??
                                    () => _favoriteCommand(context, command))
                                : null,
                            icon: const Icon(Icons.favorite, size: 22),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.favoriteRed,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade300,
                              disabledForegroundColor: Colors.grey.shade500,
                              padding: const EdgeInsets.all(12),
                              elevation: 2,
                              shadowColor: AppColors.favoriteRed
                                  .withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            tooltip: canRun ? 'Add to Favorites' : blockedTip,
                          ),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (showDivider)
                                Container(
                                  height: 40,
                                  width: 1,
                                  color: context.appDivider,
                                ),
                              if (showIpField)
                                SizedBox(
                                  width: 130,
                                  child: TextField(
                                    controller: _ipController,
                                    style: TextStyle(color: context.appTextSecondary, fontSize: kFontSize, fontWeight: FontWeight.w500),
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: context.appInputFill,
                                      labelText: 'IP (optional)',
                                      hintText: '192.168.1.x',
                                      labelStyle: TextStyle(color: context.appTextSecondary, fontSize: kLabelFontSize, fontWeight: FontWeight.w500),
                                      floatingLabelStyle: TextStyle(color: context.appPrimary, fontSize: kLabelFontSize - 1, fontWeight: FontWeight.w500),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: kRowHorizontalPadding,
                                        vertical: kRowVerticalPadding / 2,
                                      ),
                                    ),
                                    keyboardType: TextInputType.text,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[\d.]'),
                                      ),
                                      LengthLimitingTextInputFormatter(15),
                                    ],
                                  ),
                                ),
                              SizedBox(
                                width: 100,
                                child: TextField(
                                  controller: _portController,
                                  style: TextStyle(color: context.appTextSecondary, fontSize: kFontSize, fontWeight: FontWeight.w500),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: context.appInputFill,
                                    labelText: 'Port',
                                    hintText: '5555',
                                    labelStyle: TextStyle(color: context.appTextSecondary, fontSize: kLabelFontSize, fontWeight: FontWeight.w500),
                                    floatingLabelStyle: TextStyle(color: context.appPrimary, fontSize: kLabelFontSize - 1, fontWeight: FontWeight.w500),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: kRowHorizontalPadding,
                                      vertical: kRowVerticalPadding / 2,
                                    ),
                                  ),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(5),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  final effectiveIp = showIpField
                                      ? _ipController.text.trim()
                                      : '';
                                  final canConnect =
                                      (isDeviceSelected ||
                                          effectiveIp.isNotEmpty) &&
                                      !_isConnecting;
                                  if (!canConnect) return null;
                                  return () => _connectWirelessly(
                                        context,
                                        selected ?? '',
                                      );
                                }(),
                                icon: const Icon(Icons.wifi, size: 22),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.connectGreen,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      Colors.grey.shade300,
                                  disabledForegroundColor:
                                      Colors.grey.shade500,
                                  padding: const EdgeInsets.all(12),
                                  elevation: 2,
                                  shadowColor: AppColors.connectGreen
                                      .withValues(alpha: 0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                tooltip: () {
                                  final ip = showIpField
                                      ? _ipController.text.trim()
                                      : '';
                                  if (isDeviceSelected && ip.isNotEmpty) {
                                    return 'USB + IP: enables TCP/IP on the USB device then connects to $ip';
                                  } else if (ip.isNotEmpty) {
                                    return 'Direct connect to $ip using the entered port';
                                  } else if (isDeviceSelected) {
                                    return 'Auto-detect: enables TCP/IP on the USB device and connects wirelessly';
                                  }
                                  return 'Connect wirelessly\n\n'
                                      'Via USB device (1-click): select the device you want to connect wirelessly\n'
                                      'from the dropdown and the connection will be done automatically\n\n'
                                      'Via Wireless Debugging (Android 11+ - Manual approach):\n'
                                      '  0. If not enabled from the settings, enable the manual IP input\n'
                                      '  1. Developer Options → Wireless Debugging → Enable\n'
                                      '  2. Enter the IPv4 address of your device\n'
                                      '  3. Enter the port shown on the Wireless Debugging screen (not 5555)\n'
                                      '  4. Press this button';
                                }(),
                              ),
                              IconButton(
                                onPressed: isDeviceSelected
                                    ? () =>
                                        _stopConnection(context, selected)
                                    : null,
                                icon: const Icon(Icons.close, size: 22),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.stopRed,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      Colors.grey.shade300,
                                  disabledForegroundColor:
                                      Colors.grey.shade500,
                                  padding: const EdgeInsets.all(12),
                                  elevation: 2,
                                  shadowColor: AppColors.stopRed
                                      .withValues(alpha: 0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                tooltip: 'Stop Connection',
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _favoriteCommand(BuildContext context, String command) async {
    LogService.info('CommandPanel/Favorite', 'cmd=$command');
    final commandsService = CommandsService();
    await commandsService.addToFavorites(command);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to favorites: $command'),
        backgroundColor: AppColors.favoriteRed,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _connectWirelessly(
      BuildContext context, String deviceId) async {
    final showIp = SettingsService.currentSettings?.showManualIpInput ?? false;
    final ip = showIp ? _ipController.text.trim() : '';
    final port = _portController.text.trim();
    LogService.info(
      'CommandPanel/ConnectWireless',
      'device=${LogService.sanitizeDevice(deviceId)} ip=${ip.isEmpty ? '(auto)' : '[redacted]'} port=[redacted]',
    );

    final portNum = int.tryParse(port);
    if (portNum == null || portNum < 1 || portNum > 65535) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        port.isEmpty
            ? 'Port number cannot be empty'
            : 'Invalid port number: $port',
        type: AppSnackBarType.error,
      );
      return;
    }

    if (ip.isEmpty && deviceId.contains(':')) {
      LogService.warning(
          'CommandPanel/ConnectWireless', 'Device is already wireless');
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Device is already connected wirelessly. Disconnect first to reconnect.',
        type: AppSnackBarType.warning,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    setState(() => _isConnecting = true);

    final bool hasUsbDevice = deviceId.isNotEmpty && !deviceId.contains(':');
    final bool isPureDirectConnect = ip.isNotEmpty && !hasUsbDevice;

    if (!context.mounted) return;
    showAppSnackBar(
      context,
      isPureDirectConnect
          ? 'Connecting to $ip:$portNum...'
          : 'Setting up wireless connection...',
      duration: const Duration(seconds: 2),
    );

    try {
      final Map<String, dynamic> result;

      if (ip.isNotEmpty && hasUsbDevice) {
        result = await AdbService.setupWirelessConnection(
          deviceId, portNum, ipAddress: ip,
        ).timeout(
          const Duration(seconds: 15),
          onTimeout: () => {
            'success': false,
            'message': 'Connection timed out. Check USB connection and try again.',
          },
        );
      } else if (ip.isNotEmpty) {
        final ipError = AdbService.validateIpAddress(ip);
        if (ipError != null) {
          result = {'success': false, 'message': ipError};
        } else {
          final connectResult = await AdbService.connectWireless(
            ip, portNum,
          ).timeout(const Duration(seconds: 15), onTimeout: () => 'timeout');
          final success = connectResult.contains('connected') ||
              connectResult.contains('already connected');
          result = {
            'success': success,
            'message': success
                ? 'Connected to $ip:$portNum'
                : connectResult == 'timeout'
                    ? 'Connection timed out. Make sure the device is reachable at $ip.'
                    : 'Connection failed: $connectResult',
          };
        }
      } else {
        result = await AdbService.setupWirelessConnection(
          deviceId, portNum,
        ).timeout(
          const Duration(seconds: 15),
          onTimeout: () => {
            'success': false,
            'message': 'Connection timed out. Check USB connection and try again.',
          },
        );
      }

      if (!context.mounted) return;

      final success = result['success'] == true;
      final message = result['message']?.toString() ?? 'Unknown error';

      if (success) {
        LogService.info('CommandPanel/ConnectWireless',
            'Connected: ${LogService.sanitizeMessage(message)}');
      } else {
        LogService.warning('CommandPanel/ConnectWireless',
            'Failed: ${LogService.sanitizeMessage(message)}');
      }

      showAppSnackBar(
        context,
        message,
        type: success ? AppSnackBarType.success : AppSnackBarType.error,
      );

      if (success && !isPureDirectConnect) {
        Future.delayed(const Duration(seconds: 4), () {
          if (!context.mounted) return;
          showAppSnackBar(
            context,
            'You can now disconnect the USB cable. Wireless device should appear in the device list.',
            type: AppSnackBarType.success,
            duration: const Duration(seconds: 5),
          );
        });
      }
    } catch (e) {
      LogService.error('CommandPanel/ConnectWireless', 'Unexpected error',
          err: e);
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Error setting up wireless connection: $e',
        type: AppSnackBarType.error,
      );
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _stopConnection(
      BuildContext context, String deviceId) async {
    LogService.info('CommandPanel/StopConnection',
        'device=${LogService.sanitizeDevice(deviceId)}');
    if (!deviceId.contains(':')) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Selected device is not a wireless connection',
        type: AppSnackBarType.warning,
      );
      return;
    }

    if (!context.mounted) return;
    showAppSnackBar(
      context,
      'Disconnecting wireless connection...',
      duration: const Duration(seconds: 1),
    );

    final result = await AdbService.disconnectWireless(deviceId);

    if (!context.mounted) return;

    final success = result['success'] == true;
    final message = result['message']?.toString() ?? 'Unknown error';

    if (success) {
      LogService.info('CommandPanel/StopConnection',
          'Disconnected: ${LogService.sanitizeMessage(message)}');
    } else {
      LogService.warning('CommandPanel/StopConnection',
          'Failed: ${LogService.sanitizeMessage(message)}');
    }

    showAppSnackBar(
      context,
      message,
      type: success ? AppSnackBarType.success : AppSnackBarType.error,
      duration: const Duration(seconds: 2),
    );
  }
}

/// Options scrcpy would reject, shown under the command preview.
class _ConflictList extends StatelessWidget {
  final List<String> conflicts;

  const _ConflictList({required this.conflicts});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final message in conflicts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline,
                      size: 16, color: AppColors.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      style: TextStyle(
                        color: context.appTextPrimary,
                        fontSize: kFontSize,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
