/// scrcpy keyboard and mouse shortcuts (Official-docs/shortcuts.md), shared
/// by the Shortcuts page and the Running Instances shortcut buttons.
library;

/// Which instances a shortcut can act on.
enum ShortcutScope {
  /// Acts on the video in the scrcpy window; works with --no-control but
  /// not without video playback (video.md).
  video,

  /// Sends input to the device, so --no-control disables it (control.md).
  device,

  /// VOLUME_UP/DOWN. In camera mode the same keys zoom instead (camera.md).
  volume,

  /// Camera mode only (camera.md).
  camera,

  /// HID keyboard only (keyboard.md).
  hidKeyboard,
}

/// The keys a shortcut presses after MOD.
class ShortcutKeys {
  /// A lowercase letter, or 'left', 'up', 'right', 'down'.
  final String key;
  final bool shift;

  /// How often [key] is pressed while MOD stays held (MOD+n+n is 2).
  final int presses;

  const ShortcutKeys(this.key, {this.shift = false, this.presses = 1});
}

class ScrcpyShortcut {
  final String action;

  /// How to trigger it, as shown on the Shortcuts page.
  final List<String> combos;
  final String? tooltip;

  /// Null when it can't be sent as keys (mouse only, or Quit, which the
  /// Kill button already covers).
  final ShortcutKeys? keys;
  final ShortcutScope scope;

  const ScrcpyShortcut(
    this.action,
    this.combos, {
    this.tooltip,
    this.keys,
    this.scope = ShortcutScope.video,
  });
}

class ShortcutCategory {
  final String title;
  final List<ScrcpyShortcut> shortcuts;

  const ShortcutCategory(this.title, this.shortcuts);
}

const _extraMouseButtons = '4th and 5th mouse buttons, if your mouse has them.';
const _rightClick =
    'Right-click turns the screen on if it was off, presses BACK otherwise.';
const _android7 = 'Only on Android >= 7.';

const shortcutBack = ScrcpyShortcut(
  'Click BACK',
  ['MOD+b', 'MOD+Backspace', 'Right-click'],
  tooltip: _rightClick,
  keys: ShortcutKeys('b'),
  scope: ShortcutScope.device,
);
const shortcutHome = ScrcpyShortcut(
  'Click HOME',
  ['MOD+h', 'Middle-click'],
  keys: ShortcutKeys('h'),
  scope: ShortcutScope.device,
);
const shortcutAppSwitch = ScrcpyShortcut(
  'Click APP_SWITCH',
  ['MOD+s', '4th-click'],
  tooltip: _extraMouseButtons,
  keys: ShortcutKeys('s'),
  scope: ShortcutScope.device,
);
const shortcutScreenOff = ScrcpyShortcut(
  'Turn device screen off (keep mirroring)',
  ['MOD+o'],
  keys: ShortcutKeys('o'),
  scope: ShortcutScope.device,
);
const shortcutRotateDevice = ScrcpyShortcut(
  'Rotate device screen',
  ['MOD+r'],
  keys: ShortcutKeys('r'),
  scope: ShortcutScope.device,
);
const shortcutFullscreen = ScrcpyShortcut('Switch fullscreen mode', [
  'MOD+f',
  'F11',
], keys: ShortcutKeys('f'));

