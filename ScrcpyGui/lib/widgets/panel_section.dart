/// The shared panel look: a bordered card with a tinted header (icon chip,
/// title, optional count pill). Used by the Home panels, the App Drawer and
/// the Scripts tab.
library;

import 'package:flutter/material.dart';

import '../theme/app_theme_colors.dart';

const kPanelRadius = 12.0;

/// Space around a panel's content, below the header.
const kPanelContentPadding = EdgeInsets.fromLTRB(24, 12, 24, 24);

BoxDecoration panelDecoration(Color accentColor) => BoxDecoration(
  borderRadius: BorderRadius.circular(kPanelRadius),
  border: Border.all(color: accentColor.withValues(alpha: 0.3)),
);

class PanelSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;

  /// Shown as a pill after the title; null shows none.
  final int? count;
  final Color accentColor;

  /// Content shows below: squares the bottom corners and adds a divider.
  final bool open;
  final VoidCallback? onTap;
  final List<Widget> trailing;

  const PanelSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.count,
    required this.accentColor,
    required this.open,
    this.onTap,
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final radius = open
        ? const BorderRadius.vertical(top: Radius.circular(kPanelRadius))
        : BorderRadius.circular(kPanelRadius);
    return InkWell(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.1),
          borderRadius: radius,
          border: open
              ? Border(
                  bottom: BorderSide(color: accentColor.withValues(alpha: 0.3)),
                )
              : null,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: accentColor),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.appTextPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ...trailing,
          ],
        ),
      ),
    );
  }
}

/// A non-collapsible panel for box layouts; the App Drawer builds its own
/// sliver version around [PanelSectionHeader].
class PanelSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Color accentColor;
  final Widget child;

  const PanelSection({
    super.key,
    required this.icon,
    required this.title,
    required this.count,
    required this.accentColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: panelDecoration(accentColor),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelSectionHeader(
            icon: icon,
            title: title,
            count: count,
            accentColor: accentColor,
            open: true,
          ),
          Padding(padding: kPanelContentPadding, child: child),
        ],
      ),
    );
  }
}
