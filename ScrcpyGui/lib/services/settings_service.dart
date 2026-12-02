import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import '../models/app_drawer_settings_model.dart';
import '../models/settings_model.dart';
import 'app_directories.dart';
import 'log_service.dart';

/// Internal notifier, exposed externally only as [Listenable] so callers
/// must use addListener/removeListener and cannot call [notifyListeners]
/// directly.
class _ScopedNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class SettingsService {
  static final SettingsService _instance = SettingsService._();
  factory SettingsService() => _instance;
  SettingsService._();

  static AppSettings? _cachedSettings;
  static AppDrawerSettings? _cachedAppDrawerSettings;

  static AppSettings? get currentSettings => _cachedSettings;

  /// Messages about damaged files found while loading, shown once at startup.
  static final List<String> _loadWarnings = [];

  /// Damaged files that could not be backed up. They are never written, so
  /// the only copy of the user's data is not replaced with defaults.
  static final Set<String> _unbackedFiles = {};

  /// Returns the pending load warnings and clears them, so each is shown once.
  List<String> takeLoadWarnings() {
    final taken = List<String>.of(_loadWarnings);
    _loadWarnings.clear();
    return taken;
  }

  /// Test-only: injects [settings] as the cached settings so pure helpers
  /// that read [currentSettings] can be exercised without disk I/O.
  @visibleForTesting
  static void debugSetSettings(AppSettings? settings) =>
      _cachedSettings = settings;
  static AppDrawerSettings? get currentAppDrawerSettings =>
      _cachedAppDrawerSettings;

  /// Fires when [AppSettings] is persisted. Subscribe to be notified of
  /// changes that affect the app shell (boot tab, panel order, scrcpy
  /// directory, shortcut mod, etc.). App-drawer-only changes do NOT fire
  /// this notifier.
  final _ScopedNotifier _appSettingsNotifier = _ScopedNotifier();
  Listenable get appSettingsNotifier => _appSettingsNotifier;

  /// Fires when [AppDrawerSettings] is persisted. Subscribe for app-drawer
  /// state (favorites, groups, icon fetch method, etc.). [AppSettings]
  /// changes do NOT fire this notifier.
  final _ScopedNotifier _appDrawerNotifier = _ScopedNotifier();
  Listenable get appDrawerNotifier => _appDrawerNotifier;

  final String _settingsFileName = 'scrcpy_gui_settings.json';
  final String _appDrawerSettingsFileName = 'app_drawer_settings.json';

  /// Load settings from disk
  Future<AppSettings> loadSettings() async {
    final cached = _cachedSettings;
    if (cached != null) return cached;

    final settingsDir = await getSettingsDirectory();
    final settingsFile = File(p.join(settingsDir, _settingsFileName));

    if (!await settingsFile.exists()) {
      final defaults = AppSettings.defaultSettings();
      await saveSettings(defaults);
      return defaults;
    }

    final AppSettings loaded;
    try {
      loaded = AppSettings.fromJsonString(await settingsFile.readAsString());
    } catch (e) {
      final backedUp = await backUpDamagedFile(settingsFile, 'settings', e);
      // The file existed, so this is not a new install: skip the wizard.
      final defaults = AppSettings.defaultSettings().copyWith(
        setupCompleted: true,
      );
      if (backedUp) {
        await saveSettings(defaults);
      } else {
        _cachedSettings = defaults;
      }
      return defaults;
    }

    // Migration: drop deprecated panels and add any newly-introduced ones.
    final migrated = migratePanels(loaded);
    _cachedSettings = migrated;

    // Persist only if migration actually produced a different list, to
    // avoid a useless write (and listener fire) on every cold start.
    if (!_panelOrderEquals(loaded.panelOrder, migrated.panelOrder)) {
      await saveSettings(migrated);
    }
    return migrated;
  }

