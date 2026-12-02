/// Shared script/icon logic for the Scripts page, App Drawer, and Favorites:
/// script-directory scanning, `--start-app` package extraction, and
/// cached-icon hydration.
library;

import 'dart:io';
import 'package:path/path.dart' as p;
import 'app_icon_cache.dart';
import 'log_service.dart';

/// One folder of script files (the root of the scripts directory or a
/// subdirectory).
class ScriptGroup {
  final String name;
  final bool isRoot;
  final List<File> files;

  ScriptGroup({required this.name, required this.isRoot, required this.files});
}

class ScriptRepository {
  ScriptRepository._();

  /// Matches `--start-app=value` and `--start-app value`, quoted or bare.
  static final RegExp startAppArgPattern = RegExp(
    r'''(?:^|\s)-{1,2}start-app(?:=|\s+)(?:"([^"]+)"|'([^']+)'|([^\s]+))''',
    caseSensitive: false,
  );

  /// Script extensions for the current platform.
  static List<String> get scriptExtensions => Platform.isWindows
      ? const ['.bat', '.cmd']
      : Platform.isMacOS
      ? const ['.sh', '.command']
      : const ['.sh'];

  static bool isScriptFile(String path) {
    final lower = path.toLowerCase();
    return scriptExtensions.any(lower.endsWith);
  }

  /// Extracts the `--start-app` package name from a command string or script
  /// text. Returns null when the flag is absent.
  static String? extractStartAppPackage(String text) {
    final match = startAppArgPattern.firstMatch(text);
    if (match == null) return null;
    return match.group(1) ?? match.group(2) ?? match.group(3);
  }

  /// Reads [script] and extracts its `--start-app` package, memoized in
  /// [cache] by file path. Unreadable files cache null so they are not
  /// re-read on every rebuild.
  static String? packageForScript(File script, Map<String, String?> cache) {
    if (cache.containsKey(script.path)) return cache[script.path];
    String? pkg;
    try {
      pkg = extractStartAppPackage(script.readAsStringSync());
    } catch (_) {
      pkg = null;
    }
    cache[script.path] = pkg;
    return pkg;
  }

  /// Loads cached icons for [packages] into [into], skipping keys already
  /// present. Returns true if anything was added (caller decides whether to
  /// rebuild).
  static Future<bool> hydrateCachedIcons(
    Iterable<String> packages,
    Map<String, File?> into,
  ) async {
    var changed = false;
    for (final pkg in packages) {
      if (into.containsKey(pkg)) continue;
      into[pkg] = await AppIconCache.getCachedIconIfExists(pkg);
      changed = true;
    }
    return changed;
  }

  /// Renames [file] to [newBaseName] (keeping its extension) and writes
  /// [content]. Returns null, touching nothing, when another file already has
  /// that name. A change of letter case only is a rename of the same file.
  static Future<File?> saveScript(
    File file,
    String newBaseName,
    String content,
  ) async {
    final targetPath = p.join(
      p.dirname(file.path),
      '$newBaseName${p.extension(file.path)}',
    );
    var target = file;
    if (targetPath != file.path) {
      // Only Linux file systems are case-sensitive; elsewhere a.sh and A.sh
      // are one file.
      final sameFile =
          !Platform.isLinux &&
          targetPath.toLowerCase() == file.path.toLowerCase();
      if (!sameFile && await File(targetPath).exists()) return null;
      target = await file.rename(targetPath);
    }
    await target.writeAsString(content);
    return target;
  }

  /// Creates a starter script in [directory] under the first free
  /// "New script" name and returns it.
  static Future<File> createScript(String directory) async {
    final ext = scriptExtensions.first;
    var name = 'New script';
    var n = 1;
    while (await File(p.join(directory, '$name$ext')).exists()) {
      name = 'New script (${n++})';
    }
    final file = File(p.join(directory, '$name$ext'));
    await file.writeAsString(
      Platform.isWindows
          ? '@echo off\nscrcpy\npause\n'
          : '#!/bin/bash\nscrcpy\n',
    );
    if (!Platform.isWindows) await Process.run('chmod', ['+x', file.path]);
    return file;
  }

  /// Copies the script files in [paths] into [directory]. Files that are not
  /// scripts or already exist there are skipped; failures are listed in
  /// errors.
  static Future<({int copied, int skipped, List<String> errors})>
  copyIntoFolder(List<String> paths, String directory) async {
    var copied = 0;
    var skipped = 0;
    final errors = <String>[];
    for (final filePath in paths) {
      final fileName = p.basename(filePath);
      try {
        final targetPath = p.join(directory, fileName);
        if (!isScriptFile(filePath) || await File(targetPath).exists()) {
          skipped++;
          continue;
        }
        final source = File(filePath);
        if (!await source.exists()) {
          errors.add('File not found: $fileName');
          continue;
        }
        await source.copy(targetPath);
        copied++;
      } catch (e) {
        LogService.error(
          'ScriptRepository/copyIntoFolder',
          'Error copying $fileName',
          err: e,
        );
        errors.add('Error copying $fileName: $e');
      }
    }
    return (copied: copied, skipped: skipped, errors: errors);
  }

  /// Scans [directory] for script files: root files first, then one group
  /// per subdirectory (alphabetical), each group sorted by filename.
  static Future<List<ScriptGroup>> loadGroups(String directory) async {
    if (directory.isEmpty) return [];
    final dir = Directory(directory);
    if (!await dir.exists()) return [];

    int byName(FileSystemEntity a, FileSystemEntity b) => p
        .basename(a.path)
        .toLowerCase()
        .compareTo(p.basename(b.path).toLowerCase());

    final entities = await dir.list().toList();
    final rootFiles =
        entities.whereType<File>().where((f) => isScriptFile(f.path)).toList()
          ..sort(byName);
    final subDirs = entities.whereType<Directory>().toList()..sort(byName);

    final groups = <ScriptGroup>[];
    if (rootFiles.isNotEmpty) {
      groups.add(ScriptGroup(name: 'Root', isRoot: true, files: rootFiles));
    }
    for (final subDir in subDirs) {
      final subFiles =
          (await subDir.list().toList())
              .whereType<File>()
              .where((f) => isScriptFile(f.path))
              .toList()
            ..sort(byName);
      if (subFiles.isNotEmpty) {
        groups.add(
          ScriptGroup(
            name: p.basename(subDir.path),
            isRoot: false,
            files: subFiles,
          ),
        );
      }
    }
    return groups;
  }
}
