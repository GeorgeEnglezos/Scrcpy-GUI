import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_gui_prod/services/script_repository.dart';

void main() {
  late Directory dir;
  final ext = ScriptRepository.scriptExtensions.first;

  setUp(() => dir = Directory.systemTemp.createTempSync('scripts_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  File script(String name, String content) =>
      File(p.join(dir.path, '$name$ext'))..writeAsStringSync(content);

  group('saveScript', () {
    test(
      'refuses to rename onto an existing script and touches nothing',
      () async {
        final a = script('a', 'A');
        final b = script('b', 'B');

        final result = await ScriptRepository.saveScript(a, 'b', 'A edited');

        expect(result, isNull);
        expect(a.readAsStringSync(), 'A');
        expect(b.readAsStringSync(), 'B');
      },
    );

    test('renames to a free name and writes the content', () async {
      final a = script('a', 'A');

      final result = await ScriptRepository.saveScript(a, 'c', 'C');

      expect(result!.path, p.join(dir.path, 'c$ext'));
      expect(result.readAsStringSync(), 'C');
      expect(a.existsSync(), isFalse);
    });

    test('same name only writes the content', () async {
      final a = script('a', 'A');

      final result = await ScriptRepository.saveScript(a, 'a', 'A2');

      expect(result!.readAsStringSync(), 'A2');
    });
  });

  test('createScript picks the next free name', () async {
    script('New script', 'taken');

    final created = await ScriptRepository.createScript(dir.path);

    expect(p.basename(created.path), 'New script (1)$ext');
    expect(created.readAsStringSync(), contains('scrcpy'));
  });

  group('copyIntoFolder', () {
    test('an existing file is skipped once, not also an error', () async {
      final source = Directory.systemTemp.createTempSync('scripts_src');
      addTearDown(() => source.deleteSync(recursive: true));
      script('dup', 'old');
      final dup = File(p.join(source.path, 'dup$ext'))..writeAsStringSync('n');
      final fresh = File(p.join(source.path, 'new$ext'))
        ..writeAsStringSync('n');
      final notScript = File(p.join(source.path, 'readme.txt'))
        ..writeAsStringSync('n');

      final result = await ScriptRepository.copyIntoFolder([
        dup.path,
        fresh.path,
        notScript.path,
      ], dir.path);

      expect(result.copied, 1);
      expect(result.skipped, 2);
      expect(result.errors, isEmpty);
      expect(File(p.join(dir.path, 'dup$ext')).readAsStringSync(), 'old');
    });
  });
}