const scrcpyShortcutCategories = [
  ShortcutCategory('Display', [
    shortcutFullscreen,
    ScrcpyShortcut('Rotate display left', [
      'MOD+←',
    ], keys: ShortcutKeys('left')),
    ScrcpyShortcut('Rotate display right', [
      'MOD+→',
    ], keys: ShortcutKeys('right')),
    ScrcpyShortcut('Flip display horizontally', [
      'MOD+Shift+←',
      'MOD+Shift+→',
    ], keys: ShortcutKeys('left', shift: true)),
    ScrcpyShortcut('Flip display vertically', [
      'MOD+Shift+↑',
      'MOD+Shift+↓',
    ], keys: ShortcutKeys('up', shift: true)),
    ScrcpyShortcut('Pause or re-pause display', [
      'MOD+z',
    ], keys: ShortcutKeys('z')),
    ScrcpyShortcut('Unpause display', [
      'MOD+Shift+z',
    ], keys: ShortcutKeys('z', shift: true)),
    ScrcpyShortcut(
      'Reset video capture / encoding',
      ['MOD+Shift+r'],
      keys: ShortcutKeys('r', shift: true),
      // A control message to the device, so --no-control stops it.
      scope: ShortcutScope.device,
    ),
  ]),
  ShortcutCategory('Window', [
    ScrcpyShortcut('Quit', ['MOD+q']),
    ScrcpyShortcut('Resize to 1:1 (pixel-perfect)', [
      'MOD+g',
    ], keys: ShortcutKeys('g')),
    ScrcpyShortcut(
      'Resize to remove black borders',
      ['MOD+w', 'Double-left-click'],
      tooltip: 'Double-click on black borders to remove them.',
      keys: ShortcutKeys('w'),
    ),
  ]),
  ShortcutCategory('Device Buttons', [
    shortcutHome,
    shortcutBack,
    shortcutAppSwitch,
    ScrcpyShortcut(
      'Click MENU (unlock screen)',
      ['MOD+m'],
      tooltip:
          'For React Native apps in development, MENU triggers the development menu.',
      keys: ShortcutKeys('m'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Click VOLUME_UP',
      ['MOD+↑'],
      keys: ShortcutKeys('up'),
      scope: ShortcutScope.volume,
    ),
    ScrcpyShortcut(
      'Click VOLUME_DOWN',
      ['MOD+↓'],
      keys: ShortcutKeys('down'),
      scope: ShortcutScope.volume,
    ),
    ScrcpyShortcut(
      'Click POWER',
      ['MOD+p'],
      keys: ShortcutKeys('p'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Power on',
      ['Right-click'],
      tooltip: _rightClick,
      scope: ShortcutScope.device,
    ),
  ]),
  ShortcutCategory('Screen Control', [
    shortcutScreenOff,
    ScrcpyShortcut(
      'Turn device screen on',
      ['MOD+Shift+o'],
      keys: ShortcutKeys('o', shift: true),
      scope: ShortcutScope.device,
    ),
    shortcutRotateDevice,
  ]),
  ShortcutCategory('Clipboard', [
    ScrcpyShortcut(
      'Copy to clipboard',
      ['MOD+c'],
      tooltip: _android7,
      keys: ShortcutKeys('c'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Cut to clipboard',
      ['MOD+x'],
      tooltip: _android7,
      keys: ShortcutKeys('x'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Synchronize clipboards and paste',
      ['MOD+v'],
      tooltip: _android7,
      keys: ShortcutKeys('v'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Inject computer clipboard text',
      ['MOD+Shift+v'],
      keys: ShortcutKeys('v', shift: true),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Open keyboard settings (HID keyboard only)',
      ['MOD+k'],
      keys: ShortcutKeys('k'),
      scope: ShortcutScope.hidKeyboard,
    ),
  ]),
  ShortcutCategory('Panels', [
    ScrcpyShortcut(
      'Expand notification panel',
      ['MOD+n', '5th-click'],
      tooltip: _extraMouseButtons,
      keys: ShortcutKeys('n'),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Expand settings panel',
      ['MOD+n+n', 'Double-5th-click'],
      tooltip: _extraMouseButtons,
      keys: ShortcutKeys('n', presses: 2),
      scope: ShortcutScope.device,
    ),
    ScrcpyShortcut(
      'Collapse panels',
      ['MOD+Shift+n'],
      keys: ShortcutKeys('n', shift: true),
      scope: ShortcutScope.device,
    ),
  ]),
  ShortcutCategory('Camera (camera mode only)', [
    ScrcpyShortcut(
      'Turn on the camera torch',
      ['MOD+t'],
      keys: ShortcutKeys('t'),
      scope: ShortcutScope.camera,
    ),
    ScrcpyShortcut(
      'Turn off the camera torch',
      ['MOD+Shift+t'],
      keys: ShortcutKeys('t', shift: true),
      scope: ShortcutScope.camera,
    ),
    ScrcpyShortcut(
      'Zoom camera in',
      ['MOD+↑'],
      keys: ShortcutKeys('up'),
      scope: ShortcutScope.camera,
    ),
    ScrcpyShortcut(
      'Zoom camera out',
      ['MOD+↓'],
      keys: ShortcutKeys('down'),
      scope: ShortcutScope.camera,
    ),
  ]),
  ShortcutCategory('Gestures & Other', [
    ScrcpyShortcut('Enable / disable FPS counter (stdout)', [
      'MOD+i',
    ], keys: ShortcutKeys('i')),
    ScrcpyShortcut('Pinch-to-zoom / rotate', ['Ctrl+click-and-move']),
    ScrcpyShortcut('Tilt vertically (slide with 2 fingers)', [
      'Shift+click-and-move',
    ]),
    ScrcpyShortcut('Tilt horizontally (slide with 2 fingers)', [
      'Ctrl+Shift+click-and-move',
    ]),
    ScrcpyShortcut('Install APK from computer', ['Drag & drop APK']),
    ScrcpyShortcut('Push file to device', ['Drag & drop non-APK file']),
  ]),
];
