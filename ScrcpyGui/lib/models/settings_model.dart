import 'dart:convert';

import 'scrcpy_command.dart';

class PanelSettings {
  /// The Command panel holds Run, so it cannot be hidden.
  static const alwaysShownId = 'actions';

  final String id;
  final bool visible;
  final bool isFullWidth;
  final bool lockedExpanded;
  final String displayName;

  /// Ids of the options the user hid inside this panel.
  final List<String> hiddenOptions;

  /// Option ids in the order the user dragged them into; empty keeps the
  /// built-in order.
  final List<String> optionOrder;

  const PanelSettings({
    required this.id,
    this.visible = true,
    this.isFullWidth = false,
    this.lockedExpanded = false,
    required this.displayName,
    this.hiddenOptions = const [],
    this.optionOrder = const [],
  });

  PanelSettings copyWith({
    bool? visible,
    bool? isFullWidth,
    bool? lockedExpanded,
    String? displayName,
    List<String>? hiddenOptions,
    List<String>? optionOrder,
  }) {
    return PanelSettings(
      id: id,
      visible: visible ?? this.visible,
      isFullWidth: isFullWidth ?? this.isFullWidth,
      lockedExpanded: lockedExpanded ?? this.lockedExpanded,
      displayName: displayName ?? this.displayName,
      hiddenOptions: hiddenOptions ?? this.hiddenOptions,
      optionOrder: optionOrder ?? this.optionOrder,
    );
  }

