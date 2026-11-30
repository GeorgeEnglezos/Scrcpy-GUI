import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/app_snackbar.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../services/log_service.dart';
import '../services/shell_runner.dart';
import '../theme/app_theme_colors.dart';
import '../widgets/page_header.dart';
import '../theme/app_constants.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  // null = live session view
  String? _selectedLogFile;
  String? _selectedLogContent;
  List<File> _logFiles = [];
  bool _loadingFile = false;

  @override
  void initState() {
    super.initState();
    _refreshFileList();
  }

  Future<void> _refreshFileList() async {
    final dir = LogService.logFolderPath;
    if (dir == null) return;
    final d = Directory(dir);
    if (!await d.exists()) return;

    final files = await d
        .list()
        .where((e) => e is File && p.basename(e.path).startsWith('session_'))
        .cast<File>()
        .toList();

    files.sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));

    if (mounted) setState(() => _logFiles = files);
  }

  Future<void> _selectFile(File file) async {
    setState(() {
      _selectedLogFile = file.path;
      _loadingFile = true;
      _selectedLogContent = null;
    });
    String content;
    try {
      content = await file.readAsString();
    } catch (e) {
      LogService.error('LogsPage/selectFile', 'Failed to read log', err: e);
      content = 'Could not read this log file: $e';
    }
    // A slower read of an earlier pick must not replace a newer one.
    if (mounted && _selectedLogFile == file.path) {
      setState(() {
        _selectedLogContent = content;
        _loadingFile = false;
      });
    }
  }

  void _clearLive() {
    final removed = LogService.clear();
    if (removed.isEmpty) return;
    showAppSnackBar(
      context,
      'Cleared ${removed.length} log entr${removed.length == 1 ? 'y' : 'ies'}',
      duration: const Duration(seconds: 5),
      clearFirst: true,
      actionLabel: 'Undo',
      onAction: () => LogService.restore(removed),
    );
  }

  void _copyShown() {
    final text = _selectedLogFile == null
        ? LogService.formatEntries(LogService.entries)
        : _selectedLogContent ?? '';
    Clipboard.setData(ClipboardData(text: text));
    showAppSnackBar(
      context,
      'Copied to clipboard',
      type: AppSnackBarType.neutral,
    );
  }

  void _selectLive() {
    setState(() {
      _selectedLogFile = null;
      _selectedLogContent = null;
    });
  }

  String _friendlyName(String path) {
    final base = p.basenameWithoutExtension(path);
    // session_2026-03-22_14-05-30 → 2026-03-22 14:05:30
    return base
        .replaceFirst('session_', '')
        .replaceFirst('_', ' ')
        .replaceAllMapped(
          RegExp(r'(\d{2})-(\d{2})-(\d{2})$'),
          (m) => '${m[1]}:${m[2]}:${m[3]}',
        );
  }

  Color _levelColor(LogLevel level, BuildContext context) {
    switch (level) {
      case LogLevel.debug:
        return Colors.grey;
      case LogLevel.info:
        return context.appTextSecondary;
      case LogLevel.warning:
        return Colors.orange;
      case LogLevel.error:
        return Colors.redAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LogService>();
    final liveEntries = LogService.entries;
    final logFolder = LogService.logFolderPath;

    return Scaffold(
      backgroundColor: context.appBackground,
      body: Column(
        children: [
          PageHeader(
            icon: Icons.receipt_long,
            title: 'Logs',
            actions: [
              if (_selectedLogFile == null)
                IconButton(
                  onPressed: _clearLive,
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Clear current session logs',
                ),
              IconButton(
                onPressed:
                    _selectedLogFile == null || _selectedLogContent != null
                    ? _copyShown
                    : null,
                icon: const Icon(Icons.copy),
                tooltip: 'Copy log to clipboard',
              ),
              IconButton(
                onPressed: logFolder == null
                    ? null
                    : () => ShellRunner.openFolder(logFolder),
                icon: const Icon(Icons.folder_open),
                tooltip: 'Open folder',
              ),
              IconButton(
                onPressed: _refreshFileList,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh file list',
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Body: file list + content
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Left: file list ─────────────────────────────────────────
                        SizedBox(
                          width: 200,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Live session entry
                              _FileListTile(
                                label: 'Current session',
                                icon: Icons.circle,
                                iconColor: Colors.greenAccent,
                                selected: _selectedLogFile == null,
                                onTap: _selectLive,
                              ),
                              const SizedBox(height: 4),
                              const Divider(),
                              const SizedBox(height: 4),
                              if (_logFiles.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    'No saved logs',
                                    style: TextStyle(
                                      color: context.appTextSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              else
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _logFiles.length,
                                    itemBuilder: (context, i) {
                                      final file = _logFiles[i];
                                      return _FileListTile(
                                        label: _friendlyName(file.path),
                                        icon: Icons.description_outlined,
                                        selected: _selectedLogFile == file.path,
                                        onTap: () => _selectFile(file),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 16),
                        const VerticalDivider(),
                        const SizedBox(width: 16),

                        // ── Right: content ───────────────────────────────────────────
                        Expanded(
                          child: _selectedLogFile == null
                              ? _LiveView(
                                  entries: liveEntries,
                                  levelColor: (level) =>
                                      _levelColor(level, context),
                                )
                              : _loadingFile
                              ? const Center(child: CircularProgressIndicator())
                              : _FileView(content: _selectedLogContent ?? ''),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _FileListTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _FileListTile({
    required this.label,
    required this.icon,
    this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? context.appPrimary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: iconColor ?? textColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? context.appPrimary : textColor,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveView extends StatefulWidget {
  final List<LogEntry> entries;
  final Color Function(LogLevel) levelColor;

  const _LiveView({required this.entries, required this.levelColor});

  @override
  State<_LiveView> createState() => _LiveViewState();
}

class _LiveViewState extends State<_LiveView> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_LiveView old) {
    super.didUpdateWidget(old);
    // Follow new lines only while the view is at the bottom, so reading
    // older lines is not interrupted.
    final atBottom =
        !_scroll.hasClients ||
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 24;
    if (atBottom &&
        // Length stops changing once the list is capped, so compare the
        // newest entry instead.
        !identical(widget.entries.lastOrNull, old.entries.lastOrNull)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return Center(
        child: Text(
          'No logs yet.',
          style: TextStyle(color: context.appTextSecondary),
        ),
      );
    }

    return ListView.builder(
      controller: _scroll,
      itemCount: widget.entries.length,
      itemBuilder: (context, index) {
        final e = widget.entries[index];
        final ts = e.timestamp
            .toIso8601String()
            .replaceFirst('T', ' ')
            .substring(0, 23);
        final color = widget.levelColor(e.level);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ts,
                style: kMonoStyle.copyWith(
                  fontSize: 12,
                  color: context.appTextSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '[${e.level.name.toUpperCase().padRight(5)}]',
                style: kMonoStyle.copyWith(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${e.source}:',
                style: kMonoStyle.copyWith(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SelectableText(
                  e.message,
                  style: kMonoStyle.copyWith(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FileView extends StatelessWidget {
  final String content;

  const _FileView({required this.content});

  @override
  Widget build(BuildContext context) {
    if (content.isEmpty) {
      return Center(
        child: Text(
          'Empty log file.',
          style: TextStyle(color: context.appTextSecondary),
        ),
      );
    }

    return SingleChildScrollView(
      child: SelectableText(
        content,
        style: kMonoStyle.copyWith(
          fontSize: 12,
          color: context.appTextSecondary,
        ),
      ),
    );
  }
}
