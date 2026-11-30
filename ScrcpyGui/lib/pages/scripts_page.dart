import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import '../widgets/app_snackbar.dart';
import 'package:desktop_drop/desktop_drop.dart';
import '../services/log_service.dart';
import '../services/script_repository.dart';
import '../services/settings_service.dart';
import '../theme/app_theme_colors.dart';
import '../widgets/script_tile.dart';
import '../widgets/page_header.dart';
import '../widgets/panel_section.dart';

class ScriptsPage extends StatefulWidget {
  const ScriptsPage({super.key});

  @override
  State<ScriptsPage> createState() => _ScriptsPageState();
}

class _ScriptsPageState extends State<ScriptsPage> {
  final SettingsService _settingsService = SettingsService();
  bool _isLoading = true;
  List<ScriptGroup> _batFileGroups = [];
  String _currentDirectory = '';
  bool _isDragging = false;
  final Map<String, String?> _scriptPackageByPath = {};
  final Map<String, File?> _scriptIconByPackage = {};

  List<String> get _scriptExtensions => ScriptRepository.scriptExtensions;

  // Handle dropped files
  Future<void> _handleDroppedFiles(List<String> filePaths) async {
    if (_currentDirectory.isEmpty) return;

    final (:copied, :skipped, :errors) = await ScriptRepository.copyIntoFolder(
      filePaths,
      _currentDirectory,
    );

    // Show result
    if (mounted) {
      String message = '';
      if (copied > 0) {
        message += '$copied file(s) copied successfully';
      }
      if (skipped > 0) {
        if (message.isNotEmpty) message += '\n';
        message += '$skipped file(s) skipped (not a script or already there)';
      }
      if (errors.isNotEmpty) {
        if (message.isNotEmpty) message += '\n';
        message += errors.join('\n');
      }

      showAppSnackBar(
        context,
        message,
        type: errors.isNotEmpty
            ? AppSnackBarType.warning
            : AppSnackBarType.success,
      );

      // Refresh the file list
      if (copied > 0) {
        await _loadBatFiles();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _settingsService.loadSettings();
    setState(() {
      _currentDirectory = settings.batDirectory;
      _isLoading = false;
    });
    await _loadBatFiles();
  }

  Future<void> _loadBatFiles() async {
    if (_currentDirectory.isEmpty) return;

    final directory = Directory(_currentDirectory);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    try {
      final groups = await ScriptRepository.loadGroups(_currentDirectory);
      setState(() {
        _batFileGroups = groups;
      });
      await _hydrateScriptIcons(groups);
    } catch (e) {
      LogService.error(
        'ScriptsPage/loadScripts',
        'Failed to load script files',
        err: e,
      );
      if (mounted) {
        showAppSnackBar(
          context,
          'Error loading script files: $e',
          type: AppSnackBarType.error,
        );
      }
    }
  }

  String? _extractScriptPackage(File file) =>
      ScriptRepository.packageForScript(file, _scriptPackageByPath);

  Future<void> _hydrateScriptIcons(List<ScriptGroup> groups) async {
    final packages = <String>{};
    for (final group in groups) {
      for (final file in group.files) {
        final packageName = _extractScriptPackage(file);
        if (packageName != null) {
          packages.add(packageName);
        }
      }
    }
    if (packages.isEmpty) return;

    final changed = await ScriptRepository.hydrateCachedIcons(
      packages,
      _scriptIconByPackage,
    );
    if (changed && mounted) {
      setState(() {});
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
      body: DropTarget(
        onDragEntered: (details) {
          setState(() {
            _isDragging = true;
          });
        },
        onDragExited: (details) {
          setState(() {
            _isDragging = false;
          });
        },
        onDragDone: (details) {
          setState(() {
            _isDragging = false;
          });
          final filePaths = details.files.map((file) => file.path).toList();
          _handleDroppedFiles(filePaths);
        },
        child: Column(
          children: [
            PageHeader(
              icon: Icons.terminal,
              title: Platform.isWindows ? 'Batch Scripts' : 'Shell Scripts',
              subtitle:
                  '$_scriptCount script${_scriptCount == 1 ? '' : 's'}, drop ${_scriptExtensions.join(' or ')} files here to add',
              actions: [
                IconButton(
                  onPressed: _loadBatFiles,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
                ElevatedButton.icon(
                  onPressed: _createScript,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Script'),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                // Same outer padding and gaps as the App Drawer.
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_isDragging || _batFileGroups.isEmpty) ...[
                      _buildDropZone(),
                      const SizedBox(height: 16),
                    ],
                    // Groups
                    if (_batFileGroups.isEmpty)
                      _buildEmptyState()
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final group in _batFileGroups)
                            _buildGroupSection(group),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int get _scriptCount =>
      _batFileGroups.fold(0, (sum, g) => sum + g.files.length);

  /// Creates an empty script with a free name and opens it in the editor.
  Future<void> _createScript() async {
    if (_currentDirectory.isEmpty) {
      showAppSnackBar(
        context,
        'Set a scripts folder in Settings first.',
        type: AppSnackBarType.warning,
      );
      return;
    }
    final ext = _scriptExtensions.first;
    var name = 'New script';
    var n = 1;
    try {
      while (await File(path.join(_currentDirectory, '$name$ext')).exists()) {
        name = 'New script (${n++})';
      }
      final file = File(path.join(_currentDirectory, '$name$ext'));
      await file.writeAsString(
        Platform.isWindows
            ? '@echo off\nscrcpy\npause\n'
            : '#!/bin/bash\nscrcpy\n',
      );
      if (!Platform.isWindows) await Process.run('chmod', ['+x', file.path]);
      await _loadBatFiles();
      if (mounted && await editScript(context, file)) await _loadBatFiles();
    } catch (e) {
      LogService.error('ScriptsPage/createScript', 'Failed to create', err: e);
      if (mounted) {
        showAppSnackBar(
          context,
          'Failed to create script: $e',
          type: AppSnackBarType.error,
        );
      }
    }
  }

  Widget _buildDropZone() {
    final scriptTypes = _scriptExtensions.join(', ');
    final textColor = context.appTextSecondary;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _isDragging
            ? context.appPrimary.withValues(alpha: 0.2)
            : context.appSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDragging
              ? context.appPrimary
              : textColor.withValues(alpha: 0.3),
          width: 2,
          strokeAlign: BorderSide.strokeAlignInside,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isDragging ? Icons.file_download : Icons.file_upload,
            size: 48,
            color: _isDragging
                ? context.appPrimary
                : textColor.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isDragging
                      ? 'Drop files here to copy them'
                      : 'Drag & Drop Scripts Here',
                  style: TextStyle(
                    color: _isDragging
                        ? context.appPrimary
                        : context.appTextPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Supported formats: $scriptTypes',
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Files will be copied to: $_currentDirectory',
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final scriptTypes = _scriptExtensions.join(', ');
    final textColor = context.appTextSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 64,
              color: textColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No script files found',
              style: TextStyle(color: textColor, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Place script files ($scriptTypes) in:\n$_currentDirectory',
              style: TextStyle(
                color: textColor.withValues(alpha: 0.7),
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Or create subfolders to organize them into groups',
              style: TextStyle(
                color: textColor.withValues(alpha: 0.7),
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupSection(ScriptGroup group) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PanelSection(
        icon: group.isRoot ? Icons.folder_special : Icons.folder,
        title: group.name,
        count: group.files.length,
        accentColor: context.appPrimary,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final file in group.files)
              ScriptTile(
                file: file,
                iconFile: _scriptIconByPackage[_extractScriptPackage(file)],
                onChanged: _loadBatFiles,
              ),
          ],
        ),
      ),
    );
  }
}
