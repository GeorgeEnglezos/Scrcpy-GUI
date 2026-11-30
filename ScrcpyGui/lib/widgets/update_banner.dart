import 'package:flutter/material.dart';
import '../theme/app_theme_colors.dart';

/// Full-width bar offering a newer release: icon, title, version chip,
/// download button, optional skip, and dismiss. A nightly [version] gets the
/// nightly icon and texts.
class UpdateBanner extends StatelessWidget {
  final String version;
  final Color accent;
  final VoidCallback onDownload;
  final VoidCallback onDismiss;

  /// Shows "Skip this version" when set.
  final VoidCallback? onSkip;

  const UpdateBanner({
    super.key,
    required this.version,
    required this.accent,
    required this.onDownload,
    required this.onDismiss,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final isNightly = version.contains('nightly');
    final onSkip = this.onSkip;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(color: accent.withValues(alpha: 0.3), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isNightly ? Icons.science_outlined : Icons.update,
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text(
                  isNightly ? 'Nightly Build Available' : 'Update Available',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: context.appTextPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'v$version',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton(
            onPressed: onDownload,
            child: Text(isNightly ? 'Download Nightly' : 'Download Update'),
          ),
          if (onSkip != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onSkip,
              child: const Text('Skip this version'),
            ),
          ],
          const SizedBox(width: 8),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: context.appTextSecondary, size: 20),
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }
}
