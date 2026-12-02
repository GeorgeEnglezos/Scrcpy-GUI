/// Keeps the Running Instances list: polls for scrcpy processes, tracks the
/// ones being closed, and notices mirrors whose phone went away.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/scrcpy_instance_model.dart';
import 'adb_service.dart';
import 'scrcpy_process_service.dart';

/// A mirror that lost its phone without the user closing it.
class InstanceExit {
  final String name;
  final String? fullCommand;
  final String? recordFile;

  const InstanceExit({required this.name, this.fullCommand, this.recordFile});
}

class RunningInstancesService extends ChangeNotifier {
  /// [devices] returns adb's current device list (DeviceManagerService
  /// polls it). [lister], [closer] and [forceCloser] are injectable for
  /// tests.
  RunningInstancesService({
    required this.devices,
    Future<List<ScrcpyInstance>> Function()? lister,
    Future<void> Function(int pid)? closer,
    Future<void> Function(int pid)? forceCloser,
    this.pollInterval = const Duration(seconds: 5),
  }) : _lister = lister ?? ScrcpyProcessService.getInstances,
       _closer = closer ?? ScrcpyProcessService.killProcess,
       _forceCloser = forceCloser ?? ScrcpyProcessService.forceKill;

  final List<AdbDevice> Function() devices;
  final Future<List<ScrcpyInstance>> Function() _lister;
  final Future<void> Function(int pid) _closer;
  final Future<void> Function(int pid) _forceCloser;
  final Duration pollInterval;

  List<ScrcpyInstance> _instances = const [];
  List<ScrcpyInstance> get instances => _instances;

  final Set<int> _closing = {};
  bool isClosing(int pid) => _closing.contains(pid);

  final List<InstanceExit> _exits = [];
  List<InstanceExit> get exits => List.unmodifiable(_exits);

  /// PIDs the user asked to close, so their exit raises no alert.
  final Set<int> _userClosed = {};

  /// PIDs already alerted, so a lingering mirror alerts once.
  final Set<int> _alerted = {};

  /// Mirrors that vanished while their phone still looked connected. adb's
  /// list can lag the unplug, so each gets one more poll to show it left.
  List<ScrcpyInstance> _vanishedRecheck = const [];

  /// Live mirrors whose phone was missing last poll. A mirror started with
  /// --pause-on-exit stays alive after an unplug, waiting for Enter; a
  /// second poll without its phone counts as lost, one alone may be a
  /// brief adb restart.
  Set<int> _phoneMissingOnce = const {};

  /// Each instance's name while its phone's model was known, for an alert
  /// raised after the phone left adb's list.
  final Map<int, String> _names = {};

  /// Whether [_instances] is a fresh poll to compare the next one with.
  /// False after a pause, when anything may have ended unseen.
  bool _baseline = false;

  /// Numbers each refresh, so a slow one never overwrites a newer result.
  int _seq = 0;
  Timer? _timer;
  bool _disposed = false;

  /// Polls now and every [pollInterval] until [stop].
  void start() {
    stop();
    _baseline = false;
    _vanishedRecheck = const [];
    _phoneMissingOnce = const {};
    refresh();
    _timer = Timer.periodic(pollInterval, (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refresh() async {
    final seq = ++_seq;
    final next = await _lister();
    if (_disposed || seq != _seq) return;
    if (_baseline) _noticeLostPhones(next);
    _baseline = _timer != null;
    final alive = {for (final i in next) i.pid};
    final rechecking = {for (final i in _vanishedRecheck) i.pid};
    _userClosed.retainWhere(alive.contains);
    _alerted.retainWhere(alive.contains);
    _names.removeWhere(
      (pid, _) => !alive.contains(pid) && !rechecking.contains(pid),
    );
    for (final i in next) {
      final model = _deviceFor(i)?.model;
      if (model != null || !_names.containsKey(i.pid)) {
        _names[i.pid] = displayName(i);
      }
    }
    _instances = next;
    notifyListeners();
  }

  /// Alerts for each mirror whose phone left adb's list (or went offline):
  /// one that vanished with it, or one still running without it. A mirror
  /// whose window the user closed keeps its phone, so it raises none.
  void _noticeLostPhones(List<ScrcpyInstance> next) {
    final alive = {for (final i in next) i.pid};
    final connected = {
      for (final d in devices())
        if (d.isReady) d.serial,
    };
    bool lost(ScrcpyInstance i) =>
        i.serial != null && !connected.contains(i.serial);

    final vanished = [
      ..._vanishedRecheck,
      ..._instances.where(
        (i) => !alive.contains(i.pid) && !_userClosed.contains(i.pid),
      ),
    ];
    final recheck = <ScrcpyInstance>[];
    for (final gone in vanished) {
      if (_alerted.contains(gone.pid) || gone.serial == null) continue;
      if (lost(gone)) {
        _alert(gone);
      } else if (!_vanishedRecheck.contains(gone)) {
        recheck.add(gone);
      }
    }
    _vanishedRecheck = recheck;

    final missing = <int>{};
    for (final live in next) {
      if (!lost(live) || _alerted.contains(live.pid)) continue;
      if (_closing.contains(live.pid)) continue;
      if (_phoneMissingOnce.contains(live.pid)) {
        _alert(live);
      } else {
        missing.add(live.pid);
      }
    }
    _phoneMissingOnce = missing;
  }

  void _alert(ScrcpyInstance instance) {
    _alerted.add(instance.pid);
    _exits.add(
      InstanceExit(
        name: _names[instance.pid] ?? displayName(instance),
        fullCommand: instance.fullCommand,
        recordFile: instance.modes.recordFile,
      ),
    );
  }

  void dismiss(InstanceExit exit) {
    _exits.remove(exit);
    notifyListeners();
  }

  /// Closes [pid] gracefully, letting a recording finish.
  Future<void> close(int pid) async {
    if (!_closing.add(pid)) return;
    _userClosed.add(pid);
    notifyListeners();
    await _closer(pid);
    if (_disposed) return;
    _closing.remove(pid);
    await refresh();
  }

  Future<void> closeAll(Iterable<int> pids) =>
      Future.wait([for (final pid in pids) close(pid)]);

  /// Ends [pid] at once; for a mirror that won't close.
  Future<void> forceClose(int pid) async {
    _userClosed.add(pid);
    await _forceCloser(pid);
  }

  /// The phone [instance] mirrors. Without a serial scrcpy picks the only
  /// connected phone.
  AdbDevice? _deviceFor(ScrcpyInstance instance) {
    final all = devices();
    final serial = instance.serial;
    if (serial != null) return all.where((d) => d.serial == serial).firstOrNull;
    final ready = all.where((d) => d.isReady);
    return ready.length == 1 ? ready.first : null;
  }

  /// The phone's model for [instance], else its window title, else its
  /// serial.
  String displayName(ScrcpyInstance instance) {
    final model = _deviceFor(instance)?.model;
    if (model != null) return model;
    final title = instance.windowTitle;
    if (title != null && title.isNotEmpty) return title;
    return instance.serial ?? 'scrcpy';
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
