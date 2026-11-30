/// App color palette - dark theme with purple accents
library;

import 'package:flutter/material.dart';

class AppColors {
  // Base
  static const background = Color(0xFF0E0E0E);
  static const surface = Color(0xFF161616);
  static const divider = Color(0xFF1F1F1F);

  // Secondary
  static const secondary = Color(0xFF6366F1);

  // Text
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFB3B3B3);

  /// Error state color (red)
  static const error = Color(0xFFEF4444);

  // Button colors
  // Button fills are deep enough that onColor() picks a white icon.
  /// Favorite, Stop and destructive-confirm button color (red)
  static const actionRed = Color(0xFFDC2626);

  /// Run and Connect button color (green)
  static const actionGreen = Color(0xFF15803D);

  /// Success status color (bright green, for text and icons on dark surfaces)
  static const successGreen = Color(0xFF22C55E);

  /// Primary color for recording panel
  static const recordingPrimary = Color(0xFFEF4444);

  /// Primary color for virtual display panel
  static const virtualDisplayPrimary = Color(0xFF3B82F6);

  /// Primary color for general commands panel
  static const generalPrimary = Color(0xFFF97316);

  /// Primary color for audio commands panel
  static const audioPrimary = Color(0xFF10B981);

  /// Primary color for package selector panel
  static const packagePrimary = Color(0xFFF59E0B);

  /// Primary color for display/window panel
  static const displayWindowPrimary = Color(0xFF06B6D4);

  /// Primary color for network/connection panel
  static const networkConnectionPrimary = Color(0xFFEC4899);
}

/// Per-panel hue (keyed by `panelType`) for the panel border, header, icon
/// and the command's flag colors. Panels not listed use the preset primary.
const Map<String, Color> panelColors = {
  'Recording': AppColors.recordingPrimary,
  'Virtual Display': AppColors.virtualDisplayPrimary,
  'General': AppColors.generalPrimary,
  'Audio': AppColors.audioPrimary,
  'Package Selector': AppColors.packagePrimary,
  'Display/Window': AppColors.displayWindowPrimary,
  'Network/Connection': AppColors.networkConnectionPrimary,
};