  /// Returns a copy of [settings] with deprecated and repeated panels removed
  /// and any newly-introduced default panels appended. Pure: never mutates
  /// input.
  @visibleForTesting
  AppSettings migratePanels(AppSettings settings) {
    const deprecatedPanelIds = {'shortcuts'};
    final defaults = buildDefaultPanels();

    // A repeated id (hand-edited file) keeps its first entry.
    final currentIds = <String>{};
    final retained = settings.panelOrder
        .where(
          (panel) =>
              !deprecatedPanelIds.contains(panel.id) &&
              currentIds.add(panel.id),
        )
        .toList();

    final missing = defaults
        .where((panel) => !currentIds.contains(panel.id))
        .toList();

    if (missing.isEmpty) {
      // Length unchanged AND no deprecated entries removed → no change at all.
      if (retained.length == settings.panelOrder.length) return settings;
    }

    return settings.copyWith(panelOrder: [...retained, ...missing]);
  }

  /// Keeps an unreadable [file] as `<name>.bak` (replacing an older backup)
  /// and queues a one-time message for the user. [what] names the file for
  /// the user, e.g. "settings". Returns false when the backup failed; the
  /// caller must then leave the original file alone.
  Future<bool> backUpDamagedFile(File file, String what, Object error) async {
    if (_unbackedFiles.contains(file.path)) return false;
    final name = p.basename(file.path);
    LogService.error(
      'SettingsService/backUpDamagedFile',
      'Could not read $name, keeping it as $name.bak',
      err: error,
    );
    try {
      await file.rename('${file.path}.bak');
    } catch (e) {
      LogService.error(
        'SettingsService/backUpDamagedFile',
        'Could not back up $name',
        err: e,
      );
      _unbackedFiles.add(file.path);
      _loadWarnings.add(
        'Your $what file is damaged and could not be read. '
        'It was left untouched; defaults are used for now.',
      );
      return false;
    }
    _loadWarnings.add(
      'Your $what file was damaged and could not be read. '
      'A copy was kept as $name.bak.',
    );
    return true;
  }

