import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/theme/app_theme.dart';
import 'package:scrcpy_gui_prod/widgets/panel_section.dart';

import '../helpers/themed_app.dart';

void main() {
  testWidgets('shows the title, count pill and content', (tester) async {
    await tester.pumpWidget(
      themedApp(
        const Scaffold(
          body: PanelSection(
            icon: Icons.folder,
            title: 'Games',
            count: 3,
            accentColor: Colors.blue,
            child: Text('tiles'),
          ),
        ),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
      ),
    );

    expect(find.text('Games'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('tiles'), findsOneWidget);
  });

  testWidgets('header tap and trailing reach the caller', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: PanelSectionHeader(
            icon: Icons.folder,
            title: 'Games',
            count: 3,
            accentColor: Colors.blue,
            open: false,
            onTap: () => taps++,
            trailing: const [Icon(Icons.expand_more)],
          ),
        ),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
      ),
    );

    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text('Games'));
    expect(taps, 1);
  });

  testWidgets('a header without a count shows no pill', (tester) async {
    await tester.pumpWidget(
      themedApp(
        const Scaffold(
          body: PanelSectionHeader(
            icon: Icons.headphones,
            title: 'Audio',
            accentColor: Colors.blue,
            open: true,
          ),
        ),
        theme: AppTheme.dark(const Color(0xFF00AAFF)),
      ),
    );

    expect(find.text('Audio'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });
}
