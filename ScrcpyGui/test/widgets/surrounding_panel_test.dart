import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/scrcpy_command.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';
import 'package:scrcpy_gui_prod/widgets/surrounding_panel.dart';

import '../helpers/themed_app.dart';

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

  testWidgets('the pencil shows only with onEditOptions and calls it', (
    tester,
  ) async {
    var opened = 0;
    Future<void> pump({VoidCallback? onEditOptions}) => tester.pumpWidget(
      themedApp(
        Scaffold(
          body: SurroundingPanel(
            icon: Icons.headphones,
            title: 'Audio',
            onEditOptions: onEditOptions,
            child: const SizedBox(),
          ),
        ),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
      ),
    );

    await pump();
    expect(find.byTooltip('Show or hide Audio options'), findsNothing);

    await pump(onEditOptions: () => opened++);
    await tester.tap(find.byTooltip('Show or hide Audio options'));
    expect(opened, 1);
  });
}
