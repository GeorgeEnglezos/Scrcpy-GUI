/// Scrcpy GUI - Cross-platform GUI for scrcpy
/// Author: George Englezos
/// https://github.com/GeorgeEnglezos/Scrcpy-GUI
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer_page.dart';
import 'package:scrcpy_gui_prod/pages/scripts_page.dart';
import 'package:scrcpy_gui_prod/pages/favorites_page.dart';
import 'package:scrcpy_gui_prod/pages/resources_page.dart';
import 'package:scrcpy_gui_prod/pages/shortcuts_page.dart';
import 'package:scrcpy_gui_prod/pages/settings_page.dart';
import 'package:window_manager/window_manager.dart';

import 'models/settings_model.dart';
import 'pages/home_page.dart';
import 'pages/logs_page.dart';
import 'services/app_directories.dart';
import 'services/app_icon_controller.dart';
import 'services/color_theme_notifier.dart';
import 'services/color_theme_service.dart';
import 'services/log_service.dart';
import 'services/command_notifier.dart';
import 'services/commands_service.dart';
import 'services/device_manager_service.dart';
import 'services/settings_service.dart';
import 'services/window_state_service.dart';
import 'theme/app_theme.dart';
import 'theme/app_theme_colors.dart';
import 'widgets/setup_wizard_dialog.dart';
import 'widgets/app_snackbar.dart';
import 'widgets/sidebar.dart';
import 'widgets/ui_scale.dart';
import 'services/update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize window manager for desktop
  await windowManager.ensureInitialized();

  // Load settings before showing the window, which restores its saved geometry
  final settingsService = SettingsService();
  final settings = await settingsService.loadSettings();

  // Initialize logging (must be after loadSettings, depends on currentSettings
  // being populated, and before anything that logs)
  await LogService.init();

  final appDrawerSettings = await settingsService.loadAppDrawerSettings();
  // Loaded here so a damaged commands.json is reported at startup.
  await CommandsService().loadCommands();

  final windowStateService = WindowStateService(settingsService);
  await windowStateService.showWindow();
  windowStateService.startTracking();

  // Load color presets and resolve the active preset
  final colorPresets = await ColorThemeService.loadPresets();
  final colorThemeNotifier = ColorThemeNotifier(
    presets: colorPresets,
    selectedName: settings.colorPreset,
  );

  // Devices load in the background: adb, package and codec queries can take
  // seconds and the window must paint first.
  final deviceManager = DeviceManagerService();
  unawaited(deviceManager.initialize());

  // Initialize CommandNotifier: unified state for the new architecture
  final commandNotifier = CommandNotifier(
    appRecordingsDirectory: (await AppDirectories.resolve()).recordings,
  );
  commandNotifier.setDeviceManager(deviceManager);
  commandNotifier.loadDefault();

  final iconController = AppIconController(
    appDrawerSettings: appDrawerSettings,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<DeviceManagerService>.value(
          value: deviceManager,
        ),
        ChangeNotifierProvider<CommandNotifier>.value(value: commandNotifier),
        ChangeNotifierProvider<AppIconController>.value(value: iconController),
        ChangeNotifierProvider<ColorThemeNotifier>.value(value: colorThemeNotifier),
        ChangeNotifierProvider<LogService>.value(value: LogService.instance),
      ],
      child: ScrcpyGuiApp(settings: settings),
    ),
  );
}

/// Main application widget: the sidebar and the page it selects.
///
/// The initial page is determined by the [settings.bootTab] preference.
class ScrcpyGuiApp extends StatefulWidget {
  /// Application settings loaded from persistent storage
  final AppSettings settings;

  const ScrcpyGuiApp({super.key, required this.settings});

  @override
  State<ScrcpyGuiApp> createState() => _ScrcpyGuiAppState();
}

class _ScrcpyGuiAppState extends State<ScrcpyGuiApp> {
  /// Index into [pages]; which page that is depends on the visible tabs.
  late int selectedIndex;
  late AppSettings _currentSettings;
  UpdateService? _updateResult;
  bool _hideBanner = false;
  String? _version;

