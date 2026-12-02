import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/services/script_repository.dart';
import 'package:scrcpy_gui_prod/widgets/script_tile.dart';

import '../helpers/themed_app.dart';

void main() {
  late Directory dir;
  final ext = ScriptRepository.scriptExtensions.first;

  setUp(() => dir = Directory.systemTemp.createTempSync('script_tile_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  File script(String name, String content) =>
      File(p.join(dir.path, '$name$ext'))..writeAsStringSync(content);

  // Reading and saving are real file I/O, which the fake clock cannot finish.
  Future<void> tapWithIo(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() async {
      await tester.tap(finder);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
  }

  testWidgets('renaming onto another script shows an error and keeps both', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final a = script('a', 'A');
    final b = script('b', 'B');
    bool? saved;

    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => saved = await editScript(context, a),
              child: const Text('edit'),
            ),
          ),
        ),
      ),
    );
    await tapWithIo(tester, find.text('edit'));

    await tester.enterText(find.byType(TextField).first, 'b');
    await tester.enterText(find.byType(TextField).last, 'A edited');
    await tapWithIo(tester, find.text('Save'));

    expect(find.text('A script with this name already exists'), findsOneWidget);
    expect(find.text('Edit Script: a$ext'), findsOneWidget);
    expect(a.readAsStringSync(), 'A');
    expect(b.readAsStringSync(), 'B');

    // editScript was started inside runAsync, so it also finishes there.
    await tapWithIo(tester, find.text('Cancel'));
    expect(saved, isFalse);
  });

  Future<void> pumpNewScript(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => createScriptAndEdit(context, dir.path),
              child: const Text('new'),
            ),
          ),
        ),
      ),
    );
    await tapWithIo(tester, find.text('new'));
  }

  testWidgets('cancelling a new script leaves no file behind', (tester) async {
    await pumpNewScript(tester);
    expect(dir.listSync(), hasLength(1));

    await tapWithIo(tester, find.text('Cancel'));
    expect(dir.listSync(), isEmpty);
  });

  testWidgets('saving a new script keeps it', (tester) async {
    await pumpNewScript(tester);

    await tapWithIo(tester, find.text('Save'));
    expect(dir.listSync(), hasLength(1));
  });
}
