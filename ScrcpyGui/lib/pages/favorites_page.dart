import 'package:flutter/material.dart';
import '../widgets/page_header.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import '../widgets/app_snackbar.dart';
import 'package:scrcpy_gui_prod/widgets/command_panel.dart';
import 'package:scrcpy_gui_prod/widgets/package_icon.dart';
import 'package:scrcpy_gui_prod/widgets/surrounding_panel.dart';
import '../services/commands_service.dart';
import '../services/device_manager_service.dart';
import '../services/log_service.dart';
import '../services/script_repository.dart';
import '../services/adb_service.dart';
import '../utils/command_executor.dart';
import '../theme/app_theme_colors.dart';

String _display(String cmd) => AdbService.toDisplayCommand(cmd);

String _runsLabel(int? count) => count == 1 ? '1 run' : '${count ?? 0} runs';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final CommandsService _commandsService = CommandsService();
  final Map<String, File?> _iconByPackage = {};

  String lastCommand = '';
  List<String> favorites = [];
  List<String> mostUsed = [];
  Map<String, int> runCounts = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final commands = await _commandsService.loadCommands();
      if (!mounted) return;

      setState(() {
        lastCommand = commands.lastCommand;
        favorites = commands.favorites;
        mostUsed = commands.getTopMostUsed(limit: 10);
        runCounts = commands.mostUsed;
        isLoading = false;
      });

      final allCommands = <String>{
        if (lastCommand.isNotEmpty) lastCommand,
        ...favorites,
        ...mostUsed,
      };
      await _hydrateCommandIcons(allCommands);
    } catch (e) {
      LogService.error('FavoritesPage/loadData', 'Failed to load', err: e);
      if (mounted) {
        setState(() => isLoading = false);
        showAppSnackBar(
          context,
          'Error loading data: $e',
          type: AppSnackBarType.error,
        );
      }
    }
  }

  bool _hasFlag(String command, String flagName) {
    final target = flagName.toLowerCase();
    final tokens = command.toLowerCase().split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (token == '--$target' || token == '-$target') return true;
      if (token.startsWith('--$target=') || token.startsWith('-$target=')) {
        return true;
      }
    }
    return false;
  }

  Future<void> _hydrateCommandIcons(Set<String> commands) async {
    final packages = <String>{};
    for (final command in commands) {
      final packageName = ScriptRepository.extractStartAppPackage(command);
      if (packageName != null && packageName.isNotEmpty) {
        packages.add(packageName);
      }
    }
    if (packages.isEmpty) return;

    final changed = await ScriptRepository.hydrateCachedIcons(
      packages,
      _iconByPackage,
    );
    if (changed && mounted) {
      setState(() {});
    }
  }

  Widget _buildFlagIcon(IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Icon(icon, size: 16, color: context.appTextSecondary),
    );
  }

  Widget _buildCommandLeadingIcons(String command) {
    final packageName = ScriptRepository.extractStartAppPackage(command);
    final items = <Widget>[];

    if (packageName != null && packageName.isNotEmpty) {
      final iconFile = _iconByPackage[packageName];
      items.add(
        Tooltip(
          message: packageName,
          child: PackageIcon(iconFile: iconFile),
        ),
      );
    }

    if (_hasFlag(command, 'record')) {
      items.add(_buildFlagIcon(Icons.videocam, 'Recording'));
    }
    if (_hasFlag(command, 'new-display')) {
      items.add(_buildFlagIcon(Icons.monitor, 'New display window'));
    }
    if (_hasFlag(command, 'turn-screen-off')) {
      items.add(_buildFlagIcon(Icons.dark_mode, 'Turn screen off'));
    }
    // Fixed width so every row's command starts on the same edge.
    return SizedBox(width: 88, child: Wrap(spacing: 8, children: items));
  }

  Future<void> _deleteFromFavorites(int index) async {
    final command = favorites[index];
    final removedAt = await _commandsService.removeFromFavorites(command);
    await _loadData();
    if (!mounted || removedAt < 0) return;
    _showUndo('Removed from favorites', () async {
      await _commandsService.restoreFavorite(command, removedAt);
    });
  }

  Future<void> _removeFromMostUsed(String command) async {
    final count = await _commandsService.removeFromMostUsed(command);
    await _loadData();
    if (!mounted || count == null) return;
    _showUndo('Removed from Most Used', () async {
      await _commandsService.restoreMostUsed(command, count);
    });
  }

  void _showUndo(String message, Future<void> Function() restore) {
    showAppSnackBar(
      context,
      message,
      duration: const Duration(seconds: 5),
      clearFirst: true,
      actionLabel: 'Undo',
      onAction: () async {
        await restore();
        if (mounted) await _loadData();
      },
    );
  }

  /// Runs a stored (device-agnostic) command on the currently selected device.
  Future<void> _runCommand(String stored, String source) async {
    final deviceManager = context.read<DeviceManagerService>();
    final serial = deviceManager.selectedDevice;
    final blocked = deviceManager.runBlockedReason(serial, stored);
    if (blocked != null) {
      showAppSnackBar(context, blocked, type: AppSnackBarType.error);
      return;
    }
    await CommandExecutor.executeCommand(
      context,
      AdbService.applySerial(stored, serial),
      source: source,
    );
    if (mounted) await _loadData();
  }

  /// Downloads a stored command as a script, baking in the current device so
  /// the static file targets it (a script cannot resolve the device at run
  /// time). With no device selected it stays serial-free for scrcpy to
  /// auto-select.
  void _downloadCommand(String stored) {
    final serial = context.read<DeviceManagerService>().selectedDevice;
    CommandExecutor.generateScript(
      context,
      AdbService.applySerial(stored, serial),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.appPrimary),
      );
    }

    return Scaffold(
      backgroundColor: context.appBackground,
      body: Column(
        children: [
          const PageHeader(
            icon: Icons.save,
            title: 'Favorites',
            subtitle: 'Saved and recent commands',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  SurroundingPanel(
                    icon: Icons.terminal,
                    title: 'Last Command',
                    contentPadding: const EdgeInsets.all(12),
                    child: lastCommand.isEmpty
                        ? Text(
                            'No command available',
                            style: TextStyle(color: context.appTextSecondary),
                          )
                        : CommandPanel(
                            command: lastCommand,
                            displayCommand: _display(lastCommand),
                            leading: _buildCommandLeadingIcons(lastCommand),
                            showDelete: false,
                            onRun: () => _runCommand(
                              lastCommand,
                              'Favorites/LastCommand',
                            ),
                            onDownload: () => _downloadCommand(lastCommand),
                          ),
                  ),

                  const SizedBox(height: 24),

                  SurroundingPanel(
                    icon: Icons.save,
                    title: 'Favorites',
                    contentPadding: const EdgeInsets.all(12),
                    child: favorites.isEmpty
                        ? Text(
                            'No favorite commands',
                            style: TextStyle(color: context.appTextSecondary),
                          )
                        : Column(
                            children: List.generate(
                              favorites.length,
                              (index) => CommandPanel(
                                command: favorites[index],
                                displayCommand: _display(favorites[index]),
                                leading: _buildCommandLeadingIcons(
                                  favorites[index],
                                ),
                                onRun: () => _runCommand(
                                  favorites[index],
                                  'Favorites/Favorites',
                                ),
                                onDownload: () =>
                                    _downloadCommand(favorites[index]),
                                onDelete: () => _deleteFromFavorites(index),
                              ),
                            ),
                          ),
                  ),

                  const SizedBox(height: 24),

                  SurroundingPanel(
                    icon: Icons.trending_up,
                    title: 'Most Used Commands',
                    contentPadding: const EdgeInsets.all(12),
                    child: mostUsed.isEmpty
                        ? Text(
                            'No most used commands',
                            style: TextStyle(color: context.appTextSecondary),
                          )
                        : Column(
                            children: List.generate(
                              mostUsed.length,
                              (index) => CommandPanel(
                                command: mostUsed[index],
                                displayCommand: _display(mostUsed[index]),
                                leading: _buildCommandLeadingIcons(
                                  mostUsed[index],
                                ),
                                note: _runsLabel(runCounts[mostUsed[index]]),
                                deleteTooltip: 'Remove from Most Used',
                                onRun: () => _runCommand(
                                  mostUsed[index],
                                  'Favorites/MostUsed',
                                ),
                                onDownload: () =>
                                    _downloadCommand(mostUsed[index]),
                                onDelete: () =>
                                    _removeFromMostUsed(mostUsed[index]),
                              ),
                            ),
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
