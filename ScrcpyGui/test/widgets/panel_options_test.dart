import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/settings_model.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';
import 'package:scrcpy_gui_prod/widgets/panel_options.dart';

import '../helpers/themed_app.dart';

PanelOption option(
  String flag, {
  int span = 1,
  bool inUse = false,
  VoidCallback? onClear,
}) => PanelOption(
  flag: flag,
  label: 'Label $flag',
  description: 'About $flag',
  span: span,
  inUse: inUse,
  onClear: onClear,
  build: (o) => Text(o.label),
);

List<List<String>> flags(List<List<PanelOption>> rows) => [
  for (final row in rows) [for (final o in row) o.flag],
];

void main() {
  group('packOptionRows', () {
    test('fills rows of three, the last one short', () {
      final rows = packOptionRows([
        for (final f in 'abcde'.split('')) option(f),
      ]);
      expect(flags(rows), [
        ['a', 'b', 'c'],
        ['d', 'e'],
      ]);
    });

    test('later single options fill the row before a full width one', () {
      final rows = packOptionRows([
        option('a'),
        option('b'),
        option('wide', span: 3),
        option('c'),
        option('d'),
      ]);
      expect(flags(rows), [
        ['a', 'b', 'c'],
        ['wide'],
        ['d'],
      ]);
    });

    test('a full width option at a row start keeps its place', () {
      final rows = packOptionRows([
        option('a'),
        option('b'),
        option('c'),
        option('wide', span: 3),
        option('d'),
      ]);
      expect(flags(rows), [
        ['a', 'b', 'c'],
        ['wide'],
        ['d'],
      ]);
    });

    test('a two column option leaves its gap to a later single one', () {
      final rows = packOptionRows([
        option('a'),
        option('b'),
        option('two', span: 2),
        option('c'),
      ]);
      expect(flags(rows), [
        ['a', 'b', 'c'],
        ['two'],
      ]);
    });

    test('with too few single options left the row stays short', () {
      final rows = packOptionRows([
        option('a'),
        option('wide', span: 3),
        option('b'),
      ]);
      expect(flags(rows), [
        ['a', 'b'],
        ['wide'],
      ]);
    });
  });

  test('orderedOptions puts saved ones first, unknown ones after', () {
    final ordered = orderedOptions(
      [option('a'), option('b'), option('c'), option('new')],
      ['c', 'gone', 'a', 'b'],
    );
    expect([for (final o in ordered) o.flag], ['c', 'a', 'b', 'new']);
  });

  test('hiddenOptions survive a save and load of the settings', () {
    final settings = AppSettings.defaultSettings().copyWith(
      panelOrder: [
        const PanelSettings(
          id: 'audio',
          displayName: 'Audio',
          hiddenOptions: ['--no-audio'],
          optionOrder: ['--audio-dup', '--no-audio'],
        ),
      ],
    );
    final reloaded = AppSettings.fromJsonString(settings.toJsonString());
    expect(reloaded.panelOrder.single.hiddenOptions, ['--no-audio']);
    expect(reloaded.panelOrder.single.optionOrder, [
      '--audio-dup',
      '--no-audio',
    ]);
  });

  group('with settings', () {
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('scrcpy_gui_panel_options_');
      SettingsService.debugSettingsDirectory = dir.path;
      SettingsService.debugSetSettings(
        AppSettings.defaultSettings().copyWith(
          panelOrder: [
            const PanelSettings(
              id: 'audio',
              displayName: 'Audio',
              hiddenOptions: ['b'],
              optionOrder: ['c', 'a'],
            ),
          ],
        ),
      );
    });

    tearDown(() {
      SettingsService.debugSetSettings(null);
      SettingsService.debugSettingsDirectory = null;
      dir.deleteSync(recursive: true);
    });

    Widget app(Widget child) => themedApp(
      Scaffold(body: child),
      theme: AppTheme.dark(const Color(0xFF00AAFF)),
    );

    Future<void> openDialog(
      WidgetTester tester,
      List<PanelOption> options,
    ) async {
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showPanelOptionsDialog(
                context,
                panelId: 'audio',
                title: 'Audio',
                options: options,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    // The saves are not awaited, and each step of a file write resumes only
    // when the test pumps, so let real time pass between pumps until the
    // writes are done and tearDown can delete the folder.
    Future<void> settleWrites(WidgetTester tester) async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
    }

    List<String> savedOrder() =>
        SettingsService.currentSettings!.panelOrder.single.optionOrder;

    testWidgets('the grid leaves hidden options out', (tester) async {
      await tester.pumpWidget(
        app(
          PanelOptionGrid(
            panelId: 'audio',
            options: [option('a'), option('b'), option('c')],
          ),
        ),
      );

      expect(find.text('Label a'), findsOneWidget);
      expect(find.text('Label b'), findsNothing);
      expect(find.text('Label c'), findsOneWidget);
      // Saved order is c, a.
      expect(
        tester.getTopLeft(find.text('Label c')).dx,
        lessThan(tester.getTopLeft(find.text('Label a')).dx),
      );
    });

    testWidgets('a hidden option that has a value stays on screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          PanelOptionGrid(
            panelId: 'audio',
            options: [option('a'), option('b', inUse: true)],
          ),
        ),
      );

      expect(find.text('Label b'), findsOneWidget);
    });

    testWidgets('the grid follows a saved change without a rebuild', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          PanelOptionGrid(
            panelId: 'audio',
            options: [option('a'), option('b'), option('c')],
          ),
        ),
      );
      expect(find.text('Label a'), findsOneWidget);

      await tester.runAsync(
        () => SettingsService().updatePanel(
          'audio',
          (panel) => panel.copyWith(hiddenOptions: ['a']),
        ),
      );
      await tester.pump();

      expect(find.text('Label a'), findsNothing);
      expect(find.text('Label b'), findsOneWidget);
    });

    testWidgets('hiding an option in use clears it and saves it as hidden', (
      tester,
    ) async {
      var cleared = 0;
      await openDialog(tester, [
        option('a', inUse: true, onClear: () => cleared++),
      ]);
      expect(find.text('in use'), findsOneWidget);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      expect(cleared, 1);
      expect(find.text('in use'), findsNothing);
      expect(hiddenOptionsOf('audio'), ['a']);

      await tester.tap(find.text('Show all'));
      await tester.pump();
      expect(hiddenOptionsOf('audio'), isEmpty);
      await settleWrites(tester);
    });

    testWidgets('dragging a row saves the order; Reset order clears it', (
      tester,
    ) async {
      await openDialog(tester, [option('a'), option('c'), option('d')]);
      // Opens in the saved order: c, a, d.
      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );

      list.onReorder(0, 3); // c to the end
      await tester.pump();
      expect(savedOrder(), ['a', 'd', 'c']);

      list.onReorder(1, 0); // d to the top
      await tester.pump();
      expect(savedOrder(), ['d', 'a', 'c']);

      await tester.tap(find.text('Reset order'));
      await tester.pump();
      expect(savedOrder(), isEmpty);
      await settleWrites(tester);
    });
  });
}