  factory PanelSettings.fromJson(Map<String, dynamic> json) {
    return PanelSettings(
      id: json['id'] as String,
      visible: json['visible'] as bool? ?? true,
      isFullWidth: json['isFullWidth'] as bool? ?? false,
      lockedExpanded: json['lockedExpanded'] as bool? ?? false,
      displayName: json['displayName'] as String? ?? json['id'],
      hiddenOptions:
          (json['hiddenOptions'] as List<dynamic>?)?.cast<String>() ?? const [],
      optionOrder:
          (json['optionOrder'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'visible': visible,
      'isFullWidth': isFullWidth,
      'lockedExpanded': lockedExpanded,
      'displayName': displayName,
      'hiddenOptions': hiddenOptions,
      'optionOrder': optionOrder,
    };
  }
}

/// Default panel order. Builds a fresh list on every call so callers can
/// safely mutate the result without affecting future calls.
List<PanelSettings> buildDefaultPanels() => [
  const PanelSettings(
    id: 'actions',
    displayName: 'Command',
    isFullWidth: true,
    lockedExpanded: true,
  ),
  const PanelSettings(id: 'package', displayName: 'Applications'),
  const PanelSettings(id: 'pinned', displayName: 'Pinned Apps', visible: false),
  const PanelSettings(id: 'audio', displayName: 'Audio'),
  const PanelSettings(id: 'common', displayName: 'General'),
  const PanelSettings(id: 'camera', displayName: 'Camera', visible: false),
  const PanelSettings(
    id: 'input',
    displayName: 'Input Control',
    visible: false,
  ),
  const PanelSettings(
    id: 'display',
    displayName: 'Display/Window',
    visible: false,
  ),
  const PanelSettings(
    id: 'network',
    displayName: 'Network/Connection',
    visible: false,
  ),
  const PanelSettings(id: 'virtual', displayName: 'Virtual Display'),
  const PanelSettings(id: 'recording', displayName: 'Recording'),
  const PanelSettings(
    id: 'advanced',
    displayName: 'Advanced/Developer',
    visible: false,
  ),
  const PanelSettings(id: 'otg', displayName: 'OTG Mode', visible: false),
  const PanelSettings(
    id: 'running',
    displayName: 'Running Instances',
    visible: false,
  ),
];

/// Last known position and size of the app window, in logical pixels.
class WindowState {
  final double x;
  final double y;
  final double width;
  final double height;
  final bool maximized;

  const WindowState({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.maximized = false,
  });

  /// Returns null for a missing or malformed map. A half-written settings file
  /// must cost the window geometry, not the launch: this is parsed inside
  /// main() before the first frame, so a throw here means the app never opens.
  static WindowState? fromJson(Map<String, dynamic>? json) {
    final x = json?['x'];
    final y = json?['y'];
    final width = json?['width'];
    final height = json?['height'];

    if (x is! num || y is! num || width is! num || height is! num) return null;

    return WindowState(
      x: x.toDouble(),
      y: y.toDouble(),
      width: width.toDouble(),
      height: height.toDouble(),
      maximized: json?['maximized'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'x': x,
      'y': y,
      'width': width,
      'height': height,
      'maximized': maximized,
    };
  }
}

/// Bounds for [AppSettings.uiScale]. Below 1.0 fits more into the same window,
/// above it trades room for legibility. The upper bound is deliberately modest:
/// zooming in shrinks the logical canvas, so the panel layout runs out of room
/// well before the lower bound runs out of readability.
const double kMinUiScale = 0.8;
const double kMaxUiScale = 1.2;

/// scrcpy's --shortcut-mod keys, mapped to their names in words.
const shortcutModNames = {
  'lctrl': 'Left Ctrl',
  'rctrl': 'Right Ctrl',
  'lalt': 'Left Alt',
  'ralt': 'Right Alt',
  'lsuper': 'Left Super',
  'rsuper': 'Right Super',
};

/// App-wide settings. Immutable, use [copyWith] to derive a new instance.
class AppSettings {
  final List<PanelSettings> panelOrder;
  final String scrcpyDirectory;
  final String recordingsDirectory;
  final String downloadsDirectory;
  final String
  batDirectory; // NOTE: Also stores .sh/.command files on macOS/Linux
  // Holds the app_icons folder AppIconCache creates; not the cache itself.
  final String appIconsDirectory;
  final bool openCmdWindows;
  final bool showBatFilesTab; // NOTE: Shows script files on all platforms
  final bool showAppDrawerTab;
  final bool showManualIpInput;
  final String bootTab;
  final String colorPreset;
  final String settingsDirectory;
  final List<String> shortcutMod;
  final bool checkForUpdatesOnStartup;
  final bool loggingEnabled;

  /// Release the user chose to skip; its update banner stays hidden.
  final String skippedUpdateVersion;
  final ScrcpyCommand? defaultPreset;
  final WindowState? windowState;
  final double uiScale;

  /// False only on a genuinely new install. See [AppSettings.fromJson] for
  /// why the JSON default is the opposite.
  final bool setupCompleted;

  AppSettings({
    required List<PanelSettings> panelOrder,
    required this.scrcpyDirectory,
    required this.recordingsDirectory,
    required this.downloadsDirectory,
    required this.batDirectory,
    this.appIconsDirectory = '',
    this.openCmdWindows = false,
    this.showBatFilesTab = true,
    this.showAppDrawerTab = true,
    this.showManualIpInput = false,
    this.bootTab = 'Home',
    this.colorPreset = 'Dark',
    this.settingsDirectory = '',
    List<String> shortcutMod = const [],
    this.checkForUpdatesOnStartup = true,
    this.loggingEnabled = false,
    this.skippedUpdateVersion = '',
    this.defaultPreset,
    this.windowState,
    this.uiScale = 1.0,
    this.setupCompleted = false,
  }) : panelOrder = List.unmodifiable(panelOrder),
       shortcutMod = List.unmodifiable(shortcutMod);

  /// Returns a new instance with the given fields replaced. To set
  /// [defaultPreset] back to null explicitly, pass [clearDefaultPreset] = true.
  AppSettings copyWith({
    List<PanelSettings>? panelOrder,
    String? scrcpyDirectory,
    String? recordingsDirectory,
    String? downloadsDirectory,
    String? batDirectory,
    String? appIconsDirectory,
    bool? openCmdWindows,
    bool? showBatFilesTab,
    bool? showAppDrawerTab,
    bool? showManualIpInput,
    String? bootTab,
    String? colorPreset,
    String? settingsDirectory,
    List<String>? shortcutMod,
    bool? checkForUpdatesOnStartup,
    bool? loggingEnabled,
    String? skippedUpdateVersion,
    ScrcpyCommand? defaultPreset,
    bool clearDefaultPreset = false,
    WindowState? windowState,
    double? uiScale,
    bool? setupCompleted,
  }) {
    return AppSettings(
      panelOrder: panelOrder ?? this.panelOrder,
      scrcpyDirectory: scrcpyDirectory ?? this.scrcpyDirectory,
      recordingsDirectory: recordingsDirectory ?? this.recordingsDirectory,
      downloadsDirectory: downloadsDirectory ?? this.downloadsDirectory,
      batDirectory: batDirectory ?? this.batDirectory,
      appIconsDirectory: appIconsDirectory ?? this.appIconsDirectory,
      openCmdWindows: openCmdWindows ?? this.openCmdWindows,
      showBatFilesTab: showBatFilesTab ?? this.showBatFilesTab,
      showAppDrawerTab: showAppDrawerTab ?? this.showAppDrawerTab,
      showManualIpInput: showManualIpInput ?? this.showManualIpInput,
      bootTab: bootTab ?? this.bootTab,
      colorPreset: colorPreset ?? this.colorPreset,
      settingsDirectory: settingsDirectory ?? this.settingsDirectory,
      shortcutMod: shortcutMod ?? this.shortcutMod,
      checkForUpdatesOnStartup:
          checkForUpdatesOnStartup ?? this.checkForUpdatesOnStartup,
      loggingEnabled: loggingEnabled ?? this.loggingEnabled,
      skippedUpdateVersion: skippedUpdateVersion ?? this.skippedUpdateVersion,
      defaultPreset: clearDefaultPreset
          ? null
          : (defaultPreset ?? this.defaultPreset),
      windowState: windowState ?? this.windowState,
      uiScale: uiScale ?? this.uiScale,
      setupCompleted: setupCompleted ?? this.setupCompleted,
    );
  }

  factory AppSettings.defaultSettings() {
    return AppSettings(
      panelOrder: buildDefaultPanels(),
      scrcpyDirectory: '',
      recordingsDirectory: '',
      downloadsDirectory: '',
      batDirectory: '',
      appIconsDirectory: '',
      openCmdWindows: false,
      showBatFilesTab: true,
      showAppDrawerTab: true,
      showManualIpInput: false,
      bootTab: 'Home',
      colorPreset: 'Dark',
      settingsDirectory: '',
      shortcutMod: const [],
      checkForUpdatesOnStartup: true,
      loggingEnabled: false,
      setupCompleted: false,
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      panelOrder:
          (json['panelOrder'] as List<dynamic>?)
              ?.map((e) => PanelSettings.fromJson(e))
              .toList() ??
          buildDefaultPanels(),
      scrcpyDirectory: json['scrcpyDirectory'] as String? ?? '',
      recordingsDirectory: json['recordingsDirectory'] as String? ?? '',
      downloadsDirectory: json['downloadsDirectory'] as String? ?? '',
      batDirectory: json['batDirectory'] as String? ?? '',
      appIconsDirectory: json['appIconsDirectory'] as String? ?? '',
      openCmdWindows: json['openCmdWindows'] as bool? ?? false,
      showBatFilesTab: json['showBatFilesTab'] as bool? ?? true,
      showAppDrawerTab: json['showAppDrawerTab'] as bool? ?? true,
      showManualIpInput: json['showManualIpInput'] as bool? ?? false,
      bootTab: json['bootTab'] as String? ?? 'Home',
      colorPreset: json['colorPreset'] as String? ?? 'Dark',
      shortcutMod:
          (json['shortcutMod'] as List<dynamic>?)?.cast<String>() ?? [],
      checkForUpdatesOnStartup:
          json['checkForUpdatesOnStartup'] as bool? ?? true,
      loggingEnabled: json['loggingEnabled'] as bool? ?? false,
      skippedUpdateVersion: json['skippedUpdateVersion'] as String? ?? '',
      defaultPreset: json['defaultPreset'] != null
          ? ScrcpyCommand.fromJson(
              json['defaultPreset'] as Map<String, dynamic>,
            )
          : null,
      windowState: WindowState.fromJson(
        json['windowState'] as Map<String, dynamic>?,
      ),
      uiScale: ((json['uiScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(kMinUiScale, kMaxUiScale)
          .toDouble(),
      // Defaults to true, unlike every other field here. SettingsService only
      // calls defaultSettings() when no settings file exists, so reaching
      // fromJson at all means the user already has an install. Absent key
      // means they upgraded from a version before the wizard, not that they
      // are new.
      setupCompleted: json['setupCompleted'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'panelOrder': panelOrder.map((e) => e.toJson()).toList(),
      'scrcpyDirectory': scrcpyDirectory,
      'recordingsDirectory': recordingsDirectory,
      'downloadsDirectory': downloadsDirectory,
      'batDirectory': batDirectory,
      'appIconsDirectory': appIconsDirectory,
      'openCmdWindows': openCmdWindows,
      'showBatFilesTab': showBatFilesTab,
      'showAppDrawerTab': showAppDrawerTab,
      'showManualIpInput': showManualIpInput,
      'bootTab': bootTab,
      'colorPreset': colorPreset,
      'shortcutMod': shortcutMod,
      'checkForUpdatesOnStartup': checkForUpdatesOnStartup,
      'loggingEnabled': loggingEnabled,
      'skippedUpdateVersion': skippedUpdateVersion,
      if (defaultPreset != null) 'defaultPreset': defaultPreset!.toJson(),
      if (windowState != null) 'windowState': windowState!.toJson(),
      'uiScale': uiScale,
      'setupCompleted': setupCompleted,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory AppSettings.fromJsonString(String jsonString) =>
      AppSettings.fromJson(jsonDecode(jsonString));
}
