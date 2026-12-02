/// App Icon Controller
///
/// ChangeNotifier that owns all icon/label state for the App Drawer and
/// Settings page. Single source of truth - no page calls AppIconCache or
/// strategies directly.
library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import '../constants/package_names.dart';
import '../models/app_drawer_settings_model.dart';
import 'app_icon_cache.dart';
import 'icon_fetch_strategy.dart';
import 'log_service.dart';
import 'settings_service.dart';
import 'strategies/adb_scrape_strategy.dart';
import 'strategies/helper_apk_strategy.dart';

class AppIconController extends ChangeNotifier {
  /// Icons keyed by package name.
  /// null = not yet attempted
  /// File('') = sentinel - attempted, no icon found
  /// File(path) = cached icon on disk
  final Map<String, File?> icons = {};

  /// Human-readable labels keyed by package name.
  /// Updated live as strategies discover names.
  final Map<String, String> labels = {};

  bool isLoading = false;
  int progress = 0;
  int total = 0;
  String progressStatus = '';
  String? currentDeviceId;
  AppDrawerSettings appDrawerSettings;

  static final File _sentinel = File('');

  /// Incremented to cancel whatever strategy run is in flight: each run
  /// captures the token at start and treats any change as a cancel signal.
  /// A plain bool can't do this; resetting it for a new run would
  /// un-cancel the old one (two runs would then mutate [icons] together).
  int _runToken = 0;
  bool _isRunning = false;

  AppIconController({AppDrawerSettings? appDrawerSettings})
    : appDrawerSettings = appDrawerSettings ?? AppDrawerSettings();

  IconFetchStrategy _buildStrategy({bool helperApkAutoInstall = false}) =>
      switch (appDrawerSettings.iconFetchMethod) {
        IconFetchMethod.adbScrape => const AdbScrapeStrategy(),
        IconFetchMethod.helperApk => HelperApkStrategy(
          autoInstall: helperApkAutoInstall,
        ),
      };

  /// Loads icons and labels for [packages] on [deviceId].
  Future<void> loadForDevice(String deviceId, List<String> packages) async {
    // Cancel any in-flight strategy; it exits at its next isCancelled check
    // and resets _isRunning in its finally block.
    _runToken++;
    currentDeviceId = deviceId;
    total = packages.length;
    progress = 0;
    progressStatus = '';

    icons.clear();
    labels.clear();

    // Step 1: Labels from _labels.json.
    final cachedLabels = await AppIconCache.loadCachedLabels();
    for (final pkg in packages) {
      final cached = cachedLabels[pkg];
      labels[pkg] = (cached != null && cached.isNotEmpty) ? cached : pkg;
    }

    // Hydrate labels from local dictionary for any still using raw package names.
    for (final pkg in packages) {
      if (labels[pkg] == pkg) {
        final dictLabel = getLocalDictionaryLabel(pkg);
        if (dictLabel != pkg) labels[pkg] = dictLabel;
      }
    }

    isLoading = true;
    notifyListeners();

    // Step 2: Icons from disk cache (parallel).
    final cacheResults = await Future.wait(
      packages.map((pkg) async {
        final file = await AppIconCache.getCachedIconIfExists(pkg);
        return MapEntry(pkg, file);
      }),
    );

    final uncached = <String>[];
    for (final entry in cacheResults) {
      if (entry.value != null) {
        icons[entry.key] = entry.value;
      } else {
        icons[entry.key] = null;
        uncached.add(entry.key);
      }
    }

    progress = packages.length - uncached.length;
    notifyListeners();

    // Step 3: Nothing uncached -> done.
    if (uncached.isEmpty) {
      isLoading = false;
      notifyListeners();
      return;
    }

    // Step 4: No cached icons found, leave icons as null and let the UI
    // prompt the user to choose a fetch method manually.
    isLoading = false;
    notifyListeners();
  }

