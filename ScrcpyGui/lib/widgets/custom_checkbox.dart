/// Styled checkbox with a label and optional tooltip; the entire row is
/// clickable.
library;

import 'package:flutter/material.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'disabled_fade.dart';

/// A customized checkbox with label and consistent styling.
///
/// The [CustomCheckbox] provides a clickable row containing a label and checkbox.
/// The entire container is interactive, with visual feedback showing the selected state.
/// The border color changes to primary when checked, providing clear visual feedback.
///
/// Example:
/// ```dart
/// CustomCheckbox(
///   label: 'Stay Awake',
///   value: true,
///   onChanged: (value) => print('Checkbox is now: $value'),
///   tooltip: 'Keep the device screen on',
/// )
/// ```
class CustomCheckbox extends StatelessWidget {
  /// The label text displayed next to the checkbox
  final String label;

  /// The current checked state of the checkbox
  final bool value;

  /// Callback invoked when the checkbox state changes
  final Function(bool) onChanged;

  /// Optional tooltip message displayed on hover
  final String? tooltip;

  /// Why the input is disabled; non-null greys it out and leads its tooltip.
  final String? disabledReason;

  bool get enabled => disabledReason == null;

  /// Creates a custom checkbox.
  ///
  /// The [label], [value], and [onChanged] parameters are required.
  /// The [tooltip] parameter is optional.
  const CustomCheckbox({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.tooltip,
    this.disabledReason,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    // A ticked but disabled option is not applied, so its active look is
    // dimmed while still hinting that the choice is remembered.
    final activeAlpha = enabled ? 1.0 : 0.5;
    final checkbox = DisabledFade(
      enabled: enabled,
      child: SizedBox(
        height: kRowHeight,
        // Drawn with the same InputDecorator as the text fields so the outline
        // lines up exactly with them in a shared row.
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? () => onChanged(!value) : null,
          child: InputDecorator(
            isEmpty: true,
            decoration: context
                .fieldDecoration(
                  label,
                  suffix: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: SizedBox(
                      width: kCheckboxSize,
                      height: kCheckboxSize,
                      child: Checkbox(
                        value: value,
                        onChanged: enabled
                            ? (val) => onChanged(val ?? false)
                            : null,
                        activeColor: context.appPrimary,
                        checkColor: context.appOnPrimary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: const VisualDensity(
                          vertical: -4,
                          horizontal: -4,
                        ),
                      ),
                    ),
                  ),
                )
                .copyWith(
                  floatingLabelBehavior: FloatingLabelBehavior.never,
                  labelStyle: TextStyle(
                    color: value
                        ? context.appTextPrimary.withValues(alpha: activeAlpha)
                        : textColor,
                    fontSize: kFontSize,
                    fontWeight: FontWeight.w500,
                  ),
                  enabledBorder: value
                      ? OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(
                            color: context.appPrimary.withValues(
                              alpha: activeAlpha,
                            ),
                          ),
                        )
                      : null,
                ),
          ),
        ),
      ),
    );

    return OptionTooltip(
      message: tooltip,
      disabledReason: disabledReason,
      child: checkbox,
    );
  }
}
