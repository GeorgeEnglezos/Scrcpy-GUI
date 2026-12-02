/// App Drawer dialogs: create/rename/manage groups and fetch-missing.
///
/// Top-level functions taking explicit parameters; no page state captured.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/app_icon_controller.dart';
import '../../services/icon_fetch_strategy.dart';
import '../../services/log_service.dart';
import '../../theme/app_theme_colors.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/custom_dropdown.dart';
import '../../widgets/icon_fetch_method_picker.dart';
import 'app_drawer_tiles.dart';

/// Creates a new group; when [movePackage] is given, moves that package into
/// the freshly created group.
Future<void> showCreateGroupDialog(
  BuildContext context,
  AppIconController controller, {
  String? movePackage,
}) async {
  await showDialog(
    context: context,
    builder: (ctx) => _GroupNameDialog(
      title: 'New Group',
      actionLabel: 'Create',
      validate: controller.groupNameError,
      onSubmit: (name) {
        controller.createGroup(name);
        if (movePackage != null) {
          controller.moveToGroup(
            movePackage,
            controller.appDrawerSettings.groups.length - 1,
          );
        }
      },
    ),
  );
}

/// Renames the group at [index]; [setDialogState] refreshes the caller's
/// surrounding UI (manage-groups dialog or the page) after the rename.
Future<void> showRenameGroupDialog(
  BuildContext context,
  AppIconController controller,
  int index,
  void Function(void Function()) setDialogState,
) async {
  await showDialog(
    context: context,
    builder: (ctx) => _GroupNameDialog(
      title: 'Rename Group',
      actionLabel: 'Rename',
      initialName: controller.appDrawerSettings.groups[index].name,
      validate: (name) => controller.groupNameError(name, ignoreIndex: index),
      onSubmit: (name) {
        controller.renameGroup(index, name);
        setDialogState(() {});
      },
    ),
  );
}

/// Name prompt shared by Create and Rename. Keeps itself open and shows the
/// reason inline while [validate] rejects the name.
class _GroupNameDialog extends StatefulWidget {
  final String title;
  final String actionLabel;
  final String initialName;
  final String? Function(String name) validate;
  final void Function(String name) onSubmit;

  const _GroupNameDialog({
    required this.title,
    required this.actionLabel,
    this.initialName = '',
    required this.validate,
    required this.onSubmit,
  });

  @override
  State<_GroupNameDialog> createState() => _GroupNameDialogState();
}

class _GroupNameDialogState extends State<_GroupNameDialog> {
  // Owned here, not by the caller: the close animation still builds the
  // field after showDialog returns.
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final error = widget.validate(name);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    widget.onSubmit(name);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.appSurface,
      title: Text(
        widget.title,
        style: TextStyle(color: context.appTextPrimary),
      ),
      content: TextField(
        controller: _name,
        autofocus: true,
        style: TextStyle(color: context.appTextPrimary),
        decoration: InputDecoration(
          hintText: 'Group name',
          hintStyle: TextStyle(color: context.appTextSecondary),
          errorText: _error,
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: context.appTextSecondary),
          ),
        ),
        ElevatedButton(onPressed: _submit, child: Text(widget.actionLabel)),
      ],
    );
  }
}

/// Deletes the group at [index] and offers Undo, which puts it back with its
/// apps at the same position. [onChanged] refreshes a caller that does not
/// listen to [controller] (the Manage Groups dialog).
void deleteGroupWithUndo(
  BuildContext context,
  AppIconController controller,
  int index, {
  VoidCallback? onChanged,
}) {
  final removed = controller.deleteGroup(index);
  if (removed == null) return;
  onChanged?.call();
  showAppSnackBar(
    context,
    'Group "${removed.name}" deleted',
    duration: const Duration(seconds: 5),
    clearFirst: true,
    actionLabel: 'Undo',
    onAction: () {
      controller.restoreGroup(index, removed);
      onChanged?.call();
    },
  );
}