  /// Re-fetches all packages using the active strategy, bypassing cache.
  Future<void> fetchMissing({
    bool forceUpdate = true,
    bool helperApkAutoInstall = false,
    void Function(String message)? onError,
  }) async {
    if (currentDeviceId == null || labels.isEmpty) return;
    final packages = labels.keys.toList();
    await _runStrategy(
      packages,
      forceUpdate: forceUpdate,
      helperApkAutoInstall: helperApkAutoInstall,
      onError: onError,
    );
  }

  /// Fetches only packages that are missing an icon or have no resolved label.
  /// A package is "missing" if:
  ///   - its icon is null or sentinel (File(''))
  ///   - its label still equals the raw package name
  Future<void> fetchMissingOnly({
    bool helperApkAutoInstall = false,
    void Function(String message)? onError,
  }) async {
    if (currentDeviceId == null || labels.isEmpty) return;

    final missing = missingPackages;
    if (missing.isEmpty) return;
    await _runStrategy(
      missing,
      forceUpdate: true,
      helperApkAutoInstall: helperApkAutoInstall,
      onError: onError,
    );
  }

  /// Packages with no icon (null or sentinel) or a label that is still the
  /// raw package name.
  List<String> get missingPackages => labels.keys.where((pkg) {
    final hasIcon = (icons[pkg]?.path ?? '').isNotEmpty;
    final hasLabel = labels[pkg] != pkg;
    return !hasIcon || !hasLabel;
  }).toList();

  /// Clears disk cache and resets in-memory icon/label state.
  Future<void> clearCache() async {
    _runToken++;
    await AppIconCache.clearCache();
    _resetMemoryState();
  }

  /// Resets in-memory state without touching disk cache.
  void resetState() {
    _runToken++;
    _resetMemoryState();
  }

  void _resetMemoryState() {
    icons.clear();
    labels.clear();
    progress = 0;
    total = 0;
    isLoading = false;
    currentDeviceId = null;
    notifyListeners();
  }

  /// Cancel any in-flight strategy run.
  void cancel() {
    _runToken++;
  }

  /// The label to show for [pkg]: its known label, or the package name.
  String labelFor(String pkg) {
    final label = labels[pkg];
    return label != null && label.isNotEmpty ? label : pkg;
  }

  /// The cached icon for [pkg], or null when there is none (not fetched yet
  /// or looked up without a result).
  File? iconFor(String pkg) {
    final icon = icons[pkg];
    return icon != null && icon.path.isNotEmpty ? icon : null;
  }

  /// Looks up [packageName] in the local hardcoded dictionary.
  String getLocalDictionaryLabel(String packageName) {
    return commonPackageNames[packageName] ?? packageName;
  }

  /// Persist the current app drawer settings to disk and notify listeners.
  /// Most callers should use one of the higher-level mutators which wrap
  /// this; only call directly when you've already updated [appDrawerSettings]
  /// some other way.
  Future<void> saveSettings() async {
    await SettingsService().saveAppDrawerSettings(appDrawerSettings);
    notifyListeners();
  }

  /// Replace [appDrawerSettings] with [next] and persist. Centralizes the
  /// "mutate via copyWith → save → notify" pattern.
  void _applySettings(AppDrawerSettings next) {
    appDrawerSettings = next;
    saveSettings();
  }

  // ── App-drawer-wide setters (replace direct page mutations) ──────────────

  void setAppLaunchCommand(String command) =>
      _applySettings(appDrawerSettings.copyWith(appLaunchCommand: command));

  void setIconFetchMethod(IconFetchMethod method) =>
      _applySettings(appDrawerSettings.copyWith(iconFetchMethod: method));

  void setAutoGroupByCategory(bool value) =>
      _applySettings(appDrawerSettings.copyWith(autoGroupByCategory: value));

  void setShowScripts(bool value) =>
      _applySettings(appDrawerSettings.copyWith(showScripts: value));

  void setIncludeSystemApps(bool value) =>
      _applySettings(appDrawerSettings.copyWith(includeSystemApps: value));

  void toggleScriptsCollapsed() => _applySettings(
    appDrawerSettings.copyWith(
      scriptsCollapsed: !appDrawerSettings.scriptsCollapsed,
    ),
  );

  void toggleOtherCollapsed() => _applySettings(
    appDrawerSettings.copyWith(
      otherCollapsed: !appDrawerSettings.otherCollapsed,
    ),
  );