  /// A context under [MaterialApp] for the startup snackbar.
  final _shellKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _currentSettings = widget.settings;
    selectedIndex = _getInitialTabIndex();
    SettingsService().appSettingsNotifier.addListener(_onSettingsChanged);
    _checkUpdateOnStartup();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showLoadWarnings());
  }

  /// Tells the user, once, about settings or command files that were damaged
  /// at startup. Shown from the shell so it appears whatever the boot tab.
  void _showLoadWarnings() {
    final warnings = SettingsService().takeLoadWarnings();
    final shellContext = _shellKey.currentContext;
    if (shellContext == null || warnings.isEmpty) return;
    showAppSnackBar(
      shellContext,
      warnings.join('\n'),
      type: AppSnackBarType.warning,
      duration: const Duration(seconds: 10),
    );
  }

  @override
  void dispose() {
    SettingsService().appSettingsNotifier.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    final newSettings = SettingsService.currentSettings;
    if (newSettings == null || !mounted) return;

    final tabsVisibilityChanged =
        newSettings.showBatFilesTab != _currentSettings.showBatFilesTab ||
        newSettings.showAppDrawerTab != _currentSettings.showAppDrawerTab ||
        newSettings.loggingEnabled != _currentSettings.loggingEnabled;

    int newIndex = selectedIndex;
    if (tabsVisibilityChanged) {
      final currentTabs = _visibleTabLabelsFor(_currentSettings);
      final label = selectedIndex < currentTabs.length
          ? currentTabs[selectedIndex]
          : 'Home';
      final newTabs = _visibleTabLabelsFor(newSettings);
      final idx = newTabs.indexOf(label);
      newIndex = idx >= 0 ? idx : 0;
    }

    setState(() {
      _currentSettings = newSettings;
      selectedIndex = newIndex;
    });
  }

  Future<void> _checkUpdateOnStartup() async {
    if (!_currentSettings.checkForUpdatesOnStartup) return;

    // Small delay to allow app to settle
    await Future.delayed(const Duration(seconds: 2));

    final updateResult = await UpdateService.checkForUpdate();

    if (mounted &&
        updateResult.shouldOffer(_currentSettings.skippedUpdateVersion)) {
      setState(() {
        _updateResult = updateResult;
      });
    }
  }

  void _skipUpdateVersion() {
    final version = _updateResult?.latestVersion;
    if (version == null) return;
    setState(() => _hideBanner = true);
    // The cached settings, not _currentSettings: window geometry is saved
    // without notifying, so _currentSettings can hold a stale windowState.
    final settings = SettingsService.currentSettings ?? _currentSettings;
    SettingsService().saveSettings(
      settings.copyWith(skippedUpdateVersion: version),
    );
  }

  int _getInitialTabIndex() {
    final visibleTabs = _visibleTabLabelsFor(_currentSettings);
    final normalizedBootTab = _normalizeBootTab(_currentSettings.bootTab);
    final index = visibleTabs.indexOf(normalizedBootTab);
    return index >= 0 ? index : 0;
  }

  String _normalizeBootTab(String bootTab) {
    // Legacy support for older persisted value.
    if (bootTab == 'Bat Files') return 'Scripts';
    return bootTab;
  }

  List<String> _visibleTabLabelsFor(AppSettings settings) {
    return [
      'Home',
      'Favorites',
      if (settings.showAppDrawerTab) 'App Drawer',
      if (settings.showBatFilesTab) 'Scripts',
      'Resources',
      'Shortcuts',
      if (settings.loggingEnabled) 'Logs',
      'Settings',
    ];
  }

  /// Pages in the same order as [_visibleTabLabelsFor].
  List<Widget> get pages => [
    HomePage(
      onNavigateToSettings: () {
        final tabs = _visibleTabLabelsFor(_currentSettings);
        final idx = tabs.indexOf('Settings');
        if (idx >= 0) setState(() => selectedIndex = idx);
      },
    ),
    const FavoritesPage(),
    if (_currentSettings.showAppDrawerTab) const AppDrawerPage(),
    if (_currentSettings.showBatFilesTab) const ScriptsPage(),
    const ResourcesPage(),
    const ShortcutsPage(),
    if (_currentSettings.loggingEnabled) const LogsPage(),
    const SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final preset = context.watch<ColorThemeNotifier>().current;
    return MaterialApp(
      title: 'Scrcpy GUI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(preset.primary, fieldBorder: preset.fieldBorder),
      darkTheme: AppTheme.dark(preset.primary, fieldBorder: preset.fieldBorder),
      themeMode: preset.brightness == 'dark'
          ? ThemeMode.dark
          : ThemeMode.light,
      // child is non-null because home is always provided below; MaterialApp
      // only passes null to builder when it has no route to render.
      builder: (context, child) => UiScale(
        scale: _currentSettings.uiScale,
        child: child!,
      ),
      home: SetupWizardGate(
        enabled: !_currentSettings.setupCompleted,
        child: Scaffold(
          key: _shellKey,
          body: Row(
            children: [
              // Vertical navigation sidebar
              Sidebar(
                selectedIndex: selectedIndex,
                showBatFilesTab: _currentSettings.showBatFilesTab,
                showAppDrawerTab: _currentSettings.showAppDrawerTab,
                showLogsTab: _currentSettings.loggingEnabled,
                version: _version,
                onItemSelected: (index) {
                  final notifier = Provider.of<CommandNotifier>(
                    context,
                    listen: false,
                  );
                  if (selectedIndex == 0 && index != 0) {
                    notifier.reset();
                  } else if (index == 0 && selectedIndex != 0) {
                    notifier.loadDefault();
                  }
                  setState(() => selectedIndex = index);
                },
              ),
              // Main content area with animated page transitions
              Expanded(
                child: Column(
                  children: [
                    if (_updateResult != null && !_hideBanner)
                      _buildUpdateBanner(context),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: pages[selectedIndex],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpdateBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
      decoration: BoxDecoration(
        color: context.appPrimary.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: context.appPrimary.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.appPrimary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.update, color: context.appPrimary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  'Update Available',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: context.appPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'v${_updateResult!.latestVersion}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: context.appPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: () =>
                UpdateService.launchReleasePage(_updateResult?.downloadUrl),
            child: const Text('Download Update'),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: _skipUpdateVersion,
            child: const Text('Skip this version'),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => setState(() => _hideBanner = true),
            icon: Icon(
              Icons.close,
              color: context.appTextSecondary,
              size: 20,
            ),
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}
