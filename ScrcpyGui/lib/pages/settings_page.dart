import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../widgets/app_snackbar.dart';
import 'package:multi_dropdown/multi_dropdown.dart';
import '../models/settings_model.dart';
import '../services/adb_service.dart';
import '../services/log_service.dart';
import '../services/settings_service.dart';
import '../services/shell_runner.dart';
import '../services/color_theme_notifier.dart';
import '../theme/app_theme.dart';
import '../theme/app_theme_colors.dart';
import '../widgets/page_header.dart';
import '../widgets/surrounding_panel.dart';
import '../widgets/directory_row.dart';
import '../widgets/panel_order_table.dart';
import '../widgets/setup_wizard_dialog.dart';
import '../widgets/custom_checkbox.dart';
import '../widgets/custom_dropdown.dart';
import '../widgets/custom_multi_dropdown.dart';
import '../widgets/ui_scale_dropdown.dart';
import 'package:provider/provider.dart';
import '../services/app_icon_controller.dart';
import '../services/app_directories.dart';
import '../services/app_icon_cache.dart';
import '../services/device_manager_service.dart';
import '../widgets/confirm_destructive.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final SettingsService _settingsService = SettingsService();
  late AppSettings _settings;
  bool _isLoading = true;

  final MultiSelectController<String> _shortcutModController =
      MultiSelectController<String>();

  final List<DropdownItem<String>> _shortcutModItems = [
    DropdownItem(label: 'lctrl', value: 'lctrl'),
    DropdownItem(label: 'rctrl', value: 'rctrl'),
    DropdownItem(label: 'lalt', value: 'lalt'),
    DropdownItem(label: 'ralt', value: 'ralt'),
    DropdownItem(label: 'lsuper', value: 'lsuper'),
    DropdownItem(label: 'rsuper', value: 'rsuper'),
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _shortcutModController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    var settings = await _settingsService.loadSettings();
    final dirs = await AppDirectories.resolve();

    final withDefaults = SettingsService.withDirectoryDefaults(settings, dirs);
    final defaultsApplied =
        withDefaults.recordingsDirectory != settings.recordingsDirectory ||
        withDefaults.downloadsDirectory != settings.downloadsDirectory ||
        withDefaults.batDirectory != settings.batDirectory ||
        withDefaults.appIconsDirectory != settings.appIconsDirectory;
    settings = withDefaults;

    if (defaultsApplied) {
      // Persist the populated defaults so other consumers see them too.
      await _settingsService.saveSettings(settings);
    }

    await _createDirectoryIfNeeded(settings.recordingsDirectory);
    await _createDirectoryIfNeeded(settings.downloadsDirectory);
    await _createDirectoryIfNeeded(settings.batDirectory);
    await _createDirectoryIfNeeded(
      AppIconCache.cachePathIn(settings.appIconsDirectory),
    );
    if (!mounted) return;

    setState(() {
      _settings = settings.copyWith(settingsDirectory: dirs.config);
      _isLoading = false;
    });

    if (settings.shortcutMod.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _shortcutModController.selectWhere(
            (item) => _settings.shortcutMod.contains(item.value),
          );
        }
      });
    }
  }

  /// Creates [path] if it is missing, logging rather than throwing.
  ///
  /// A directory can point at a drive that is no longer plugged in, and this
  /// runs before the page leaves its loading state: throwing here would strand
  /// Settings on a spinner, which is worse than a missing folder.
  Future<void> _createDirectoryIfNeeded(String path) async {
    try {
      final directory = Directory(path);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
    } catch (e) {
      LogService.error(
        'SettingsPage/createDirectory',
        'Could not create $path',
        err: e,
      );
    }
  }

  Future<void> _saveSettings() async {
    await _settingsService.saveSettings(_settings);
  }

  Future<void> _pickDirectory(Function(String) onSelected) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null) {
      setState(() {
        onSelected(result);
      });
    }
  }

  /// Accepts only a folder that contains scrcpy, keeping the old value
  /// otherwise: adb is resolved from the same folder, so a wrong one breaks
  /// both.
  Future<void> _pickScrcpyDirectory() async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result == null) return;
    final found = await AdbService.hasScrcpyIn(result);
    if (!mounted) return;
    if (!found) {
      final exeName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
      showAppSnackBar(
        context,
        'No $exeName in that folder.',
        type: AppSnackBarType.error,
      );
      return;
    }
    setState(() {
      _settings = _settings.copyWith(scrcpyDirectory: result);
    });
    await _saveSettings();
  }

  /// Points the icon cache at a new location, bringing the existing icons and
  /// labels along.
  ///
  /// Copied before the switch, because only the active cache is ever read:
  /// leaving them behind would look exactly like losing every icon. Has its own
  /// handler rather than reusing [_pickDirectory], whose callback runs inside
  /// setState and so cannot await the copy.
  Future<void> _pickAppIconsDirectory() async {
    final target = await FilePicker.platform.getDirectoryPath();
    if (target == null || p.equals(target, _settings.appIconsDirectory)) return;

    final previous = _settings.appIconsDirectory;
    await AppIconCache.copyCache(previous, target);

    // Persisted before the mounted gate: the copy already happened, so
    // returning early here would leave the duplicate on disk with the setting
    // still pointing at the old location.
    _settings = _settings.copyWith(appIconsDirectory: target);
    await _saveSettings();
    if (!mounted) return;

    setState(() {});
    showAppSnackBar(
      context,
      'App icons moved to ${AppIconCache.cachePathIn(target)}. The copies in '
      '$previous were left in place.',
      type: AppSnackBarType.info,
    );
  }

  Future<void> _openFolder(String path) async {
    if (path.isEmpty) return;

    final directory = Directory(path);
    if (!await directory.exists()) return;

    try {
      await ShellRunner.openFolder(directory.path);
    } catch (e) {
      LogService.error(
        'SettingsPage/openFolder',
        'Failed to open folder',
        err: e,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          'Failed to open folder: $e',
          type: AppSnackBarType.error,
        );
      }
    }
  }

  /// Reopens the first-run wizard, then reloads so the page shows whatever
  /// the wizard changed.
  Future<void> _runSetupAgain() async {
    await showSetupWizard(context);
    if (!mounted) return;
    await _loadSettings();
  }

  Future<void> _showResetPanelLayoutConfirmation() async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Reset panel layout?',
      message:
          'Puts the home page panels back to their default order, visibility, full width, and lock expanded, and shows every hidden option in its built-in order.\n\nNothing else changes: directories, appearance, app drawer, and every other setting stay as they are.\n\nThis action cannot be undone.',
      action: 'Reset Panel Layout',
    );

    if (confirmed) {
      await _settingsService.resetPanelLayout();
      await _loadSettings();
    }
  }

  Future<void> _showResetAllSettingsConfirmation() async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Reset everything to defaults?',
      message:
          'Puts the whole app back to how it was on a fresh install:\n• Panel layout\n• Directory paths (folders and their files are kept)\n• Appearance (theme and UI scale)\n• Functionality preferences and boot tab\n• App drawer settings\n\nThis action cannot be undone.',
      action: 'Reset Everything',
    );

    if (confirmed) {
      await _settingsService.resetAllSettings();
      await _loadSettings();
      if (!mounted) return;
      context.read<ColorThemeNotifier>().setPreset(_settings.colorPreset);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.appBackground,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      body: Column(
        children: [
          PageHeader(
            icon: Icons.settings,
            title: 'Settings',
            actions: [
              ElevatedButton.icon(
                onPressed: _runSetupAgain,
                icon: const Icon(Icons.auto_fix_high, size: 18),
                label: const Text('Run Setup Again'),
              ),
              OutlinedButton(
                onPressed: _showResetPanelLayoutConfirmation,
                style: AppTheme.destructiveOutlined,
                child: const Text('Reset Layout'),
              ),
              OutlinedButton(
                onPressed: _showResetAllSettingsConfirmation,
                style: AppTheme.destructiveOutlined,
                child: const Text('Reset Everything'),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      bool isWideScreen = constraints.maxWidth > 1400;

                      if (isWideScreen) {
                        // Three fixed columns rather than a staggered grid: App
                        // Drawer must sit under Functionality at the same width, and
                        // a staggered grid places it by height instead.
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  _buildFunctionalitySection(),
                                  const SizedBox(height: 24),
                                  _buildAppDrawerSection(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 3,
                              child: _buildUserInterfaceSection(),
                            ),
                            const SizedBox(width: 24),
                            Expanded(flex: 4, child: _buildDirectorySection()),
                          ],
                        );
                      } else {
                        return Column(
                          children: [
                            _buildFunctionalitySection(),
                            const SizedBox(height: 24),
                            _buildUserInterfaceSection(),
                            const SizedBox(height: 24),
                            _buildDirectorySection(),
                            const SizedBox(height: 24),
                            _buildAppDrawerSection(),
                          ],
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _availableBootTabs() {
    return [
      'Home',
      'Favorites',
      if (_settings.showAppDrawerTab) 'App Drawer',
      if (_settings.showBatFilesTab) 'Scripts',
    ];
  }

  String _resolvedBootTabValue() {
    final availableTabs = _availableBootTabs();
    final normalizedBootTab = _settings.bootTab == 'Bat Files'
        ? 'Scripts'
        : _settings.bootTab;

    if (availableTabs.contains(normalizedBootTab)) return normalizedBootTab;
    return 'Home';
  }

  Widget _buildFunctionalitySection() {
    return SurroundingPanel(
      icon: Icons.settings_suggest,
      title: 'Functionality',
      lockedExpanded: true,
      contentPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          CustomCheckbox(
            label: 'Open a terminal window for each scrcpy command',
            tooltip:
                'Off: scrcpy runs in the background and errors are shown in the app.',
            value: _settings.openCmdWindows,
            onChanged: (value) {
              setState(() {
                _settings = _settings.copyWith(openCmdWindows: value);
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Show Scripts tab',
            tooltip:
                'Shows the Scripts tab in the sidebar when on, hides it when off.',
            value: _settings.showBatFilesTab,
            onChanged: (value) {
              final resetBootTab =
                  !value &&
                  (_settings.bootTab == 'Scripts' ||
                      _settings.bootTab == 'Bat Files');
              setState(() {
                _settings = _settings.copyWith(
                  showBatFilesTab: value,
                  bootTab: resetBootTab ? 'Home' : null,
                );
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Show App Drawer tab',
            tooltip:
                'Shows the App Drawer tab in the sidebar when on, hides it when off.',
            value: _settings.showAppDrawerTab,
            onChanged: (value) {
              final resetBootTab = !value && _settings.bootTab == 'App Drawer';
              setState(() {
                _settings = _settings.copyWith(
                  showAppDrawerTab: value,
                  bootTab: resetBootTab ? 'Home' : null,
                );
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Show manual IP input (for wireless debugging)',
            tooltip:
                'Shows a field on Home to type a phone IP address when on, hides it when off.',
            value: _settings.showManualIpInput,
            onChanged: (value) {
              setState(() {
                _settings = _settings.copyWith(showManualIpInput: value);
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Check for updates on startup',
            tooltip:
                'Looks for a new version each time the app starts when on, never checks by itself when off.',
            value: _settings.checkForUpdatesOnStartup,
            onChanged: (value) {
              setState(() {
                _settings = _settings.copyWith(checkForUpdatesOnStartup: value);
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Enable logging',
            tooltip:
                'Records what the app does in log files and shows the Logs tab when on, records nothing when off.',
            value: _settings.loggingEnabled,
            onChanged: (value) async {
              setState(() {
                _settings = _settings.copyWith(loggingEnabled: value);
              });
              await LogService.setLoggingEnabled(value);
              await _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          CustomDropdown(
            label: 'Boot Tab',
            value: _resolvedBootTabValue(),
            items: _availableBootTabs(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _settings = _settings.copyWith(bootTab: value);
                });
                _saveSettings();
              }
            },
          ),
          const SizedBox(height: 16),
          CustomMultiDropdown(
            label: 'Shortcut Mod Key',
            items: _shortcutModItems,
            controller: _shortcutModController,
            onSelectionChange: (selected) {
              setState(() {
                _settings = _settings.copyWith(shortcutMod: selected);
              });
              _saveSettings();
            },
            tooltip:
                'Select one or more modifier keys used for scrcpy shortcuts (e.g. lctrl+rctrl). Defaults to left Alt or left Super if not set.',
          ),
        ],
      ),
    );
  }

  Widget _buildUserInterfaceSection() {
    return SurroundingPanel(
      icon: Icons.dashboard,
      title: 'User Interface',
      lockedExpanded: true,
      contentPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Builder(
            builder: (context) {
              final themeNotifier = context.watch<ColorThemeNotifier>();
              return CustomDropdown(
                label: 'Color Theme',
                value: themeNotifier.current.name,
                items: themeNotifier.presets.map((p) => p.name).toList(),
                onChanged: (value) {
                  if (value != null) {
                    context.read<ColorThemeNotifier>().setPreset(value);
                    setState(() {
                      _settings = _settings.copyWith(colorPreset: value);
                    });
                    _saveSettings();
                  }
                },
              );
            },
          ),
          const SizedBox(height: 16),
          UiScaleDropdown(
            scale: _settings.uiScale,
            onChanged: (scale) {
              setState(() {
                _settings = _settings.copyWith(uiScale: scale);
              });
              _saveSettings();
            },
          ),
          const SizedBox(height: 16),
          PanelOrderTable(
            panels: _settings.panelOrder,
            onChanged: (panels) {
              setState(() {
                _settings = _settings.copyWith(panelOrder: panels);
              });
              _saveSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppDrawerSection() {
    return SurroundingPanel(
      icon: Icons.grid_view,
      title: 'App Drawer',
      lockedExpanded: true,
      contentPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          CustomCheckbox(
            label: 'Group apps by Android category',
            tooltip:
                'Uses the category each app declares. Some apps declare an unexpected one.',
            value: context
                .read<AppIconController>()
                .appDrawerSettings
                .autoGroupByCategory,
            onChanged: (value) {
              context.read<AppIconController>().setAutoGroupByCategory(value);
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Show scripts in App Drawer',
            value: context
                .read<AppIconController>()
                .appDrawerSettings
                .showScripts,
            onChanged: (value) {
              context.read<AppIconController>().setShowScripts(value);
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          CustomCheckbox(
            label: 'Include system apps',
            value: context
                .read<AppIconController>()
                .appDrawerSettings
                .includeSystemApps,
            onChanged: (value) async {
              context.read<AppIconController>().setIncludeSystemApps(value);
              setState(() {});
              await context.read<DeviceManagerService>().reloadAllDevices();
            },
          ),
          const SizedBox(height: 24),
          Divider(color: context.appHover),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirmed = await confirmDestructive(
                      context,
                      title: 'Clear Internal Cache?',
                      message:
                          'This will delete all locally cached app icons and labels. You will need to scrape again to restore them.',
                      action: 'Clear Cache',
                    );
                    if (confirmed && mounted) {
                      await context.read<AppIconController>().clearCache();
                      if (mounted) {
                        showAppSnackBar(
                          context,
                          'App icon and label cache cleared.',
                          type: AppSnackBarType.success,
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.delete_sweep, size: 18),
                  label: const Text('Clear Internal Cache'),
                  style: AppTheme.destructiveOutlined,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Deletes local icon/label copies. Helpful if scraping failed previously.',
                    style: TextStyle(
                      color: context.appTextSecondary,
                      fontSize: 12,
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

  Widget _buildDirectorySection() {
    return SurroundingPanel(
      icon: Icons.folder,
      title: 'Directory Settings',
      lockedExpanded: true,
      contentPadding: const EdgeInsets.all(12),
      child: Column(
        children: [
          DirectoryRow(
            label: 'Scrcpy Directory',
            path: _settings.scrcpyDirectory.isEmpty
                ? '(using system PATH)'
                : _settings.scrcpyDirectory,
            onOpen: () => _openFolder(_settings.scrcpyDirectory),
            onBrowse: _pickScrcpyDirectory,
            onClear: _settings.scrcpyDirectory.isNotEmpty
                ? () {
                    setState(() {
                      _settings = _settings.copyWith(scrcpyDirectory: '');
                    });
                    _saveSettings();
                  }
                : null,
          ),
          const SizedBox(height: 16),
          DirectoryRow(
            label: 'Recordings Directory',
            path: _settings.recordingsDirectory,
            onOpen: () => _openFolder(_settings.recordingsDirectory),
            onBrowse: () => _pickDirectory((path) {
              _settings = _settings.copyWith(recordingsDirectory: path);
              _saveSettings();
            }),
          ),
          const SizedBox(height: 16),
          DirectoryRow(
            label: 'Downloads Directory',
            path: _settings.downloadsDirectory,
            onOpen: () => _openFolder(_settings.downloadsDirectory),
            onBrowse: () => _pickDirectory((path) {
              _settings = _settings.copyWith(downloadsDirectory: path);
              _saveSettings();
            }),
          ),
          const SizedBox(height: 16),
          DirectoryRow(
            label: Platform.isWindows
                ? 'Scripts Directory (.bat, .cmd)'
                : 'Scripts Directory (.sh${Platform.isMacOS ? ', .command' : ''})',
            path: _settings.batDirectory,
            onOpen: () => _openFolder(_settings.batDirectory),
            onBrowse: () => _pickDirectory((path) {
              _settings = _settings.copyWith(batDirectory: path);
              _saveSettings();
            }),
          ),
          const SizedBox(height: 16),
          DirectoryRow(
            label: 'App Icons & Labels',
            // The cache folder itself, not the location holding it, because
            // that is the folder Open should reveal and the one icons land in.
            path: AppIconCache.cachePathIn(_settings.appIconsDirectory),
            onOpen: () => _openFolder(
              AppIconCache.cachePathIn(_settings.appIconsDirectory),
            ),
            onBrowse: _pickAppIconsDirectory,
          ),
          const SizedBox(height: 16),
          DirectoryRow(
            label: 'Settings Location',
            path: _settings.settingsDirectory,
            showOpenButton: false,
            showBrowseButton: false,
          ),
        ],
      ),
    );
  }
}
