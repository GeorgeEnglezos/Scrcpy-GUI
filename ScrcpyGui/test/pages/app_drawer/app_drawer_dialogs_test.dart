import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/app_drawer_settings_model.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer/app_drawer_dialogs.dart';
import 'package:scrcpy_gui_prod/services/app_icon_controller.dart';
import 'package:scrcpy_gui_prod/services/icon_fetch_strategy.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';

import '../../helpers/themed_app.dart';

List<String> _names(AppIconController c) =>
    c.appDrawerSettings.groups.map((g) => g.name).toList();

/// Pumps a button that runs [open] with a context under both providers.
Future<void> _pumpOpener(
  WidgetTester tester,
  AppIconController controller,
  void Function(BuildContext context) open,
) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    themedApp(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => open(context),
            child: const Text('open'),
          ),
        ),
      ),
      theme: AppTheme.dark(const Color(0xFF00AAFF)),
      providers: [
        ChangeNotifierProvider<AppIconController>.value(value: controller),
      ],
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('group name dialogs', () {
    testWidgets('Create explains an empty or duplicate name and stays open', (
      tester,
    ) async {
      final c = InMemoryController([AppGroup(name: 'Games')]);
      await _pumpOpener(tester, c, (ctx) => showCreateGroupDialog(ctx, c));

      await tester.tap(find.text('Create'));
      await tester.pump();
      expect(find.text('Name is required'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'games');
      await tester.tap(find.text('Create'));
      await tester.pump();
      expect(find.text('Name already used'), findsOneWidget);
      expect(_names(c), ['Games']);

      await tester.enterText(find.byType(TextField), 'Media');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('New Group'), findsNothing);
      expect(_names(c), ['Games', 'Media']);
    });

    testWidgets('Rename accepts the group keeping its own name', (
      tester,
    ) async {
      final c = InMemoryController([
        AppGroup(name: 'Games'),
        AppGroup(name: 'Work'),
      ]);
      await _pumpOpener(
        tester,
        c,
        (ctx) => showRenameGroupDialog(ctx, c, 0, (fn) => fn()),
      );

      await tester.enterText(find.byType(TextField), 'Work');
      await tester.tap(find.text('Rename'));
      await tester.pump();
      expect(find.text('Name already used'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'GAMES');
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(_names(c), ['GAMES', 'Work']);
    });
  });

  testWidgets('Manage Groups names its reorder arrows for screen readers', (
    tester,
  ) async {
    final c = InMemoryController([AppGroup(name: 'A'), AppGroup(name: 'B')]);
    await _pumpOpener(tester, c, (ctx) => showManageGroupsDialog(ctx, c));

    await tester.tap(find.byTooltip('Move Down').first);
    await tester.pumpAndSettle();
    expect(_names(c), ['B', 'A']);
    await tester.tap(find.byTooltip('Move Up').last);
    await tester.pumpAndSettle();
    expect(_names(c), ['A', 'B']);
  });

  testWidgets('Manage Groups delete offers an Undo that restores the group', (
    tester,
  ) async {
    final c = InMemoryController([
      AppGroup(name: 'A'),
      AppGroup(name: 'B', items: ['b1']),
      AppGroup(name: 'C'),
    ]);
    await _pumpOpener(tester, c, (ctx) => showManageGroupsDialog(ctx, c));

    await tester.tap(find.byTooltip('Delete group').at(1));
    await tester.pumpAndSettle();
    expect(_names(c), ['A', 'C']);
    expect(find.text('B'), findsNothing);

    // Tapped with the dialog still open: the snackbar lives inside it.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(_names(c), ['A', 'B', 'C']);
    expect(c.appDrawerSettings.groups[1].items, ['b1']);
    expect(find.text('B'), findsOneWidget);
  });

  group('fetch dialog', () {
    InMemoryController withApps({required bool allLoaded}) {
      final c = InMemoryController(const []);
      c.labels['com.a'] = 'Alpha';
      c.icons['com.a'] = allLoaded ? File('a.png') : null;
      return c;
    }

    testWidgets('offers Refresh all icons when nothing is missing', (
      tester,
    ) async {
      final c = withApps(allLoaded: true);
      await _pumpOpener(tester, c, showFetchMissingDialog);

      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Refresh all icons'),
      );
      expect(button.onPressed, isNotNull);
    });

    testWidgets('Cancel leaves the saved method alone', (tester) async {
      final c = withApps(allLoaded: false);
      expect(c.appDrawerSettings.iconFetchMethod, IconFetchMethod.adbScrape);
      await _pumpOpener(tester, c, showFetchMissingDialog);
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.text('ADB'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Helper APK').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(c.appDrawerSettings.iconFetchMethod, IconFetchMethod.adbScrape);
    });

    testWidgets('Continue saves the chosen method', (tester) async {
      final c = withApps(allLoaded: false);
      await _pumpOpener(tester, c, showFetchMissingDialog);

      await tester.tap(find.text('ADB'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Helper APK').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(c.appDrawerSettings.iconFetchMethod, IconFetchMethod.helperApk);
    });
  });
}
