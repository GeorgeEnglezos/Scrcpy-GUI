import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/app_drawer_settings_model.dart';
import 'package:scrcpy_gui_prod/services/app_icon_controller.dart';

import '../helpers/themed_app.dart';

List<String> names(AppIconController c) =>
    c.appDrawerSettings.groups.map((g) => g.name).toList();

void main() {
  group('deleteGroup + restoreGroup', () {
    test('restores the group with its apps at its old position', () {
      final c = InMemoryController([
        AppGroup(name: 'A'),
        AppGroup(name: 'B', items: ['b1', 'b2']),
        AppGroup(name: 'C'),
      ]);

      final removed = c.deleteGroup(1);
      expect(names(c), ['A', 'C']);
      expect(c.groupIndexOf('b1'), -1);

      c.restoreGroup(1, removed!);
      expect(names(c), ['A', 'B', 'C']);
      expect(c.appDrawerSettings.groups[1].items, ['b1', 'b2']);
    });

    test('an app moved elsewhere after the delete stays where it went', () {
      final c = InMemoryController([
        AppGroup(name: 'A'),
        AppGroup(name: 'B', items: ['b1', 'b2']),
      ]);

      final removed = c.deleteGroup(1)!;
      c.moveToGroup('b1', 0);
      c.restoreGroup(1, removed);

      expect(c.appDrawerSettings.groups[0].items, ['b1']);
      expect(c.appDrawerSettings.groups[1].items, ['b2']);
    });

    test('a position past the end is clamped instead of throwing', () {
      final c = InMemoryController([
        AppGroup(name: 'A'),
        AppGroup(name: 'B'),
      ]);

      final removed = c.deleteGroup(1)!;
      c.deleteGroup(0);
      c.restoreGroup(1, removed);

      expect(names(c), ['B']);
    });

    test('an out of range delete changes nothing and returns null', () {
      final c = InMemoryController([AppGroup(name: 'A')]);

      expect(c.deleteGroup(5), isNull);
      expect(names(c), ['A']);
    });
  });

  group('groupNameError', () {
    final c = InMemoryController([
      AppGroup(name: 'Games'),
      AppGroup(name: 'Work'),
    ]);

    test('rejects an empty or blank name', () {
      expect(c.groupNameError(''), 'Name is required');
      expect(c.groupNameError('   '), 'Name is required');
    });

    test('rejects an existing name in any case or with spaces', () {
      expect(c.groupNameError('games'), 'Name already used');
      expect(c.groupNameError(' WORK '), 'Name already used');
    });

    test('accepts a new name', () {
      expect(c.groupNameError('Media'), isNull);
    });

    test('a rename may keep its own name or change its case', () {
      expect(c.groupNameError('games', ignoreIndex: 0), isNull);
      expect(c.groupNameError('Work', ignoreIndex: 0), 'Name already used');
    });
  });

  test('toggleHidden hides and unhides, and the list survives a reload', () {
    final c = InMemoryController(const []);

    c.toggleHidden('a');
    c.toggleHidden('b');
    expect(c.isHidden('a'), isTrue);

    c.toggleHidden('a');
    expect(c.isHidden('a'), isFalse);

    final reloaded = AppDrawerSettings.fromJsonString(
      c.appDrawerSettings.toJsonString(),
    );
    expect(reloaded.hiddenApps, ['b']);
  });

  test('missingPackages lists apps without an icon or a real label', () {
    final c = InMemoryController(const []);
    c.labels.addAll({'a': 'Alpha', 'b': 'b', 'c': 'Gamma', 'd': 'Delta'});
    c.icons.addAll({
      'a': File('a.png'),
      'b': File('b.png'),
      'c': File(''),
      'd': null,
    });

    expect(c.missingPackages, ['b', 'c', 'd']);
  });

  test('labelFor falls back to the package name for a missing or empty label',
      () {
    final c = InMemoryController(const []);
    c.labels.addAll({'a': 'Alpha', 'b': ''});

    expect(c.labelFor('a'), 'Alpha');
    expect(c.labelFor('b'), 'b');
    expect(c.labelFor('c'), 'c');
  });

  test('iconFor treats the empty-path marker as no icon', () {
    final c = InMemoryController(const []);
    final icon = File('a.png');
    c.icons.addAll({'a': icon, 'b': File(''), 'c': null});

    expect(c.iconFor('a'), icon);
    expect(c.iconFor('b'), isNull);
    expect(c.iconFor('c'), isNull);
    expect(c.iconFor('missing'), isNull);
  });
}
