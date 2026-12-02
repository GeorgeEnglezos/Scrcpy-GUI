/// Reads the options out of a scrcpy command line.
library;

import 'package:path/path.dart' as p;

import '../models/scrcpy_instance_model.dart';
import 'shell_runner.dart';

/// [command]'s options as flag -> value ('' for a switch). Short flag
/// clusters such as -nK count as -n and -K; a lone short flag followed by a
/// plain token takes it as its value (-r file.mp4), since scrcpy has no
/// positional arguments.
Map<String, String> scrcpyOptions(String? command) {
  final tokens = ShellRunner.tokenizeCommand(command ?? '');
  final opts = <String, String>{};
  bool valueFollows(int i) =>
      i + 1 < tokens.length && !tokens[i + 1].startsWith('-');
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (token.startsWith('--')) {
      final eq = token.indexOf('=');
      if (eq != -1) {
        opts[token.substring(0, eq)] = token.substring(eq + 1);
      } else {
        opts[token] = valueFollows(i) ? tokens[++i] : '';
      }
    } else if (RegExp(r'^-[A-Za-z]$').hasMatch(token)) {
      opts[token] = valueFollows(i) ? tokens[++i] : '';
    } else if (RegExp(r'^-[A-Za-z]+$').hasMatch(token)) {
      for (final c in token.substring(1).split('')) {
        opts['-$c'] = '';
      }
    }
  }
  return opts;
}

/// What an instance started with [command] does (Official-docs:
/// recording.md, virtual-display.md, camera.md, control.md, window.md,
/// otg.md, video.md).
InstanceModes instanceModes(String? command) {
  final opts = scrcpyOptions(command);
  bool has(String flag) => opts.containsKey(flag);
  final record = opts['--record'] ?? opts['-r'];
  final display = opts['--new-display'];
  return InstanceModes(
    // A Windows path splits on backslashes on every platform.
    recordFile: record == null || record.isEmpty
        ? null
        : p.windows.basename(record),
    // The value is WxH, WxH/dpi or /dpi; only the size is shown.
    virtualDisplay: display?.split('/').first,
    camera: opts['--video-source'] == 'camera',
    viewOnly: has('--no-control') || has('-n'),
    noWindow: has('--no-window'),
    otg: has('--otg'),
    audioOnly: has('--no-video'),
  );
}
