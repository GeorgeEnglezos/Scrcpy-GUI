/// Network connection settings panel for TCP/IP and tunnel configuration.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/command_notifier.dart';
import '../../widgets/custom_checkbox.dart';
import '../../widgets/custom_textinput.dart';
import '../../widgets/panel_options.dart';
import '../../widgets/surrounding_panel.dart';

class NetworkConnectionPanel extends StatefulWidget {
  const NetworkConnectionPanel({super.key});

  @override
  State<NetworkConnectionPanel> createState() => _NetworkConnectionPanelState();
}

class _NetworkConnectionPanelState extends State<NetworkConnectionPanel> {
  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<CommandNotifier>(context);
    final cmd = notifier.current;

    final options = [
      PanelOption(
        flag: '--tcpip',
        label: 'Connect over TCP/IP',
        description:
            'Configure the TCP/IP (wireless) connection automatically. With the device on USB, scrcpy finds its IP address and adb port, enables TCP/IP mode if necessary, then connects before starting.',
        inUse: cmd.tcpip,
        onClear: () => notifier.update(notifier.current.copyWith(tcpip: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.tcpip,
          onChanged: (val) => notifier.update(cmd.copyWith(tcpip: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '(tcpip address)',
        label: 'TCP/IP Address (optional)',
        description:
            'For a device that already listens for adb connections, e.g. 192.168.1.1 or 192.168.1.1:5555 (default port is 5555). Prefix with + to force a reconnection: +192.168.1.1.',
        inUse: cmd.tcpipAddress.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(tcpipAddress: '')),
        build: (o) => CustomTextField(
          disabledReason: cmd.tcpipAddressBlocked,
          label: o.label,
          value: cmd.tcpipAddress,
          onChanged: (val) => notifier.update(cmd.copyWith(tcpipAddress: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--select-tcpip',
        label: 'Select TCP/IP Device',
        description: 'Use TCP/IP device (if there is exactly one, like adb -e).',
        inUse: cmd.selectTcpip,
        onClear: () => notifier.update(notifier.current.copyWith(selectTcpip: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.selectTcpip,
          onChanged: (val) => notifier.update(cmd.copyWith(selectTcpip: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--tunnel-host',
        label: 'SSH Tunnel Host',
        description:
            'Set the IP address of the adb tunnel to reach the scrcpy server. This option automatically enables --force-adb-forward. Default is localhost.',
        inUse: cmd.tunnelHost.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(tunnelHost: '')),
        build: (o) => CustomTextField(
          label: o.label,
          value: cmd.tunnelHost,
          onChanged: (val) => notifier.update(cmd.copyWith(tunnelHost: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--tunnel-port',
        label: 'SSH Tunnel Port',
        description:
            'Set the TCP port of the adb tunnel to reach the scrcpy server. This option automatically enables --force-adb-forward. Default is 0 (not forced).',
        inUse: cmd.tunnelPort.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(tunnelPort: '')),
        build: (o) => CustomTextField(
          label: o.label,
          inputFormatters: CustomTextField.digitsOnly,
          value: cmd.tunnelPort,
          onChanged: (val) => notifier.update(cmd.copyWith(tunnelPort: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--select-usb',
        label: 'Select USB Device',
        description:
            'Use the device connected over USB (if there is exactly one, like adb -d).',
        inUse: cmd.selectUsb,
        onClear: () => notifier.update(notifier.current.copyWith(selectUsb: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.selectUsb,
          onChanged: (val) => notifier.update(cmd.copyWith(selectUsb: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--port',
        label: 'Client Port',
        description:
            'TCP port, or port range as first:last, the computer listens on for the scrcpy server (also used for the adb forward tunnel). Default is 27183:27199.',
        inUse: cmd.port.isNotEmpty,
        onClear: () => notifier.update(notifier.current.copyWith(port: '')),
        build: (o) => CustomTextField(
          label: o.label,
          hint: '27183:27199',
          value: cmd.port,
          onChanged: (val) => notifier.update(cmd.copyWith(port: val)),
          tooltip: o.description,
        ),
      ),
      PanelOption(
        flag: '--kill-adb-on-close',
        label: 'Kill ADB on Close',
        description: 'Stop adb when scrcpy closes.',
        inUse: cmd.killAdbOnClose,
        onClear: () => notifier.update(notifier.current.copyWith(killAdbOnClose: false)),
        build: (o) => CustomCheckbox(
          label: o.label,
          value: cmd.killAdbOnClose,
          onChanged: (val) =>
              notifier.update(cmd.copyWith(killAdbOnClose: val)),
          tooltip: o.description,
        ),
      ),
    ];

    return SurroundingPanel(
      icon: Icons.wifi,
      title: 'Network/Connection',
      panelType: 'Network/Connection',
      panelId: 'network',
      onEditOptions: () => showPanelOptionsDialog(
        context,
        panelId: 'network',
        title: 'Network/Connection',
        options: options,
      ),
      onSaveDefaultPressed: () => notifier.saveDefault(),
      clearedCommand: cmd.copyWith(
        tcpip: false,
        tcpipAddress: '',
        selectTcpip: false,
        tunnelHost: '',
        tunnelPort: '',
        selectUsb: false,
        port: '',
        killAdbOnClose: false,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          PanelOptionGrid(panelId: 'network', options: options),
        ],
      ),
    );
  }
}
