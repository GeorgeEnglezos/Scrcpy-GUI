import 'package:flutter_test/flutter_test.dart';
import 'package:win32/win32.dart';

import 'package:scrcpy_gui_prod/models/scrcpy_shortcut.dart';
import 'package:scrcpy_gui_prod/services/scrcpy_shortcut_service.dart';

ScrcpyShortcut _find(String action) => scrcpyShortcutCategories
    .expand((c) => c.shortcuts)
    .firstWhere((s) => s.action == action);

void main() {
  group('modifierFor', () {
    test('defaults to Left Alt without --shortcut-mod', () {
      expect(ScrcpyShortcutService.modifierFor('scrcpy -s abc'), 'lalt');
      expect(ScrcpyShortcutService.modifierFor(null), 'lalt');
    });

    test('takes the instance\'s own key', () {
      expect(
        ScrcpyShortcutService.modifierFor('scrcpy --shortcut-mod=rctrl'),
        'rctrl',
      );
      expect(
        ScrcpyShortcutService.modifierFor('scrcpy --shortcut-mod ralt'),
        'ralt',
      );
    });

    test('skips Super keys, since Windows grabs Win+key', () {
      expect(
        ScrcpyShortcutService.modifierFor('scrcpy --shortcut-mod=lsuper,lctrl'),
        'lctrl',
      );
      expect(
        ScrcpyShortcutService.modifierFor('scrcpy --shortcut-mod=rsuper'),
        isNull,
      );
    });
  });

  group('unavailableReason', () {
    bool available(String action, String? command) =>
        ScrcpyShortcutService.unavailableReason(_find(action), command) == null;

    test('mouse-only shortcuts and Quit are never sendable', () {
      expect(available('Power on', null), isFalse);
      expect(available('Quit', null), isFalse);
    });

    test('an unreadable command allows the default shortcuts', () {
      expect(available('Click HOME', null), isTrue);
      expect(available('Switch fullscreen mode', null), isTrue);
    });

    test('--no-control keeps video shortcuts, drops device ones', () {
      for (final cmd in [
        'scrcpy --no-control',
        'scrcpy -n -s abc',
        'scrcpy -nK',
      ]) {
        expect(available('Switch fullscreen mode', cmd), isTrue);
        expect(available('Click HOME', cmd), isFalse);
        expect(available('Click VOLUME_UP', cmd), isFalse);
      }
    });

    test('flag-like text inside a quoted value is not a flag', () {
      expect(
        available('Click HOME', 'scrcpy --window-title="My -n phone"'),
        isTrue,
      );
    });

    test('no video playback drops video shortcuts, keeps device ones', () {
      for (final cmd in [
        'scrcpy --no-video',
        'scrcpy --no-video-playback',
        'scrcpy --no-playback',
      ]) {
        expect(available('Switch fullscreen mode', cmd), isFalse);
        expect(available('Click HOME', cmd), isTrue);
      }
    });

    test('no window, OTG and a Super-only MOD allow nothing', () {
      for (final cmd in [
        'scrcpy --no-window',
        'scrcpy --otg',
        'scrcpy --shortcut-mod=lsuper',
      ]) {
        expect(available('Switch fullscreen mode', cmd), isFalse);
        expect(available('Click HOME', cmd), isFalse);
      }
    });

    test('camera mode swaps volume for torch and zoom', () {
      for (final camera in [
        'scrcpy --video-source=camera',
        'scrcpy --video-source camera',
      ]) {
        expect(available('Zoom camera in', camera), isTrue);
        expect(available('Click VOLUME_UP', camera), isFalse);
      }
      expect(available('Zoom camera in', 'scrcpy'), isFalse);
      expect(available('Click VOLUME_UP', 'scrcpy'), isTrue);
    });

    test('keyboard settings needs a HID keyboard', () {
      const action = 'Open keyboard settings (HID keyboard only)';
      expect(available(action, 'scrcpy'), isFalse);
      expect(available(action, 'scrcpy --keyboard=uhid'), isTrue);
      expect(available(action, 'scrcpy -MK'), isTrue);
      expect(available(action, 'scrcpy --keyboard=sdk'), isFalse);
    });
  });

  group('comboLabel', () {
    String label(String action, String? command) =>
        ScrcpyShortcutService.comboLabel(_find(action), command);

    test('names the MOD key, Shift and repeated keys', () {
      expect(label('Click HOME', null), 'Left Alt+H');
      expect(
        label('Flip display horizontally', 'scrcpy --shortcut-mod=rctrl'),
        'Right Ctrl+Shift+←',
      );
      expect(label('Expand settings panel', null), 'Left Alt+N+N');
    });

    test('falls back to MOD when the instance allows only Super', () {
      expect(label('Click HOME', 'scrcpy --shortcut-mod=lsuper'), 'MOD+H');
    });
  });

  group('keyBatches', () {
    test('one press is one batch: MOD around the key, released last', () {
      expect(
        ScrcpyShortcutService.keyBatches(const ShortcutKeys('h'), 'lalt'),
        [
          [(VK_LMENU, false), (0x48, false), (0x48, true), (VK_LMENU, true)],
        ],
      );
    });

    test('adds Shift inside MOD for shifted shortcuts', () {
      expect(
        ScrcpyShortcutService.keyBatches(
          const ShortcutKeys('left', shift: true),
          'rctrl',
        ),
        [
          [
            (VK_RCONTROL, false),
            (VK_LSHIFT, false),
            (VK_LEFT, false),
            (VK_LEFT, true),
            (VK_LSHIFT, true),
            (VK_RCONTROL, true),
          ],
        ],
      );
    });

    test('MOD+n+n: one batch per press, MOD held from first to last', () {
      final batches = ScrcpyShortcutService.keyBatches(
        const ShortcutKeys('n', presses: 2),
        'lalt',
      );
      expect(batches, [
        [(VK_LMENU, false), (0x4E, false), (0x4E, true)],
        [(0x4E, false), (0x4E, true), (VK_LMENU, true)],
      ]);
    });
  });
}
