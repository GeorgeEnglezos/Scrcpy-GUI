enum ConnectionType { usb, wireless, unknown }

/// What a running instance was started to do, read from its command line.
class InstanceModes {
  /// The recording's file name, or null when not recording.
  final String? recordFile;

  /// The virtual display's size ('' for the default size), or null.
  final String? virtualDisplay;
  final bool camera;
  final bool viewOnly;
  final bool noWindow;
  final bool otg;

  /// Mirrors sound only (--no-video).
  final bool audioOnly;

  const InstanceModes({
    this.recordFile,
    this.virtualDisplay,
    this.camera = false,
    this.viewOnly = false,
    this.noWindow = false,
    this.otg = false,
    this.audioOnly = false,
  });
}

class ScrcpyInstance {
  final int pid;

  /// The --serial the instance was started with, or null.
  final String? serial;
  final String? fullCommand;
  final String? windowTitle;
  final ConnectionType connectionType;
  final DateTime? startTime;
  final double? memoryUsage; // In MB
  final InstanceModes modes;

  const ScrcpyInstance({
    required this.pid,
    this.serial,
    this.fullCommand,
    this.windowTitle,
    this.connectionType = ConnectionType.unknown,
    this.startTime,
    this.memoryUsage,
    this.modes = const InstanceModes(),
  });

  /// How long it has run, short: "45s", "12m", "1h 03m".
  String uptimeAt(DateTime now) {
    final start = startTime;
    if (start == null) return '';
    final d = now.difference(start);
    if (d.inHours > 0) {
      return '${d.inHours}h ${(d.inMinutes % 60).toString().padLeft(2, '0')}m';
    }
    if (d.inMinutes > 0) return '${d.inMinutes}m';
    return '${d.inSeconds}s';
  }
}
