import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/widgets/surrounding_panel.dart';

void main() {
  test('counts only the options the panel would reset', () {
    final cmd = ScrcpyCommand.empty().copyWith(
      noAudio: true,
      audioBitRate: '128k',
      fullscreen: true,
    );
    final clearedAudio = cmd.copyWith(noAudio: false, audioBitRate: '');

    expect(changedOptionCount(cmd, clearedAudio), 2);
    expect(changedOptionCount(clearedAudio, clearedAudio), 0);
  });
}
