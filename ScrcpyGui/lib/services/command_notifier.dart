import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/scrcpy_command.dart';
import 'device_manager_service.dart';
import 'settings_service.dart';
import 'adb_service.dart';
import 'command_rules.dart';

/// Central state holder for the in-progress scrcpy command.
///
/// Owns the current [ScrcpyCommand] and exposes [fullCommand], the fully
/// assembled CLI string including base executable, selected device serial,
/// window title, shortcut modifier, and all flag arguments.
///
/// Reactive to two external sources: the active device (via the optional
/// [DeviceManagerService] hook) and `shortcutMod` from [SettingsService].
/// Listeners are notified whenever any of these change.
class CommandNotifier extends ChangeNotifier {
  /// Builds the notifier and starts listening to [settingsService] (or the
  /// default singleton) so that [fullCommand] updates reactively when
  /// settings fields it depends on (`shortcutMod`, the recordings folder)
  /// change. [appRecordingsDirectory] is where recordings go while the
  /// Recordings setting is empty; [clock] dates the default recording name.
  CommandNotifier({
    SettingsService? settingsService,
    this.appRecordingsDirectory = '',
    DateTime Function() clock = DateTime.now,
  }) : _settingsService = settingsService ?? SettingsService(),
       _clock = clock {
    _lastShortcutMod = SettingsService.currentSettings?.shortcutMod ?? const [];
    _lastRecordingsDirectory = recordingsDirectory;
    _settingsService.appSettingsNotifier.addListener(_onAppSettingsChanged);
  }

  ScrcpyCommand _current = ScrcpyCommand.empty();
  ScrcpyCommand get current => _current;

  final SettingsService _settingsService;
  final DateTime Function() _clock;
  final String appRecordingsDirectory;
  List<String> _lastShortcutMod = const [];
  String _lastRecordingsDirectory = '';

  /// Folder bare recording names are saved in: the Recordings setting, or the
  /// app's own recordings folder while that setting is empty. Both the shown
  /// command and Run read it through [fullCommand].
  String get recordingsDirectory {
    final configured =
        SettingsService.currentSettings?.recordingsDirectory ?? '';
    // Older versions saved this setting with a forward slash on Windows.
    final dir = configured.isNotEmpty ? configured : appRecordingsDirectory;
    return dir.isEmpty ? dir : p.normalize(dir);
  }

  DeviceManagerService? _deviceManager;

  void setDeviceManager(DeviceManagerService service) {
    _deviceManager?.removeListener(_onDeviceChanged);
    _deviceManager = service;
    _deviceManager?.addListener(_onDeviceChanged);
  }

  void _onDeviceChanged() => notifyListeners();

  /// Re-emits when [AppSettings] fields that affect [fullCommand] change:
  /// `shortcutMod` and the recordings folder.
  void _onAppSettingsChanged() {
    final next = SettingsService.currentSettings?.shortcutMod ?? const [];
    final recordings = recordingsDirectory;
    if (!_shortcutModEquals(next, _lastShortcutMod) ||
        recordings != _lastRecordingsDirectory) {
      _lastShortcutMod = List.unmodifiable(next);
      _lastRecordingsDirectory = recordings;
      notifyListeners();
    }
  }

  static bool _shortcutModEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void update(ScrcpyCommand command) {
    _current = command;
    notifyListeners();
  }

  /// Rules the current options break; Run, BAT and Favorite stay blocked
  /// while this is not empty.
  List<String> get conflicts => commandConflicts(_current);

  void reset() {
    _current = ScrcpyCommand.empty();
    notifyListeners();
  }

  void loadDefault() {
    final preset = SettingsService.currentSettings?.defaultPreset;
    if (preset != null) update(preset);
  }

  /// Persist the current command as the default preset. Returns true on
  /// successful disk write, false otherwise. Builds a new settings instance
  /// and never mutates the cached settings before persistence succeeds.
  Future<bool> saveDefault() async {
    final settings = SettingsService.currentSettings;
    if (settings == null) return false;
    return SettingsService().saveSettings(
      settings.copyWith(defaultPreset: _current),
    );
  }

  /// Full command string including base, serial, window title, and shortcut mod.
  /// An empty recording name is dated now, so callers that run or save the
  /// command read this at that moment instead of reusing an older string.
  String get fullCommand => commandFor(_current);

  /// [fullCommand] for [c] instead of the current options, so a caller can
  /// run a variant without changing the shared state.
  String commandFor(ScrcpyCommand c) {
    final exe = AdbService.quoteExecutable(AdbService.scrcpyExecutable);
    final base = '$exe --pause-on-exit=if-error';
    final serial = _deviceManager?.selectedDevice;
    final cli = c.toCliString(
      recordingsDirectory: recordingsDirectory,
      now: _clock(),
    );
    final serialPart = (serial != null &&
            serial.isNotEmpty &&
            !AdbService.hasDeviceSelector(cli))
        ? '--serial=$serial'
        : '';

    String finalWindowTitle = '';
    if (c.recordEnabled) finalWindowTitle = 'record-';
    if (c.windowTitle.isEmpty && c.selectedPackage.isNotEmpty) {
      finalWindowTitle += c.selectedPackage;
    } else if (c.windowTitle.isNotEmpty) {
      finalWindowTitle += c.windowTitle;
    } else {
      finalWindowTitle += 'ScrcpyGui';
    }
    final escaped = finalWindowTitle.replaceAll('"', '\\"');
    final windowTitlePart = finalWindowTitle.contains(' ')
        ? '--window-title="$escaped"'
        : '--window-title=$escaped';

    final shortcutMod = SettingsService.currentSettings?.shortcutMod ?? [];
    final shortcutPart = shortcutMod.isNotEmpty
        ? '--shortcut-mod=${shortcutMod.join(',')}'
        : '';

    final parts = [
      base,
      serialPart,
      windowTitlePart,
      shortcutPart,
      cli,
    ];
    return parts.where((p) => p.isNotEmpty).join(' ').trim();
  }

  String get displayCommand => AdbService.toDisplayCommand(fullCommand);

  @override
  void dispose() {
    _settingsService.appSettingsNotifier.removeListener(_onAppSettingsChanged);
    _deviceManager?.removeListener(_onDeviceChanged);
    super.dispose();
  }
}
