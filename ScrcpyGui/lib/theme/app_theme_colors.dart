library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/color_theme_notifier.dart';
import 'app_constants.dart';

extension AppThemeColors on BuildContext {
  bool get isDarkTheme =>
      watch<ColorThemeNotifier>().current.brightness == 'dark';

  Color get appPrimary =>
      watch<ColorThemeNotifier>().current.primary;

  Color get appBackground =>
      watch<ColorThemeNotifier>().current.background;

  Color get appSurface =>
      watch<ColorThemeNotifier>().current.surface;

  Color get appInputFill =>
      watch<ColorThemeNotifier>().current.inputFill;

  Color get appDivider =>
      watch<ColorThemeNotifier>().current.divider;

  Color get appTextPrimary =>
      watch<ColorThemeNotifier>().current.textPrimary;

  Color get appTextSecondary =>
      watch<ColorThemeNotifier>().current.textSecondary;

  Color get appHover =>
      watch<ColorThemeNotifier>().current.hover;

  Color get appCommandSurface =>
      watch<ColorThemeNotifier>().current.commandSurface;

  Color get appOnPrimary => watch<ColorThemeNotifier>().current.onPrimary;

  Color get appFieldBorder =>
      watch<ColorThemeNotifier>().current.fieldBorder;

  /// Shared look of every labelled input. Borders come from the theme.
  InputDecoration fieldDecoration(String label, {Widget? suffix}) =>
      InputDecoration(
        filled: true,
        fillColor: appInputFill,
        labelText: label,
        labelStyle: TextStyle(
          color: appTextSecondary,
          fontSize: kLabelFontSize,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: appPrimary,
          fontSize: kLabelFontSize - 1,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: kRowHorizontalPadding,
          vertical: kRowVerticalPadding / 2,
        ),
        suffixIcon: suffix,
      );
}
