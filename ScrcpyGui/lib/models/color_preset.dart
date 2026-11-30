import 'package:flutter/material.dart';

/// Black or white, whichever reads better on [background]. 0.18 is the
/// luminance where both give the same contrast.
Color onColor(Color background) =>
    background.computeLuminance() > 0.18 ? Colors.black : Colors.white;

class ColorPreset {
  final String name;
  final String brightness; // 'dark' or 'light'
  final Color primary;
  final Color background;
  final Color surface;
  final Color inputFill;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color hover;
  final Color commandSurface;

  const ColorPreset({
    required this.name,
    required this.brightness,
    required this.primary,
    required this.background,
    required this.surface,
    required this.inputFill,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.hover,
    required this.commandSurface,
  });

  /// Outline of inputs and checkboxes. 80% keeps 3:1 against the field on
  /// every built-in preset (WCAG 1.4.11).
  Color get fieldBorder => textSecondary.withValues(alpha: 0.8);

  /// Label color for anything filled with [primary].
  Color get onPrimary => onColor(primary);

  factory ColorPreset.fromJson(Map<String, dynamic> json) => ColorPreset(
    name: json['name'] as String,
    brightness: json['brightness'] as String? ?? 'dark',
    primary: _hex(json['primary'] as String? ?? '#8B5CF6'),
    background: _hex(json['background'] as String? ?? '#0E0E0E'),
    surface: _hex(json['surface'] as String? ?? '#161616'),
    inputFill: _hex(json['inputFill'] as String? ?? '#0E0E0E'),
    divider: _hex(json['divider'] as String? ?? '#1F1F1F'),
    textPrimary: _hex(json['textPrimary'] as String? ?? '#FFFFFF'),
    textSecondary: _hex(json['textSecondary'] as String? ?? '#B3B3B3'),
    hover: _hex(json['hover'] as String? ?? '#2A2A2A'),
    commandSurface: _hex(json['commandSurface'] as String? ?? '#1F1F1F'),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'brightness': brightness,
    'primary': _toHex(primary),
    'background': _toHex(background),
    'surface': _toHex(surface),
    'inputFill': _toHex(inputFill),
    'divider': _toHex(divider),
    'textPrimary': _toHex(textPrimary),
    'textSecondary': _toHex(textSecondary),
    'hover': _toHex(hover),
    'commandSurface': _toHex(commandSurface),
  };

  static Color _hex(String hex) =>
      Color(int.parse('FF${hex.replaceFirst('#', '')}', radix: 16));

  static String _toHex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
}
