/// Command Executor
///
/// The single user-facing choke point for running commands and scripts:
/// logs the source, tracks scrcpy commands in history, respects the
/// open-in-new-window setting, and shows all snackbar/dialog feedback.
/// This is the only execution file that may import Flutter.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/adb_service.dart';
import '../services/commands_service.dart';
import '../services/device_manager_service.dart';
import '../services/log_service.dart';
import '../services/scrcpy_process_service.dart';
import '../services/settings_service.dart';
import '../services/shell_runner.dart';
import '../theme/app_theme_colors.dart';
import '../widgets/app_snackbar.dart';
import '../theme/app_constants.dart';

class CommandExecutor {
  /// Completes once the latest inline run's exit has been reported, so tests
  /// can wait for the real exit instead of a fixed delay.
  @visibleForTesting
  static Future<void>? lastExitReport;

  /// Universal entry point for running any shell command string.
  ///
  /// Respects the [SettingsService.currentSettings.openCmdWindows] setting:
  /// - true  → opens in a new terminal window
  /// - false → starts inline and returns once the process has started;
  ///   a non-zero exit later opens the output dialog as a failure, a zero
  ///   exit only logs the output
  ///
  /// Only tracks scrcpy commands in [CommandsService] history.
  /// All snackbar/dialog feedback is handled here; callers show nothing.
  ///
  /// [forceNewTerminal] always opens a new terminal window regardless of the
  /// `openCmdWindows` setting, for commands that need an interactive
  /// terminal (e.g. installers prompting for a sudo password).
  ///
  /// [showOutputOnSuccess] is for commands run only to read their output
  /// (`adb devices`, `scrcpy --version`): the inline run waits for the exit
  /// and shows the output of a successful run too.
  static Future<void> executeCommand(
    BuildContext context,
    String command, {
    String source = 'unknown',
    bool forceNewTerminal = false,
    bool showOutputOnSuccess = false,
  }) async {
    LogService.info(
      'CommandExecutor/executeCommand',
      'source=$source cmd=${LogService.sanitizeMessage(command)}',
    );
    if (!context.mounted) return;
    // A mirror session can outlive the page that started it, so the exit
    // report goes through the root navigator instead of [context].
    final navigator = Navigator.of(context, rootNavigator: true);
    showAppSnackBar(
      context,
      'Running command...',
      duration: const Duration(seconds: 1),
    );

    // Track only scrcpy commands (case-insensitive on Windows) so ADB and
    // utility commands don't pollute the history. The executable may appear
    // bare or quoted (paths with spaces).
    final exe = AdbService.scrcpyExecutable;
    final isScrcpy = [exe, '"$exe"'].any(
      (candidate) => Platform.isWindows
          ? command.toLowerCase().startsWith(candidate.toLowerCase())
          : command.startsWith(candidate),
    );
    if (isScrcpy) {
      await CommandsService().trackCommandExecution(command);
    }

    final openInNewWindow =
        forceNewTerminal ||
        (SettingsService.currentSettings?.openCmdWindows ?? false);

    if (openInNewWindow) {
      final launched = await ShellRunner.runCommandInNewTerminal(command);

      if (!context.mounted) return;
      showAppSnackBar(
        context,
        launched
            ? 'Started in new window: $command'
            : 'Could not open a terminal window. See the log for details.',
        type: launched ? AppSnackBarType.success : AppSnackBarType.error,
        duration: const Duration(seconds: 2),
        clearFirst: true,
      );
    } else {
      final Future<({String stdout, String stderr, int exitCode})> done;
      try {
        // scrcpy prints this with no usable device and then never exits.
        done = await ShellRunner.startCaptured(
          withoutPauseOnExit(command),
          fatalStderr: 'Server connection failed',
        );
      } catch (e) {
        LogService.error(
          'CommandExecutor/executeCommand',
          'Could not start ${LogService.sanitizeMessage(command)}: $e',
        );
        if (!context.mounted) return;
        showAppSnackBar(
          context,
          'Could not start command: $e',
          type: AppSnackBarType.error,
          clearFirst: true,
        );
        return;
      }

      final finished = done.then(
        (result) =>
            _reportExit(navigator, command, result, showOutputOnSuccess),
      );
      lastExitReport = finished;
      if (showOutputOnSuccess) {
        await finished;
        return;
      }
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Started',
          type: AppSnackBarType.success,
          duration: const Duration(seconds: 2),
          clearFirst: true,
        );
      }
      unawaited(finished);
    }
  }

  /// Runs [command] through [executeCommand] unless the selected device
  /// cannot take it (none connected, unauthorized, offline) or [conflict]
  /// is set; then shows the reason as an error snackbar, calls [onBlocked]
  /// with it and returns false.
  static Future<bool> runOnSelectedDevice(
    BuildContext context,
    String command, {
    required String source,
    String? conflict,
    void Function(String reason)? onBlocked,
  }) async {
    final devices = context.read<DeviceManagerService>();
    final blocked =
        devices.runBlockedReason(devices.selectedDevice, command) ?? conflict;
    if (blocked != null) {
      onBlocked?.call(blocked);
      showAppSnackBar(context, blocked, type: AppSnackBarType.error);
      return false;
    }
    await executeCommand(context, command, source: source);
    return true;
  }

  /// Drops every `--pause-on-exit` token (bare or with `=value`) outside
  /// double quotes. An inline run has no console, so scrcpy would wait
  /// forever on "Press Enter to continue..." and never exit.
  @visibleForTesting
  static String withoutPauseOnExit(String command) => command.replaceAllMapped(
    RegExp(r'"(?:\\"|[^"])*"|\s+--pause-on-exit(?:=\S*)?(?=\s|$)'),
    (m) {
      final match = m[0] ?? '';
      return match.startsWith('"') ? match : '';
    },
  );

  /// Logs how an inline command ended. Success is decided by the exit code:
  /// a non-zero exit opens the output dialog as a failure; a zero exit shows
  /// nothing unless [showOutputOnSuccess].
  static void _reportExit(
    NavigatorState navigator,
    String command,
    ({String stdout, String stderr, int exitCode}) result,
    bool showOutputOnSuccess,
  ) {
    final loggedCmd = LogService.sanitizeMessage(command);
    final failed = result.exitCode != 0;
    // scrcpy writes its own errors (e.g. an Android 11 audio-capture
    // failure) to stderr, so a failure shows both streams.
    final output = failed
        ? [result.stdout, result.stderr].where((s) => s.isNotEmpty).join('\n')
        : result.stdout.isNotEmpty
        ? result.stdout
        : result.stderr;
    if (failed) {
      LogService.error(
        'CommandExecutor/executeCommand',
        'Command exited ${result.exitCode}: $loggedCmd'
            '${result.stderr.isNotEmpty ? '\n${result.stderr}' : ''}',
      );
    } else if (output.isNotEmpty) {
      LogService.info(
        'CommandExecutor/executeCommand',
        'Output from $loggedCmd:\n$output',
      );
    }

    if (!navigator.mounted) return;
    final context = navigator.context;
    if (failed && ScrcpyProcessService.exitFollowsUserKill(DateTime.now())) {
      return;
    }
    if (failed) {
      _showOutputDialog(
        context,
        'Command failed (exit code ${result.exitCode}): $command',
        output,
      );
    } else if (showOutputOnSuccess) {
      ScaffoldMessenger.of(context).clearSnackBars();
      _showOutputDialog(context, 'Output for: $command', output);
    }
  }

  /// Shows a scrollable output dialog for inline command results.
  static void _showOutputDialog(
    BuildContext context,
    String title,
    String output,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.appSurface,
        titleTextStyle: TextStyle(
          color: dialogContext.appTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
        title: Text(title),
        content: SizedBox(
          width: 600,
          height: 400,
          child: SingleChildScrollView(
            child: SelectableText(
              output.isNotEmpty ? output : 'No output received.',
              style: kMonoStyle.copyWith(
                fontSize: 13,
                color: dialogContext.appTextPrimary,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Close',
              style: TextStyle(color: dialogContext.appPrimary),
            ),
          ),
        ],
      ),
    );
  }

  /// Runs a script file from disk in a new terminal window.
  ///
  /// Always opens a new window regardless of [SettingsService] settings.
  /// No success snackbar is shown; the terminal window is the feedback.
  /// Shows an error snackbar on failure.
  static Future<void> executeScriptFile(
    BuildContext context,
    String filePath, {
    String source = 'unknown',
  }) async {
    LogService.info(
      'CommandExecutor/executeScriptFile',
      'source=$source path="$filePath"',
    );
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      'Running script...',
      duration: const Duration(seconds: 1),
    );

    try {
      final launched = await ShellRunner.runScriptFileInNewTerminal(filePath);
      if (!launched) {
        if (!context.mounted) return;
        showAppSnackBar(
          context,
          'No terminal emulator found. Install one of: '
          'gnome-terminal, konsole, xfce4-terminal, lxterminal',
          type: AppSnackBarType.error,
        );
      }
    } catch (e) {
      LogService.error(
        'CommandExecutor/executeScriptFile',
        'executeScriptFile failed for "$filePath": $e',
      );
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Error running script: $e',
        type: AppSnackBarType.error,
      );
    }
  }

  /// Derives the base filename for a generated script from command flags.
  /// Returns joined name parts from --record and --start-app flags,
  /// falling back to 'scrcpy' if neither is present.
  @visibleForTesting
  static String deriveScriptBaseName(String command) {
    final nameParts = <String>[];

    if (command.contains('--record')) {
      nameParts.add('recording');
    }

    final packageRegex = RegExp(
      r'--start-app[=\s]+(?:\\?"([^"]+)\\?"|([^\s]+))',
    );
    final match = packageRegex.firstMatch(command);
    if (match != null) {
      final packageName = (match.group(1) ?? match.group(2) ?? '')
          .replaceAll(r'\"', '')
          .replaceAll('"', '')
          .replaceAll("'", '')
          .replaceAll(r'\', '');
      if (packageName.isNotEmpty) {
        nameParts.add(packageName);
      }
    }

    return nameParts.isEmpty ? 'scrcpy' : nameParts.join('_');
  }

  /// Saves [command] as a platform-appropriate script file in the configured
  /// downloads directory.
  ///
  /// [command] must already contain the full executable path
  /// (as produced by CommandNotifier.fullCommand).
  /// It is written verbatim into the script file.
  static Future<void> generateScript(
    BuildContext context,
    String command,
  ) async {
    final downloadsDir =
        SettingsService.currentSettings?.downloadsDirectory ?? '';

    if (downloadsDir.isEmpty) {
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Downloads directory not configured in settings',
        type: AppSnackBarType.error,
      );
      return;
    }

    try {
      final directory = Directory(downloadsDir);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final baseFilename = deriveScriptBaseName(command);

      String fileExtension;
      String fileContent;

      if (Platform.isWindows) {
        fileExtension = '.bat';
        fileContent = '@echo off\n$command\npause';
      } else if (Platform.isMacOS) {
        fileExtension = '.command';
        fileContent =
            '#!/bin/bash\n$command\nread -p "Press any key to continue..."';
      } else {
        fileExtension = '.sh';
        fileContent =
            '#!/bin/bash\n$command\nread -p "Press any key to continue..."';
      }

      // Find a free filename: try base first, then base (1), base (2), ...
      String filename = baseFilename;
      int counter = 1;
      while (await File('$downloadsDir/$filename$fileExtension').exists()) {
        filename = '$baseFilename ($counter)';
        counter++;
      }

      final file = File('$downloadsDir/$filename$fileExtension');
      await file.writeAsString(fileContent);

      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', file.path]);
      }

      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Saved to ${file.path}',
        type: AppSnackBarType.success,
      );
    } catch (e) {
      LogService.error(
        'CommandExecutor/generateScript',
        'Failed to save script',
        err: e,
      );
      if (!context.mounted) return;
      showAppSnackBar(
        context,
        'Error saving script: $e',
        type: AppSnackBarType.error,
      );
    }
  }
}