void showManageGroupsDialog(
  BuildContext context,
  AppIconController controller,
) {
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        final groups = controller.appDrawerSettings.groups;
        return AlertDialog(
          backgroundColor: ctx.appSurface,
          title: Row(
            children: [
              Icon(Icons.folder_outlined, color: context.appPrimary, size: 22),
              const SizedBox(width: 8),
              Text(
                'Manage Groups',
                style: TextStyle(color: ctx.appTextPrimary, fontSize: 16),
              ),
            ],
          ),
          content: SizedBox(
            width: 400,
            height: 400,
            // Own messenger so the Undo snackbar shows inside the dialog,
            // where it can be tapped, not under the modal barrier.
            child: ScaffoldMessenger(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: Column(
                  children: [
                    Expanded(
                      child: groups.isEmpty
                          ? Center(
                              child: Text(
                                'No groups yet. Create one below.',
                                style: TextStyle(
                                  color: ctx.appTextSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: groups.length,
                              itemBuilder: (ctx, index) {
                                final group = groups[index];
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ctx.appBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: ctx.appDivider),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.folder,
                                        size: 20,
                                        color: context.appPrimary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => showRenameGroupDialog(
                                            context,
                                            controller,
                                            index,
                                            setDialogState,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  group.name,
                                                  style: TextStyle(
                                                    color: ctx.appTextPrimary,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '(${group.items.length})',
                                                style: TextStyle(
                                                  color: ctx.appTextSecondary,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (group.isAutoGenerated) ...[
                                                const SizedBox(width: 4),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: context.appPrimary
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'auto',
                                                    style: TextStyle(
                                                      color: context.appPrimary,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.arrow_upward,
                                          size: 18,
                                          color: index > 0
                                              ? ctx.appTextSecondary
                                              : ctx.appDivider,
                                        ),
                                        tooltip: 'Move Up',
                                        onPressed: index > 0
                                            ? () {
                                                controller.reorderGroup(
                                                  index,
                                                  index - 1,
                                                );
                                                setDialogState(() {});
                                              }
                                            : null,
                                        splashRadius: 16,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.arrow_downward,
                                          size: 18,
                                          color: index < groups.length - 1
                                              ? ctx.appTextSecondary
                                              : ctx.appDivider,
                                        ),
                                        tooltip: 'Move Down',
                                        onPressed: index < groups.length - 1
                                            ? () {
                                                controller.reorderGroup(
                                                  index,
                                                  index + 1,
                                                );
                                                setDialogState(() {});
                                              }
                                            : null,
                                        splashRadius: 16,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: Colors.red.shade300,
                                        ),
                                        tooltip: 'Delete group',
                                        onPressed: () => deleteGroupWithUndo(
                                          ctx,
                                          controller,
                                          index,
                                          onChanged: () =>
                                              setDialogState(() {}),
                                        ),
                                        splashRadius: 16,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => showCreateGroupDialog(
                          context,
                          controller,
                        ).then((_) => setDialogState(() {})),
                        icon: Icon(
                          Icons.add,
                          size: 18,
                          color: context.appPrimary,
                        ),
                        label: Text(
                          'Add Group',
                          style: TextStyle(color: context.appPrimary),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: context.appPrimary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    ),
  );
}

/// Shows the fetch-missing-icons dialog and starts the fetch on confirm.
///
/// The method picked here is saved only on Continue. With nothing missing,
/// Continue becomes "Refresh all icons" and refetches every app.
Future<void> showFetchMissingDialog(BuildContext context) async {
  final controller = context.read<AppIconController>();
  final missingCount = controller.missingPackages.length;

  var method = controller.appDrawerSettings.iconFetchMethod;
  var autoInstall = false;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) {
        return AlertDialog(
          backgroundColor: ctx.appSurface,
          title: Text(
            'Fetch Missing Icons & Labels',
            style: TextStyle(color: ctx.appTextPrimary),
          ),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  missingCount > 0
                      ? '$missingCount app${missingCount == 1 ? '' : 's'} '
                            'have missing icons or labels.'
                      : 'All apps are up to date.',
                  style: TextStyle(color: ctx.appTextSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                CustomDropdown(
                  label: 'Fetch method',
                  value: iconFetchMethodName(method),
                  items: [
                    for (final m in IconFetchMethod.values)
                      iconFetchMethodName(m),
                  ],
                  onChanged: (value) => setDialogState(() {
                    method = IconFetchMethod.values.firstWhere(
                      (m) => iconFetchMethodName(m) == value,
                      orElse: () => method,
                    );
                  }),
                ),
                if (method == IconFetchMethod.helperApk) ...[
                  const SizedBox(height: 8),
                  CheckboxRow(
                    label: 'Auto-install via ADB',
                    value: autoInstall,
                    onChanged: (v) =>
                        setDialogState(() => autoInstall = v ?? false),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => launchUrl(Uri.parse(kHelperApkSourceUrl)),
                    child: Row(
                      children: [
                        Icon(
                          Icons.open_in_new,
                          size: 12,
                          color: ctx.appTextSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Source: github.com/GeorgeEnglezos/android-icon-label-exporter-apk',
                            style: TextStyle(
                              color: ctx.appTextSecondary,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                'Cancel',
                style: TextStyle(color: ctx.appTextSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(missingCount > 0 ? 'Continue' : 'Refresh all icons'),
            ),
          ],
        );
      },
    ),
  );
  if (confirmed != true) return;

  // Before the fetch: the strategy is picked from the saved method.
  if (method != controller.appDrawerSettings.iconFetchMethod) {
    controller.setIconFetchMethod(method);
  }
  void onError(String message) {
    LogService.error('AppDrawer/fetchMissing', message);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message,
      type: AppSnackBarType.error,
      duration: const Duration(seconds: 6),
    );
  }

  if (missingCount > 0) {
    await controller.fetchMissingOnly(
      helperApkAutoInstall: autoInstall,
      onError: onError,
    );
  } else {
    await controller.fetchMissing(
      helperApkAutoInstall: autoInstall,
      onError: onError,
    );
  }
}
