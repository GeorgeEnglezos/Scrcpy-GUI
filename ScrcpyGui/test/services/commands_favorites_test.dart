import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/commands_model.dart';
import 'package:scrcpy_gui_prod/services/commands_service.dart';
import 'package:scrcpy_gui_prod/services/settings_service.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scrcpy_gui_favorites_');
    SettingsService.debugSettingsDirectory = dir.path;
    SettingsService.debugReset();
  });

  tearDown(() {
    SettingsService.debugSettingsDirectory = null;
    SettingsService.debugReset();
    dir.deleteSync(recursive: true);
  });

  // The Home panel says "Already in favorites" on false, so a duplicate must
  // report false and must not be stored twice.
  test('addToFavorites adds once and reports a duplicate', () async {
    const command = 'scrcpy --max-fps=37 --no-audio';
    final service = CommandsService();

    expect(await service.addToFavorites(command), isTrue);
    expect(await service.addToFavorites(command), isFalse);

    final favorites = (await service.loadCommands()).favorites;
    expect(favorites.where((f) => f == command), hasLength(1));
  });

  Future<CommandsService> withFavorites(List<String> favorites) async {
    final service = CommandsService();
    await service.saveCommands(CommandsData(favorites: favorites));
    return service;
  }

  Future<List<String>> favoritesOf(CommandsService service) async =>
      (await service.loadCommands()).favorites;

  test('a removed favorite is restored at its old position', () async {
    final service = await withFavorites(['a', 'b', 'c']);

    final index = await service.removeFromFavorites('b');
    await service.restoreFavorite('b', index);

    expect(await favoritesOf(service), ['a', 'b', 'c']);
  });

  test('removing a missing favorite returns -1 and changes nothing', () async {
    final service = await withFavorites(['a']);

    expect(await service.removeFromFavorites('x'), -1);
    expect(await favoritesOf(service), ['a']);
  });

  test('restore clamps to the end and never duplicates', () async {
    final service = await withFavorites(['a', 'b', 'c']);
    final index = await service.removeFromFavorites('c');
    await service.removeFromFavorites('b');

    await service.restoreFavorite('c', index);
    await service.restoreFavorite('c', 0);

    expect(await favoritesOf(service), ['a', 'c']);
  });

  // Undo on the Most Used list must bring back the run count, not just the row.
  test('a removed most-used entry is restored with its count', () async {
    final service = CommandsService();
    await service.saveCommands(CommandsData(mostUsed: {'a': 3, 'b': 1}));

    final count = await service.removeFromMostUsed('a');
    expect(count, 3);
    expect((await service.loadCommands()).mostUsed, {'b': 1});

    await service.restoreMostUsed('a', count!);
    expect((await service.loadCommands()).mostUsed, {'a': 3, 'b': 1});
  });

  test('removing a missing most-used entry returns null', () async {
    final service = CommandsService();
    await service.saveCommands(CommandsData(mostUsed: {'a': 3}));

    expect(await service.removeFromMostUsed('x'), isNull);
    expect((await service.loadCommands()).mostUsed, {'a': 3});
  });
}
