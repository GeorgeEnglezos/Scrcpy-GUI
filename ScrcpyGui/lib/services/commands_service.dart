import 'dart:io';
import 'package:path/path.dart' as p;

import '../models/commands_model.dart';
import 'settings_service.dart';
import 'adb_service.dart';
import 'log_service.dart';

class CommandsService {
  static const String _commandsFileName = 'commands.json';
  static CommandsData? _cachedCommands;

  static CommandsData? get currentCommands => _cachedCommands;

  Future<String> get _commandsPath async {
    final settingsDir = await SettingsService().getSettingsDirectory();
    return p.join(settingsDir, _commandsFileName);
  }

  /// Migrates all stored commands in [data] to use the current scrcpy executable.
  /// Returns true if any command was changed (caller should re-persist).
  static bool _migrateExecutables(CommandsData data) {
    bool changed = false;

    final newLast = AdbService.normalizeScrcpyExecutable(data.lastCommand);
    if (newLast != data.lastCommand) {
      data.lastCommand = newLast;
      changed = true;
    }

    for (int i = 0; i < data.favorites.length; i++) {
      final updated = AdbService.normalizeScrcpyExecutable(data.favorites[i]);
      if (updated != data.favorites[i]) {
        data.favorites[i] = updated;
        changed = true;
      }
    }

    final updatedMostUsed = <String, int>{};
    for (final entry in data.mostUsed.entries) {
      final updatedKey = AdbService.normalizeScrcpyExecutable(entry.key);
      // Merge counts in case two old keys normalise to the same new key
      updatedMostUsed[updatedKey] =
          (updatedMostUsed[updatedKey] ?? 0) + entry.value;
      if (updatedKey != entry.key) {
        changed = true;
      }
    }
    if (changed) {
      data.mostUsed
        ..clear()
        ..addAll(updatedMostUsed);
    }

    return changed;
  }

  Future<CommandsData> loadCommands() async {
    final file = File(await _commandsPath);

    if (await file.exists()) {
      try {
        final loaded = CommandsData.fromJsonString(await file.readAsString());
        _cachedCommands = loaded;
        if (_migrateExecutables(loaded)) await saveCommands(loaded);
        return loaded;
      } catch (e) {
        // Moved aside before the defaults below are written over it; if
        // that fails the data lives in memory only, so later loads must
        // return that same object or this session's changes are lost.
        final backedUp = await SettingsService().backUpDamagedFile(
          file,
          'saved commands',
          e,
        );
        if (!backedUp) return _cachedCommands ??= _defaultCommands();
      }
    }

    // First launch (or damaged file) - create with default favorites
    final defaults = _defaultCommands();
    await saveCommands(defaults);
    return defaults;
  }

  static CommandsData _defaultCommands() {
    final defaults = CommandsData(
      favorites: List.from(CommandsData.defaultFavorites),
    );
    _migrateExecutables(defaults);
    return defaults;
  }

  Future<bool> saveCommands(CommandsData commands) async {
    try {
      _cachedCommands = commands;
      await SettingsService().writeAtomically(
        File(await _commandsPath),
        commands.toJsonString(),
      );
      return true;
    } catch (e) {
      LogService.error(
        'CommandsService/saveCommands',
        'Failed to save commands',
        err: e,
      );
      return false;
    }
  }

  /// Track a command execution (updates last command and most used).
  ///
  /// Stored device-agnostic: the same command run on different devices counts
  /// as one entry, and the current device is injected when it is re-run.
  Future<void> trackCommandExecution(String command) async {
    final commands = await loadCommands();
    final stored = AdbService.applySerial(command, null);

    commands.lastCommand = stored;
    commands.mostUsed[stored] = (commands.mostUsed[stored] ?? 0) + 1;

    await saveCommands(commands);
  }

  /// Add a command to favorites, device-agnostic (the current device is
  /// injected at run/download time, so a favorite follows the connected device).
  /// Returns false, adding nothing, when it is already a favorite.
  Future<bool> addToFavorites(String command) async {
    final commands = await loadCommands();
    final stored = AdbService.applySerial(command, null);

    if (commands.favorites.contains(stored)) return false;
    commands.favorites.add(stored);
    await saveCommands(commands);
    return true;
  }

  /// Removes a command from favorites. Returns its former position (for
  /// [restoreFavorite]), or -1 when it was not a favorite.
  Future<int> removeFromFavorites(String command) async {
    final commands = await loadCommands();
    final index = commands.favorites.indexOf(
      AdbService.applySerial(command, null),
    );
    if (index < 0) return index;
    commands.favorites.removeAt(index);
    await saveCommands(commands);
    return index;
  }

  /// Undo for [removeFromFavorites]: puts [command] back at [index], or at
  /// the end if the list got shorter.
  Future<void> restoreFavorite(String command, int index) async {
    final commands = await loadCommands();
    final stored = AdbService.applySerial(command, null);
    if (commands.favorites.contains(stored)) return;
    commands.favorites.insert(
      index.clamp(0, commands.favorites.length),
      stored,
    );
    await saveCommands(commands);
  }

  /// Removes a command from Most Used. Returns its run count, or null when it
  /// was not there.
  Future<int?> removeFromMostUsed(String command) async {
    final commands = await loadCommands();
    final count = commands.mostUsed.remove(command);
    if (count != null) await saveCommands(commands);
    return count;
  }

  /// Undo for [removeFromMostUsed].
  Future<void> restoreMostUsed(String command, int count) async {
    final commands = await loadCommands();
    commands.mostUsed[command] = count;
    await saveCommands(commands);
  }

  /// Check if a command is in favorites
  Future<bool> isFavorite(String command) async {
    final commands = await loadCommands();
    return commands.favorites.contains(AdbService.applySerial(command, null));
  }
}
