import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrcpy_gui_prod/models/phone_info_model.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer/app_drawer_tiles.dart';
import 'package:scrcpy_gui_prod/pages/app_drawer_page.dart';
import 'package:scrcpy_gui_prod/services/app_icon_controller.dart';
import 'package:scrcpy_gui_prod/services/device_manager_service.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';
import 'package:scrcpy_gui_prod/widgets/page_header.dart';

import '../helpers/themed_app.dart';

/// Fills labels and icons in memory instead of reading the icon cache on
/// disk, and never saves settings.
class _FakeController extends AppIconController {
  @override
  Future<void> loadForDevice(String deviceId, List<String> packages) async {
    currentDeviceId = deviceId;
    for (final pkg in packages) {
      labels[pkg] = 'App $pkg';
      // Sentinel: looked up, no icon. Keeps the grid out of the first-load
      // prompt without touching image files.
      icons[pkg] = File('');
    }
    notifyListeners();
  }

  @override
  Future<void> saveSettings() async => notifyListeners();
}

void main() {
  const device = 'device-1';
  late _FakeController controller;
  late DeviceManagerService devices;

  Future<void> pumpPage(
    WidgetTester tester,
    int appCount, {
    double width = 1200,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    DeviceManagerService.devicesInfo[device] = PhoneInfoModel(
      deviceId: device,
      packages: [for (var i = 0; i < appCount; i++) 'pkg$i'],
    );
    devices = DeviceManagerService(
      listDevices: () async => const [],
      fetchDeviceInfo: (id) async => PhoneInfoModel(deviceId: id),
    )..selectedDevice = device;
    controller = _FakeController();

    await tester.pumpWidget(
      themedApp(
        const AppDrawerPage(),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
        providers: [
          ChangeNotifierProvider<DeviceManagerService>.value(value: devices),
          ChangeNotifierProvider<AppIconController>.value(value: controller),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  tearDown(() => DeviceManagerService.devicesInfo.clear());

  testWidgets('builds only the tiles near the screen', (tester) async {
    await pumpPage(tester, 600);

    expect(find.byType(AppTile, skipOffstage: false), findsWidgets);
    expect(
      tester.widgetList(find.byType(AppTile, skipOffstage: false)).length,
      lessThan(600),
    );
  });

  testWidgets('tile rows fill the section with no gap on the right', (
    tester,
  ) async {
    for (final width in [700.0, 1000.0, 1200.0, 1650.0]) {
      // Unmount first so each width starts a fresh page that loads its apps.
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester, 40, width: width);

      final rects = tester.widgetList(find.byType(AppTile)).map(
        (t) => tester.getRect(find.byWidget(t)),
      );
      final left = rects.map((r) => r.left).reduce((a, b) => a < b ? a : b);
      final right = rects.map((r) => r.right).reduce((a, b) => a > b ? a : b);

      // The section's padding is the same on both sides, so a full row
      // leaves the same margin on the right as on the left.
      expect(width - right, closeTo(left, 0.5), reason: 'width $width');
    }
  });

  testWidgets('shows the shared header with the app count', (tester) async {
    await pumpPage(tester, 3);

    expect(find.byType(PageHeader), findsOneWidget);
    expect(find.text('3 / 3 apps'), findsOneWidget);
  });

  testWidgets('search gets a clear button that empties it', (tester) async {
    await pumpPage(tester, 3);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'pkg1');
    await tester.pump();
    expect(find.text('1 / 3 apps'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('3 / 3 apps'), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('header buttons stay in place, disabled, while loading', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    IconButton button(String tooltip) => tester.widget<IconButton>(
      find.descendant(
        of: find.byTooltip(tooltip),
        matching: find.byType(IconButton),
      ),
    );
    final searchBefore = tester.getTopLeft(find.byType(TextField).first);

    controller.isLoading = true;
    controller.notifyListeners();
    await tester.pump();

    expect(button('Fetch missing icons & labels').onPressed, isNull);
    expect(button('Manage Groups').onPressed, isNull);
    expect(tester.getTopLeft(find.byType(TextField).first), searchBefore);
  });

  testWidgets('pinned apps are listed under Pinned', (tester) async {
    await pumpPage(tester, 3);

    controller.toggleFavorite('pkg1');
    await tester.pump();

    expect(find.text('Pinned'), findsOneWidget);
    expect(find.text('Favorites'), findsNothing);
  });

  testWidgets('a pinned app shows only under Pinned, not its group', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    controller.createGroup('Games');
    controller.moveToGroup('pkg1', 0);
    controller.moveToGroup('pkg2', 0);

    controller.toggleFavorite('pkg1');
    controller.toggleFavorite('pkg0');
    await tester.pump();

    expect(find.text('App pkg1'), findsOneWidget);
    expect(find.text('App pkg0'), findsOneWidget);
    expect(find.text('Games'), findsOneWidget); // still holds pkg2
    expect(find.text('Other'), findsNothing); // its only app is pinned

    controller.toggleFavorite('pkg1');
    await tester.pump();
    expect(find.text('App pkg1'), findsOneWidget);
    expect(controller.groupIndexOf('pkg1'), 0);
  });

  testWidgets('hidden apps leave the grid for a collapsed Hidden section', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    expect(find.text('Hidden'), findsNothing);

    controller.toggleFavorite('pkg1');
    controller.toggleHidden('pkg1');
    await tester.pump();

    expect(find.text('Pinned'), findsNothing);
    expect(find.text('Hidden'), findsOneWidget);
    expect(find.text('2 / 3 apps'), findsOneWidget);
    expect(find.text('App pkg1'), findsNothing);

    await tester.tap(find.text('Hidden'));
    await tester.pump();
    expect(find.text('App pkg1'), findsOneWidget);
  });

  testWidgets('a search matching only hidden apps still shows them', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    controller.toggleHidden('pkg1');
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'pkg1');
    await tester.pump();

    expect(find.text('Hidden'), findsOneWidget);
    expect(find.textContaining('No apps match'), findsNothing);
    // Open while searching, so the match itself shows.
    expect(find.text('App pkg1'), findsOneWidget);
  });

  Future<void> menuAction(WidgetTester tester, String app, String item) async {
    await tester.tap(find.text(app), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pump();
  }

  testWidgets('Hide app from the menu offers Undo that unhides', (
    tester,
  ) async {
    await pumpPage(tester, 3);

    await menuAction(tester, 'App pkg1', 'Hide app');
    expect(controller.isHidden('pkg1'), isTrue);

    await tester.pumpAndSettle(); // let the snackbar finish sliding in
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(controller.isHidden('pkg1'), isFalse);
  });

  testWidgets('Undo after unhiding from the Hidden section keeps it shown', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    await menuAction(tester, 'App pkg1', 'Hide app');

    // Unhide before the snackbar times out, then press its Undo.
    await tester.tap(find.text('Hidden'));
    await tester.pump();
    await menuAction(tester, 'App pkg1', 'Unhide app');
    expect(controller.isHidden('pkg1'), isFalse);

    await tester.pumpAndSettle(); // let the snackbar finish sliding in
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(controller.isHidden('pkg1'), isFalse);
  });

  testWidgets('unhiding puts the app back in its pin and group', (
    tester,
  ) async {
    await pumpPage(tester, 3);
    controller.createGroup('Games');
    controller.moveToGroup('pkg2', 0);
    controller.toggleFavorite('pkg2');
    controller.toggleHidden('pkg2');
    await tester.pump();
    expect(find.text('Pinned'), findsNothing);
    expect(find.text('Games'), findsNothing);

    controller.toggleHidden('pkg2');
    await tester.pump();
    expect(find.text('Pinned'), findsOneWidget);
    expect(controller.groupIndexOf('pkg2'), 0);

    // Pinned apps show only under Pinned; unpinning returns it to Games.
    controller.toggleFavorite('pkg2');
    await tester.pump();
    expect(find.text('Games'), findsOneWidget);
  });
}
