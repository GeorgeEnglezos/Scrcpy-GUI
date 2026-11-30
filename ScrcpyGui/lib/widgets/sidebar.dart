/// Main navigation sidebar (Home, Favorites, Scripts, etc.).
library;

import 'package:flutter/material.dart';
import '../theme/app_theme_colors.dart';

/// A vertical navigation sidebar with icon-based menu items.
///
/// The [Sidebar] displays navigation options with icons and labels,
/// highlighting the currently selected item. It provides navigation
/// to different pages of the application.
///
/// Example:
/// ```dart
/// Sidebar(
///   selectedIndex: 0,
///   onItemSelected: (index) => navigateToPage(index),
///   showBatFilesTab: true,
/// )
/// ```
class Sidebar extends StatelessWidget {
  /// The index of the currently selected navigation item
  final int selectedIndex;

  /// Callback invoked when a navigation item is tapped
  final Function(int) onItemSelected;

  /// Whether to show the Scripts tab (configurable in settings)
  final bool showBatFilesTab;

  /// Whether to show the App Drawer tab (configurable in settings)
  final bool showAppDrawerTab;

  /// Whether to show the Logs tab (only when logging is enabled in settings)
  final bool showLogsTab;

  /// App version shown at the bottom; null until it has been read.
  final String? version;

  /// Creates a navigation sidebar.
  const Sidebar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
    this.showBatFilesTab = true,
    this.showAppDrawerTab = true,
    this.showLogsTab = false,
    this.version,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    final List<_SidebarItem> items = [
      const _SidebarItem(icon: Icons.home, label: 'Home'),
      const _SidebarItem(icon: Icons.save, label: 'Favorites'),
      if (showAppDrawerTab)
        const _SidebarItem(icon: Icons.grid_view, label: 'App Drawer'),
      if (showBatFilesTab)
        const _SidebarItem(icon: Icons.terminal, label: 'Scripts'),
      const _SidebarItem(icon: Icons.folder, label: 'Resources'),
      const _SidebarItem(icon: Icons.keyboard, label: 'Shortcuts'),
      if (showLogsTab)
        const _SidebarItem(icon: Icons.receipt_long, label: 'Logs'),
      const _SidebarItem(icon: Icons.settings, label: 'Settings'),
    ];

    // A Material, not a colored Container, so the items' focus and hover
    // highlights are painted visibly.
    return SizedBox(
      // 88 so the longest label, "App Drawer", fits on one line at 12 px.
      width: 88,
      height: double.infinity,
      child: Material(
        color: context.appSurface,
        child: Column(
          children: [
            const SizedBox(height: 20),
            Icon(Icons.phone_android, color: context.appPrimary, size: 32),
            const SizedBox(height: 40),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == selectedIndex;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 8,
                    ),
                    child: Semantics(
                      button: true,
                      selected: selected,
                      child: InkWell(
                        onTap: () => onItemSelected(index),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: selected
                                ? context.appPrimary.withValues(alpha: 0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              children: [
                                Icon(
                                  item.icon,
                                  color: selected
                                      ? context.appPrimary
                                      : textColor,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: selected
                                        ? context.appPrimary
                                        : textColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (version != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'v$version',
                  style: TextStyle(color: textColor, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem {
  final IconData icon;
  final String label;
  const _SidebarItem({required this.icon, required this.label});
}
