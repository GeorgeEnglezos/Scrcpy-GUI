import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scrcpy_gui_prod/models/color_preset.dart';
import 'package:scrcpy_gui_prod/services/color_theme_notifier.dart';
import 'package:scrcpy_gui_prod/widgets/custom_searchbar.dart';
import 'package:scrcpy_gui_prod/widgets/custom_textinput.dart';

void main() {
  final preset = ColorPreset.fromJson({'name': 'Dark', 'brightness': 'dark'});

  Future<List<String>> pump(
    WidgetTester tester, {
    required bool restrict,
    List<TextInputFormatter>? inputFormatters,
  }) async {
    final changes = <String>[];
    await tester.pumpWidget(
      ChangeNotifierProvider<ColorThemeNotifier>(
        create: (_) => ColorThemeNotifier(presets: [preset], selectedName: 'Dark'),
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: CustomSearchBar(
                label: 'Format',
                suggestions: const ['mp4', 'mkv', 'm4a'],
                restrictToSuggestions: restrict,
                inputFormatters: inputFormatters,
                onChanged: changes.add,
                onClear: () {},
              ),
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('closed list only reports exact options or empty', (tester) async {
    final changes = await pump(tester, restrict: true);
    await tester.enterText(find.byType(TextField), 'mp');
    await tester.enterText(find.byType(TextField), 'mkv');
    await tester.enterText(find.byType(TextField), '');
    expect(changes, ['mkv', '']);
  });

  testWidgets('open list reports every keystroke', (tester) async {
    final changes = await pump(tester, restrict: false);
    await tester.enterText(find.byType(TextField), '96k');
    expect(changes, ['96k']);
  });

  testWidgets('input formatters reject invalid typing', (tester) async {
    final changes = await pump(
      tester,
      restrict: false,
      inputFormatters: CustomTextField.digitsOnly,
    );
    await tester.enterText(find.byType(TextField), '120');
    await tester.enterText(find.byType(TextField), '12a');
    expect(changes, ['120']);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '120',
    );
  });

  testWidgets('arrow keys and Enter pick an option', (tester) async {
    final changes = await pump(tester, restrict: true);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(changes, ['mkv']);
  });

  testWidgets('Enter keeps typed text in a free-text field', (tester) async {
    final changes = await pump(tester, restrict: false);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'm');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(changes.last, 'm');
  });

  testWidgets('closed list reverts invalid text on blur', (tester) async {
    await pump(tester, restrict: true);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'zz');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
  });

  testWidgets('label stays visible once a value is picked', (tester) async {
    await pump(tester, restrict: true);
    await tester.enterText(find.byType(TextField), 'mkv');
    await tester.pump();
    expect(find.text('Format'), findsOneWidget);
  });
}
