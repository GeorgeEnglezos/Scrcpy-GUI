import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/package_commands.dart';

void main() {
  test('every OS offers a way to install scrcpy and adb', () {
    for (final os in HostOs.values) {
      for (final tool in InstallTool.values) {
        expect(packageCommandsFor(os, tool), isNotEmpty, reason: '$os $tool');
      }
    }
  });

  // Official-docs/linux.md strikes these through as obsolete versions.
  test('the obsolete apt and snap scrcpy packages are never offered', () {
    for (final c in packageCommands) {
      expect(c.install, isNot(contains('apt install scrcpy')));
      expect(c.install, isNot(contains('snap')));
    }
  });
}
