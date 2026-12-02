/// Triggers scrcpy keyboard shortcuts on a running instance's window.
/// Windows only: it focuses the window and injects the key presses.
library;

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:meta/meta.dart';
import 'package:win32/win32.dart';

import '../models/scrcpy_shortcut.dart';
import '../models/settings_model.dart';
import 'scrcpy_flags.dart';

class ScrcpyShortcutService {
  /// scrcpy's MOD keys (shortcuts.md) in the order they are preferred,
  /// minus lsuper and rsuper: Windows grabs Win+key combos (Win+h,
  /// Win+arrows, Win+v) before scrcpy sees them.
  static const _modKeys = {
    'lalt': VK_LMENU,
    'ralt': VK_RMENU,
    'lctrl': VK_LCONTROL,
    'rctrl': VK_RCONTROL,
  };

  /// Keys Windows needs flagged as extended to tell them apart from their
  /// numpad or left-side twins.
  static const _extendedKeys = {
    VK_LEFT,
    VK_UP,
    VK_RIGHT,
    VK_DOWN,
    VK_RMENU,
    VK_RCONTROL,
  };

  static const _viewOnly = 'this mirror is view-only';

  /// The MOD key to hold for an instance started with [command], or null
  /// when it only allows Super keys. Without --shortcut-mod scrcpy takes
  /// lalt or lsuper.
  static String? modifierFor(String? command) {
    final allowed =
        scrcpyOptions(command)['--shortcut-mod']?.split(',') ??
        const ['lalt', 'lsuper'];
    return _modKeys.keys.where(allowed.contains).firstOrNull;
  }

  /// The keys [shortcut] presses on an instance started with [command],
  /// written out, e.g. "Left Alt+Shift+←".
  static String comboLabel(ScrcpyShortcut shortcut, String? command) {
    final keys = shortcut.keys;
    if (keys == null) return shortcut.combos.first;
    final key = switch (keys.key) {
      'left' => '←',
      'up' => '↑',
      'right' => '→',
      'down' => '↓',
      final letter => letter.toUpperCase(),
    };
    return [
      shortcutModNames[modifierFor(command)] ?? 'MOD',
      if (keys.shift) 'Shift',
      for (var i = 0; i < keys.presses; i++) key,
    ].join('+');
  }

  /// Why [shortcut] can't act on an instance started with [command], or
  /// null when it can. An unreadable (null) command counts as defaults.
  static String? unavailableReason(ScrcpyShortcut shortcut, String? command) {
    if (shortcut.keys == null) return 'it needs the mouse';
    final opts = scrcpyOptions(command);
    bool has(String flag) => opts.containsKey(flag);
    // --no-window implies --no-video and --no-control (audio.md).
    if (has('--no-window')) return 'this mirror has no window';
    if (has('--otg')) return 'OTG mode is not supported here';
    if (modifierFor(command) == null) {
      return 'its shortcut key is Windows (Super), which Windows keeps';
    }
    final control = !has('--no-control') && !has('-n');
    final video =
        !has('--no-video') &&
        !has('--no-video-playback') &&
        !has('--no-playback');
    final camera = opts['--video-source'] == 'camera';
    final hidKeyboard =
        const {'uhid', 'aoa'}.contains(opts['--keyboard']) || has('-K');
    if (shortcut.scope == ShortcutScope.video) {
      return video ? null : 'this mirror shows no video';
    }
    if (!control) return _viewOnly;
    return switch (shortcut.scope) {
      ShortcutScope.volume when camera => 'the volume keys zoom in camera mode',
      ShortcutScope.camera when !camera => 'it works in camera mode only',
      ShortcutScope.hidKeyboard when !hidKeyboard => 'it needs a HID keyboard',
      _ => null,
    };
  }

  /// One line on which shortcut buttons are off for an instance started
  /// with [command], and why; null when they all work.
  static String? offNote(String? command) {
    final phone = unavailableReason(shortcutHome, command);
    final video = unavailableReason(shortcutFullscreen, command);
    if (phone != null && phone == video) return 'Shortcuts are off: $phone.';
    final note = [
      if (phone != null) 'Phone buttons are off: $phone.',
      if (video != null) 'Fullscreen is off: $video.',
    ].join(' ');
    return note.isEmpty ? null : note;
  }

  /// Pause between repeated presses (MOD+n+n). Sent back to back, the
  /// phone drops the second while the first panel opens.
  static const repeatGap = Duration(milliseconds: 250);

