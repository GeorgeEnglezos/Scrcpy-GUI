/// A script as a tile, with its Run, Edit, Open location and Delete actions.
/// Used as-is by both the Scripts tab and the App Drawer.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

import '../services/log_service.dart';
import '../services/script_repository.dart';
import '../services/shell_runner.dart';
import '../theme/app_theme_colors.dart';
import '../utils/command_executor.dart';
import 'app_snackbar.dart';
import 'package_icon.dart';
import '../theme/app_constants.dart';
import 'confirm_destructive.dart';

class ScriptTile extends StatelessWidget {
  final File file;

  /// Icon of the app the script starts, or null for a file icon.
  final File? iconFile;

  /// Called after the script was edited, renamed or deleted, so the caller
  /// can reload its list.
  final VoidCallback onChanged;

  const ScriptTile({
    super.key,
    required this.file,
    required this.iconFile,
    required this.onChanged,
  });

  void _run(BuildContext context) => CommandExecutor.executeScriptFile(
    context,
    file.path,
    source: 'ScriptTile/Run',
  );

  Future<void> _openLocation(BuildContext context) async {
    try {
      await ShellRunner.openFolder(path.dirname(file.path));
    } catch (e) {
      LogService.error('ScriptTile/openLocation', 'Failed to open', err: e);
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Failed to open file location: $e',
          type: AppSnackBarType.error,
        );
      }
    }
  }

  Future<void> _delete(BuildContext context) async {
    final name = path.basename(file.path);
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete $name?',
      message: 'The file is removed from disk.',
      action: 'Delete',
    );
    if (!confirmed) return;
    try {
      await file.delete();
    } catch (e) {
      LogService.error('ScriptTile/delete', 'Failed to delete', err: e);
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Failed to delete: $e',
          type: AppSnackBarType.error,
        );
      }
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    // Zero-width spaces let package-style names wrap at the dots.
    final name = path.basenameWithoutExtension(file.path).replaceAll('.', '.​');
    final muted = context.appTextSecondary;

    Widget action(IconData icon, String tip, VoidCallback onTap) => IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      color: muted,
      tooltip: tip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
    );

    return Tooltip(
      message: path.basename(file.path),
      waitDuration: const Duration(milliseconds: 500),
      child: Material(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _run(context),
          child: Container(
            width: 140,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.appDivider),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: FittedBox(
                    child: PackageIcon(
                      iconFile: iconFile,
                      fallbackIcon: Icons.insert_drive_file,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
                  child: Text(
                    name,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.appTextPrimary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    action(Icons.play_arrow, 'Run script', () => _run(context)),
                    action(Icons.edit, 'View / Edit script', () async {
                      if (await editScript(context, file)) onChanged();
                    }),
                    action(
                      Icons.folder_open,
                      'Open location',
                      () => _openLocation(context),
                    ),
                    action(
                      Icons.delete_outline,
                      'Delete script',
                      () => _delete(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A script folder: its heading, then its scripts as wrapping tiles.
/// Used inside the App Drawer's Scripts panel.
class ScriptGroupSection extends StatelessWidget {
  final ScriptGroup group;

  /// Icon of the app a script starts, or null for a file icon.
  final File? Function(File script) iconFor;
  final VoidCallback onChanged;

  const ScriptGroupSection({
    super.key,
    required this.group,
    required this.iconFor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              group.isRoot ? Icons.folder_special : Icons.folder,
              color: context.appPrimary,
              size: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                group.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.appTextPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${group.files.length}',
              style: TextStyle(color: context.appTextSecondary, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final file in group.files)
              ScriptTile(
                file: file,
                iconFile: iconFor(file),
                onChanged: onChanged,
              ),
          ],
        ),
      ],
    );
  }
}

/// Opens the script editor (name and content). Returns true once saved.
/// Creates a starter script in [directory] and opens it in the editor.
/// Cancelling the editor leaves no file behind. Returns whether it was saved.
Future<bool> createScriptAndEdit(BuildContext context, String directory) async {
  final file = await ScriptRepository.createScript(directory);
  final saved = context.mounted && await editScript(context, file);
  if (!saved && await file.exists()) await file.delete();
  return saved;
}

Future<bool> editScript(BuildContext context, File file) async {
  String content;
  try {
    content = await file.readAsString();
  } catch (e) {
    LogService.error('ScriptTile/editScript', 'Failed to read file', err: e);
    if (context.mounted) {
      showAppSnackBar(
        context,
        'Failed to read file: $e',
        type: AppSnackBarType.error,
      );
    }
    return false;
  }
  if (!context.mounted) return false;

  final fileName = path.basename(file.path);
  final nameController = TextEditingController(
    text: path.basenameWithoutExtension(file.path),
  );
  final contentController = TextEditingController(text: content);
  final ext = path.extension(file.path);
  var saved = false;
  String? nameError;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: ctx.appSurface,
        title: Text(
          'Edit Script: $fileName',
          style: TextStyle(color: ctx.appTextPrimary, fontSize: 16),
        ),
        content: SizedBox(
          width: 640,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'File Name',
                style: TextStyle(color: ctx.appTextSecondary, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                style: TextStyle(color: ctx.appTextPrimary),
                onChanged: (_) {
                  if (nameError != null) setDialogState(() => nameError = null);
                },
                decoration: InputDecoration(
                  errorText: nameError,
                  suffixText: ext,
                  suffixStyle: TextStyle(color: ctx.appTextSecondary),
                  filled: true,
                  fillColor: ctx.appInputFill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Content',
                style: TextStyle(color: ctx.appTextSecondary, fontSize: 12),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 400),
                child: TextField(
                  controller: contentController,
                  style: kMonoStyle.copyWith(
                    color: ctx.appTextPrimary,
                    fontSize: 13,
                  ),
                  maxLines: null,
                  expands: true,
                  // An expanding field is centred by its InputDecorator, which
                  // leaves a short script floating in the middle of the box.
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: ctx.appInputFill,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: ctx.appTextSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isEmpty) return;
              try {
                final target = await ScriptRepository.saveScript(
                  file,
                  newName,
                  contentController.text,
                );
                if (target == null) {
                  setDialogState(
                    () => nameError = 'A script with this name already exists',
                  );
                  return;
                }
                saved = true;
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  showAppSnackBar(
                    context,
                    'Script saved successfully',
                    type: AppSnackBarType.success,
                  );
                }
              } catch (e) {
                LogService.error(
                  'ScriptTile/editScript',
                  'Failed to save script',
                  err: e,
                );
                if (ctx.mounted) {
                  showAppSnackBar(
                    ctx,
                    'Failed to save: $e',
                    type: AppSnackBarType.error,
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );

  // Not disposed: the close animation still builds the fields after
  // showDialog returns, and unused controllers are simply collected.
  return saved;
}