  bool _panelOrderEquals(List<PanelSettings> a, List<PanelSettings> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  /// Save settings to disk.
  ///
  /// The in-memory cache is updated synchronously (before the first await) so
  /// that any code that reads [currentSettings] right after kicking off this
  /// save sees the new value, even if persistence is still in flight.
  /// [notify] can be turned off for writes no listener cares about (window
  /// geometry), which would otherwise rebuild the app shell on every save.
  Future<bool> saveSettings(AppSettings settings, {bool notify = true}) async {
    _cachedSettings = settings;
    try {
      final settingsDir = await getSettingsDirectory();
      final settingsFile = File(p.join(settingsDir, _settingsFileName));

      await writeAtomically(settingsFile, settings.toJsonString());
      if (notify) _appSettingsNotifier.notify();
      return true;
    } catch (e) {
      LogService.error(
        'SettingsService/saveSettings',
        'Failed to save settings',
        err: e,
      );
      return false;
    }
  }

  /// Saves the panel [panelId] changed by [update].
  Future<bool> updatePanel(
    String panelId,
    PanelSettings Function(PanelSettings) update,
  ) async {
    final settings = _cachedSettings;
    if (settings == null) return false;
    final panels = [
      for (final panel in settings.panelOrder)
        panel.id == panelId ? update(panel) : panel,
    ];
    return saveSettings(settings.copyWith(panelOrder: panels));
  }

  /// Writes via a temp file and a rename so a process killed mid-write leaves
  /// the previous file intact. Skips files that are damaged and could not be
  /// backed up. Writes to one file run one after another: two in flight would
  /// share the .tmp file and the second rename would fail.
  Future<void> writeAtomically(File file, String contents) {
    final next = (_pendingWrites[file.path] ?? Future<void>.value())
        .catchError((Object _) {})
        .then((_) => _writeNow(file, contents));
    _pendingWrites[file.path] = next;
    return next;
  }

  static final Map<String, Future<void>> _pendingWrites = {};

  Future<void> _writeNow(File file, String contents) async {
    if (_unbackedFiles.contains(file.path)) return;
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }

  /// Test-only: points every settings file (and commands.json) at a temp
  /// folder instead of the real config directory.
  @visibleForTesting
  static String? debugSettingsDirectory;

  /// Test-only: forgets cached settings and pending load warnings.
  @visibleForTesting
  static void debugReset() {
    _cachedSettings = null;
    _cachedAppDrawerSettings = null;
    _loadWarnings.clear();
    _unbackedFiles.clear();
    _pendingWrites.clear();
  }

  /// Returns the app settings directory
  Future<String> getSettingsDirectory() async =>
      debugSettingsDirectory ?? (await AppDirectories.resolve()).config;

  /// Returns [settings] with any unset directory filled in from [dirs]. Pure:
  /// no disk access, and the input is never mutated.
  ///
  /// Shared by the Settings page and the first-run wizard so the two cannot
  /// suggest different defaults for the same field.
  static AppSettings withDirectoryDefaults(
    AppSettings settings,
    AppDirectories dirs,
  ) {
    final recordings = settings.recordingsDirectory.isEmpty
        ? dirs.recordings
        : settings.recordingsDirectory;
    final downloads = settings.downloadsDirectory.isEmpty
        ? dirs.downloads
        : settings.downloadsDirectory;
    final scripts = settings.batDirectory.isEmpty
        ? downloads
        : settings.batDirectory;
    // The location that holds the cache folder, not the folder itself, so an
    // existing <cache>/app_icons is still found.
    final appIcons = settings.appIconsDirectory.isEmpty
        ? dirs.cache
        : settings.appIconsDirectory;

    return settings.copyWith(
      recordingsDirectory: recordings,
      downloadsDirectory: downloads,
      batDirectory: scripts,
      appIconsDirectory: appIcons,
    );
  }

  /// Reset only the home page panel layout (order and per-panel properties).
  Future<void> resetPanelLayout() async {
    final cached = _cachedSettings;
    if (cached != null) {
      await saveSettings(cached.copyWith(panelOrder: buildDefaultPanels()));
    }
  }

  /// Reset all settings to defaults
  Future<void> resetAllSettings() async {
    final settingsDir = await getSettingsDirectory();
    final settingsFile = File(p.join(settingsDir, _settingsFileName));

    if (await settingsFile.exists()) {
      await settingsFile.delete();
    }
    _unbackedFiles.remove(settingsFile.path);

    await saveSettings(AppSettings.defaultSettings());
    await resetAppDrawerSettings();
  }

  // ── App Drawer Settings ─────────────────────────────────────────────────

  /// Load app drawer settings from disk
  Future<AppDrawerSettings> loadAppDrawerSettings() async {
    final cached = _cachedAppDrawerSettings;
    if (cached != null) return cached;

    final settingsDir = await getSettingsDirectory();
    final file = File(p.join(settingsDir, _appDrawerSettingsFileName));

    if (await file.exists()) {
      try {
        final loaded = AppDrawerSettings.fromJsonString(
          await file.readAsString(),
        );
        _cachedAppDrawerSettings = loaded;
        return loaded;
      } catch (e) {
        if (!await backUpDamagedFile(file, 'App Drawer settings', e)) {
          return _cachedAppDrawerSettings = AppDrawerSettings();
        }
      }
    }

    final defaults = AppDrawerSettings();
    await saveAppDrawerSettings(defaults);
    return defaults;
  }

  /// Save app drawer settings to disk.
  ///
  /// The in-memory cache is updated synchronously (before the first await) so
  /// that any code that reads [currentAppDrawerSettings] right after kicking
  /// off this save sees the new value, even if persistence is still in flight.
  /// Without this, a fire-and-forget save followed by an immediate consumer
  /// read would observe the stale persisted value.
  Future<bool> saveAppDrawerSettings(AppDrawerSettings settings) async {
    _cachedAppDrawerSettings = settings;
    try {
      final settingsDir = await getSettingsDirectory();
      final file = File(p.join(settingsDir, _appDrawerSettingsFileName));

      await writeAtomically(file, settings.toJsonString());
      _appDrawerNotifier.notify();
      return true;
    } catch (e) {
      LogService.error(
        'SettingsService/saveAppDrawerSettings',
        'Failed to save app drawer settings',
        err: e,
      );
      return false;
    }
  }

  /// Reset app drawer settings to defaults
  Future<void> resetAppDrawerSettings() async {
    final settingsDir = await getSettingsDirectory();
    final file = File(p.join(settingsDir, _appDrawerSettingsFileName));

    if (await file.exists()) {
      await file.delete();
    }
    _unbackedFiles.remove(file.path);

    await saveAppDrawerSettings(AppDrawerSettings());
  }
}