  /// Toggle the collapsed state of the group at [index].
  void toggleGroupCollapsed(int index) {
    if (index < 0 || index >= appDrawerSettings.groups.length) return;
    final updated = [...appDrawerSettings.groups];
    final group = updated[index];
    updated[index] = group.copyWith(collapsed: !group.collapsed);
    _applySettings(appDrawerSettings.copyWith(groups: updated));
  }

  // ── Favorites ────────────────────────────────────────────────────────────

  /// Toggle favorite status for a package.
  void toggleFavorite(String packageName) {
    final favorites = appDrawerSettings.favorites.contains(packageName)
        ? appDrawerSettings.favorites.where((p) => p != packageName).toList()
        : [...appDrawerSettings.favorites, packageName];
    _applySettings(appDrawerSettings.copyWith(favorites: favorites));
  }

  /// Check if a package is favorited.
  bool isFavorite(String packageName) =>
      appDrawerSettings.favorites.contains(packageName);

  // ── Hidden apps ──────────────────────────────────────────────────────────

  /// Hide or unhide a package. Pins and groups are kept, so unhiding puts
  /// the app back where it was.
  void toggleHidden(String packageName) {
    final hidden = appDrawerSettings.hiddenApps.contains(packageName)
        ? appDrawerSettings.hiddenApps.where((p) => p != packageName).toList()
        : [...appDrawerSettings.hiddenApps, packageName];
    _applySettings(appDrawerSettings.copyWith(hiddenApps: hidden));
  }

  bool isHidden(String packageName) =>
      appDrawerSettings.hiddenApps.contains(packageName);

  // ── Group management ─────────────────────────────────────────────────────

