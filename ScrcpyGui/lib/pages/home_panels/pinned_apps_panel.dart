import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/app_icon_cache.dart';
import '../../services/app_icon_controller.dart';
import '../../services/command_notifier.dart';
import '../../services/command_rules.dart';
import '../../services/device_manager_service.dart';
import '../../theme/app_theme_colors.dart';
import '../../utils/command_executor.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/surrounding_panel.dart';
import '../app_drawer/app_drawer_tiles.dart';

/// A bit larger than the App Drawer's 110, as Home shows only a few pins.
const _kMinTileWidth = 130.0;
const _kTileSpacing = 8.0;

/// The App Drawer's pinned apps; a click runs Home's options with
/// `--start-app` for that app.
class PinnedAppsPanel extends StatefulWidget {
  const PinnedAppsPanel({super.key});

  @override
  State<PinnedAppsPanel> createState() => _PinnedAppsPanelState();
}

class _PinnedAppsPanelState extends State<PinnedAppsPanel> {
  final Map<String, String> _labels = {};
  final Map<String, File> _icons = {};
  late final DeviceManagerService _deviceManager;
  late final AppIconController _controller;
  List<String> _loadedFavorites = const [];

  @override
  void initState() {
    super.initState();
    _deviceManager = context.read<DeviceManagerService>();
    _controller = context.read<AppIconController>();
    _deviceManager.selectedDeviceNotifier.addListener(_load);
    _deviceManager.packagesReloadedTick.addListener(_load);
    _controller.addListener(_onControllerChanged);
    _load();
  }

  @override
  void dispose() {
    _deviceManager.selectedDeviceNotifier.removeListener(_load);
    _deviceManager.packagesReloadedTick.removeListener(_load);
    _controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!listEquals(
      _controller.appDrawerSettings.favorites,
      _loadedFavorites,
    )) {
      _load();
    }
  }

  /// Reads labels and cached icons for the pinned apps from disk.
  /// AppIconController.loadForDevice is not used: it clears the App Drawer's
  /// maps and cancels its fetches.
  Future<void> _load() async {
    final favorites = _controller.appDrawerSettings.favorites;
    _loadedFavorites = favorites;
    final id = _deviceManager.selectedDevice;
    final info = id == null ? null : DeviceManagerService.devicesInfo[id];
    if (info == null) return;
    final pinned = favorites.where(info.packages.contains).toList();
    if (pinned.isEmpty) return;

    final cachedLabels = await AppIconCache.loadCachedLabels();
    final icons = await Future.wait(
      pinned.map(AppIconCache.getCachedIconIfExists),
    );
    if (!mounted) return;
    setState(() {
      for (final (i, pkg) in pinned.indexed) {
        // Device labels fall back to the package name until resolved.
        final fromDevice = info.packageLabels[pkg];
        final label =
            fromDevice != null && fromDevice.isNotEmpty && fromDevice != pkg
            ? fromDevice
            : cachedLabels[pkg];
        if (label != null && label.isNotEmpty && label != pkg) {
          _labels[pkg] = label;
        }
        final icon = icons[i];
        if (icon != null) _icons[pkg] = icon;
      }
    });
  }

  String _labelFor(String pkg) {
    final fromController = _controller.labels[pkg];
    return _labels[pkg] ??
        (fromController != null && fromController.isNotEmpty
            ? fromController
            : pkg);
  }

  File? _iconFor(String pkg) {
    final fromController = _controller.icons[pkg];
    // An empty path is the controller's "looked up, no icon" marker.
    return _icons[pkg] ??
        (fromController?.path.isEmpty == true ? null : fromController);
  }

  void _launch(String pkg) {
    final notifier = context.read<CommandNotifier>();
    final options = notifier.current.copyWith(selectedPackage: pkg);
    final command = notifier.commandFor(options);
    final blocked =
        _deviceManager.runBlockedReason(
          _deviceManager.selectedDevice,
          command,
        ) ??
        commandConflicts(options).firstOrNull;
    if (blocked != null) {
      showAppSnackBar(context, blocked, type: AppSnackBarType.error);
      return;
    }
    CommandExecutor.executeCommand(
      context,
      command,
      source: 'PinnedAppsPanel/Run',
    );
  }

  @override
  Widget build(BuildContext context) {
    final dm = context.watch<DeviceManagerService>();
    final controller = context.watch<AppIconController>();
    final id = dm.selectedDevice;
    final onDevice = id == null
        ? null
        : DeviceManagerService.devicesInfo[id]?.packages;
    final pinned = onDevice == null
        ? const <String>[]
        : controller.appDrawerSettings.favorites
              .where(
                (pkg) => onDevice.contains(pkg) && !controller.isHidden(pkg),
              )
              .toList();

    return SurroundingPanel(
      title: 'Pinned Apps',
      icon: Icons.push_pin,
      panelType: 'Pinned Apps',
      panelId: 'pinned',
      child: Padding(
        padding: const EdgeInsets.only(top: 20),
        child: pinned.isEmpty
            ? Text(
                'Pin apps in the App Drawer to launch them here.',
                style: TextStyle(color: context.appTextSecondary, fontSize: 14),
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final perRow =
                      ((width + _kTileSpacing) /
                              (_kMinTileWidth + _kTileSpacing))
                          .floor()
                          .clamp(1, 12);
                  // Floored so rounding never pushes a row's last tile down.
                  final tileWidth =
                      ((width - _kTileSpacing * (perRow - 1)) / perRow)
                          .floorToDouble();
                  return Wrap(
                    alignment: WrapAlignment.center,
                    spacing: _kTileSpacing,
                    runSpacing: _kTileSpacing,
                    children: [
                      for (final pkg in pinned)
                        SizedBox(
                          width: tileWidth,
                          height: tileWidth,
                          child: AppTile(
                            key: ValueKey(pkg),
                            packageName: pkg,
                            label: _labelFor(pkg),
                            iconFile: _iconFor(pkg),
                            iconLoading: false,
                            tileWidth: tileWidth,
                            isFavorite: false,
                            onTap: () => _launch(pkg),
                          ),
                        ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