  /// The virtual-key presses for [keys] with [mod] held, as (key, isUp),
  /// in batches sent [repeatGap] apart: one per press of the key, the first
  /// opening with MOD (and Shift) down, the last closing with them up.
  @visibleForTesting
  static List<List<(int, bool)>> keyBatches(ShortcutKeys keys, String mod) {
    final modVk = _modKeys[mod]!; // mod comes from modifierFor.
    final vk = switch (keys.key) {
      'left' => VK_LEFT,
      'up' => VK_UP,
      'right' => VK_RIGHT,
      'down' => VK_DOWN,
      final letter => letter.toUpperCase().codeUnitAt(0),
    };
    final held = [modVk, if (keys.shift) VK_LSHIFT];
    return [
      for (var i = 0; i < keys.presses; i++)
        [
          if (i == 0)
            for (final k in held) (k, false),
          (vk, false),
          (vk, true),
          if (i == keys.presses - 1)
            for (final k in held.reversed) (k, true),
        ],
    ];
  }

  /// Runs [shortcut] on the scrcpy window of [pid], started with
  /// [command]. False when the shortcut can't apply, the window is missing
  /// or could not take the focus, or Windows dropped the key presses.
  static Future<bool> trigger(
    int pid,
    String? command,
    ScrcpyShortcut shortcut,
  ) async {
    final keys = shortcut.keys;
    final mod = modifierFor(command);
    if (keys == null || mod == null) return false;
    return _send(pid, keys, mod);
  }

  /// Brings the scrcpy window of [pid] to the front, restoring it when
  /// minimized. False when it has no visible window or Windows refused.
  static bool showWindow(int pid) => _focus(pid) != 0;

  /// The focused window of [pid], or 0 when it could not be focused.
  static int _focus(int pid) {
    if (!Platform.isWindows) return 0;
    final hwnd = _scrcpyWindowOf(pid);
    if (hwnd == 0) return 0;
    if (IsIconic(hwnd) != 0) ShowWindow(hwnd, SW_RESTORE);
    SetForegroundWindow(hwnd);
    return GetForegroundWindow() == hwnd ? hwnd : 0;
  }

  /// Brings the scrcpy window of [pid] to the front and presses [keys] with
  /// [mod] held.
  static Future<bool> _send(int pid, ShortcutKeys keys, String mod) async {
    // Injected keys go to whichever window has the focus.
    if (_focus(pid) == 0) return false;
    final batches = keyBatches(keys, mod);
    var sent = true;
    // Every batch goes out even after a failure, so the last one always
    // releases MOD.
    for (var i = 0; i < batches.length; i++) {
      if (i > 0) await Future<void>.delayed(repeatGap);
      sent = _sendInput(batches[i]) && sent;
    }
    return sent;
  }

  static bool _sendInput(List<(int, bool)> strokes) {
    final inputs = calloc<INPUT>(strokes.length);
    try {
      for (var i = 0; i < strokes.length; i++) {
        final (vk, up) = strokes[i];
        final input = inputs[i];
        input.type = INPUT_KEYBOARD;
        input.ki.wVk = vk;
        // SDL reads the scan code, not only the virtual key.
        input.ki.wScan = MapVirtualKey(vk, MAPVK_VK_TO_VSC);
        input.ki.dwFlags =
            (up ? KEYEVENTF_KEYUP : 0) |
            (_extendedKeys.contains(vk) ? KEYEVENTF_EXTENDEDKEY : 0);
      }
      return SendInput(strokes.length, inputs, sizeOf<INPUT>()) ==
          strokes.length;
    } finally {
      free(inputs);
    }
  }

  /// The visible SDL window owned by [pid], or 0. A --no-window scrcpy
  /// still owns a hidden one, and a console window may share the PID.
  static int _scrcpyWindowOf(int pid) {
    final sdlClass = 'SDL_app'.toNativeUtf16();
    final owner = calloc<Uint32>();
    try {
      var hwnd = 0;
      while ((hwnd = FindWindowEx(0, hwnd, sdlClass, nullptr)) != 0) {
        GetWindowThreadProcessId(hwnd, owner);
        if (owner.value == pid && IsWindowVisible(hwnd) != 0) return hwnd;
      }
      return 0;
    } finally {
      free(sdlClass);
      free(owner);
    }
  }
}