  /// Create a new empty group with [name].
  void createGroup(String name) {
    final groups = [...appDrawerSettings.groups, AppGroup(name: name)];
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Rename group at [index] to [newName].
  void renameGroup(int index, String newName) {
    if (index < 0 || index >= appDrawerSettings.groups.length) return;
    final groups = [...appDrawerSettings.groups];
    groups[index] = groups[index].copyWith(name: newName);
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Delete group at [index]. Apps in it become ungrouped. Returns the removed
  /// group so it can be put back with [restoreGroup].
  AppGroup? deleteGroup(int index) {
    if (index < 0 || index >= appDrawerSettings.groups.length) return null;
    final groups = [...appDrawerSettings.groups];
    final removed = groups.removeAt(index);
    _applySettings(appDrawerSettings.copyWith(groups: groups));
    return removed;
  }

  /// Put a deleted [group] back at [index]. Apps moved into another group
  /// since the delete stay there, so no app ends up in two groups.
  void restoreGroup(int index, AppGroup group) {
    final groups = [...appDrawerSettings.groups];
    final items = group.items.where((p) => groupIndexOf(p) < 0).toList();
    groups.insert(index.clamp(0, groups.length), group.copyWith(items: items));
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Why [name] cannot be used for a group, or null when it can. Names are
  /// compared trimmed and case-insensitively; [ignoreIndex] is the group being
  /// renamed, so keeping its own name is allowed.
  String? groupNameError(String name, {int? ignoreIndex}) {
    final wanted = name.trim().toLowerCase();
    if (wanted.isEmpty) return 'Name is required';
    final groups = appDrawerSettings.groups;
    for (var i = 0; i < groups.length; i++) {
      if (i != ignoreIndex && groups[i].name.trim().toLowerCase() == wanted) {
        return 'Name already used';
      }
    }
    return null;
  }

  /// Move group from [oldIndex] to [newIndex].
  void reorderGroup(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= appDrawerSettings.groups.length) return;
    if (newIndex < 0 || newIndex >= appDrawerSettings.groups.length) return;
    final groups = [...appDrawerSettings.groups];
    final group = groups.removeAt(oldIndex);
    groups.insert(newIndex, group);
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Move [packageName] into the group at [groupIndex].
  /// Removes from any other group first.
  void moveToGroup(String packageName, int groupIndex) {
    if (groupIndex < 0 || groupIndex >= appDrawerSettings.groups.length) return;
    final groups = [
      for (final g in appDrawerSettings.groups)
        g.copyWith(items: g.items.where((p) => p != packageName).toList()),
    ];
    final target = groups[groupIndex];
    groups[groupIndex] = target.copyWith(items: [...target.items, packageName]);
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Remove [packageName] from whichever group currently contains it.
  void removeFromGroup(String packageName) {
    final groups = [
      for (final g in appDrawerSettings.groups)
        g.copyWith(items: g.items.where((p) => p != packageName).toList()),
    ];
    _applySettings(appDrawerSettings.copyWith(groups: groups));
  }

  /// Returns the index of the group containing [packageName], or -1.
  int groupIndexOf(String packageName) {
    for (var i = 0; i < appDrawerSettings.groups.length; i++) {
      if (appDrawerSettings.groups[i].items.contains(packageName)) return i;
    }
    return -1;
  }

  void _autoCreateGroups(Map<String, String> categories) {
    _applySettings(
      appDrawerSettings.copyWith(
        groups: mergeCategoryGroups(
          appDrawerSettings.groups,
          categories,
          labels.keys.toSet(),
        ),
      ),
    );
  }

  /// [groups] with each app of [onDevice] that no group holds yet added to
  /// the group named after its Android category (from [categories]); a missing
  /// category group is created at the end. Existing groups keep their order,
  /// contents and the user's edits.
  static List<AppGroup> mergeCategoryGroups(
    List<AppGroup> groups,
    Map<String, String> categories,
    Set<String> onDevice,
  ) {
    final grouped = {for (final g in groups) ...g.items};
    final added = <String, List<String>>{};
    for (final MapEntry(key: pkg, value: category) in categories.entries) {
      if (onDevice.contains(pkg) && !grouped.contains(pkg)) {
        added.putIfAbsent(category, () => []).add(pkg);
      }
    }
    return [
      for (final g in groups)
        added.containsKey(g.name)
            ? g.copyWith(items: [...g.items, ...added.remove(g.name)!])
            : g,
      for (final MapEntry(key: name, value: items) in added.entries)
        AppGroup(name: name, items: items, isAutoGenerated: true),
    ];
  }

  Future<void> _runStrategy(
    List<String> packages, {
    required bool forceUpdate,
    bool helperApkAutoInstall = false,
    void Function(String message)? onError,
  }) async {
    if (_isRunning) return;
    if (currentDeviceId == null) return;

    _isRunning = true;
    isLoading = true;
    final myToken = _runToken;
    notifyListeners();

    try {
      final strategy = _buildStrategy(
        helperApkAutoInstall: helperApkAutoInstall,
      );

      await strategy.fetchAll(
        deviceId: currentDeviceId!,
        packages: packages,
        labels: labels,
        batchSize: 5,
        forceUpdate: forceUpdate,
        isCancelled: () => _runToken != myToken,
        onLabelDiscovered: (pkg, label) {
          labels[pkg] = label;
          notifyListeners();
        },
        onBatchDone: (partial) {
          for (final entry in partial.entries) {
            icons[entry.key] = entry.value ?? _sentinel;
          }
          progress = icons.values.where((v) => v != null).length;
          notifyListeners();
        },
        onCategoriesLoaded: (categories) {
          if (appDrawerSettings.autoGroupByCategory) {
            _autoCreateGroups(categories);
          }
        },
        onProgress: (current, total, status) {
          progress = current;
          this.total = total;
          progressStatus = status;
          notifyListeners();
        },
      );
    } on UnimplementedError catch (e) {
      LogService.error(
        'AppIconController/_runStrategy',
        'Strategy not implemented',
        err: e,
      );
      return;
    } catch (e, st) {
      LogService.error(
        'AppIconController/_runStrategy',
        'Strategy error',
        err: '$e\n$st',
      );
      onError?.call(e.toString());
      return;
    } finally {
      if (labels.isNotEmpty) {
        await AppIconCache.saveLabels(labels);
      }
      _isRunning = false;
      isLoading = false;
      notifyListeners();
    }
  }
}
