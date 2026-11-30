/// Styled TextField with automatic controller management, label, tooltip,
/// and external value synchronization.
library;

import 'package:flutter/material.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme_colors.dart';
import 'disabled_fade.dart';

/// A customized text input field with consistent styling and behavior.
///
/// The [CustomTextField] provides a styled text input with automatic controller
/// management, label support, and optional tooltip functionality. It maintains
/// internal state while synchronizing with external value changes.
///
/// Example:
/// ```dart
/// CustomTextField(
///   label: 'Port Number',
///   value: '5555',
///   onChanged: (value) => print('New value: $value'),
///   tooltip: 'Enter the ADB port number',
/// )
/// ```
class CustomTextField extends StatefulWidget {
  /// The label text displayed in the text field
  final String label;

  /// The initial or external value for the text field
  final String? value;

  /// Callback invoked when the text value changes
  final Function(String) onChanged;

  /// Optional tooltip message displayed on hover
  final String? tooltip;

  /// Why the input is disabled; non-null greys it out and leads its tooltip.
  final String? disabledReason;

  bool get enabled => disabledReason == null;

  /// Creates a custom text field.
  ///
  /// The [label] and [onChanged] parameters are required.
  /// The [value] and [tooltip] parameters are optional.
  const CustomTextField({
    super.key,
    required this.label,
    this.value,
    required this.onChanged,
    this.tooltip,
    this.disabledReason,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = context.appTextSecondary;
    final textField = DisabledFade(
      enabled: widget.enabled,
      child: SizedBox(
        height: kRowHeight,
        child: TextField(
          controller: _controller,
          onChanged: widget.onChanged,
          style: TextStyle(
            color: textColor,
            fontSize: kFontSize,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: context.appInputFill,
            labelText: widget.label,
            floatingLabelBehavior: FloatingLabelBehavior.auto,
            labelStyle: TextStyle(
              color: textColor,
              fontSize: kLabelFontSize,
              fontWeight: FontWeight.w500,
            ),
            floatingLabelStyle: TextStyle(
              color: context.appPrimary,
              fontSize: kLabelFontSize - 1,
              fontWeight: FontWeight.w500,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: kRowHorizontalPadding,
              vertical: kRowVerticalPadding / 2,
            ),
          ),
        ),
      ),
    );

    return OptionTooltip(
      message: widget.tooltip,
      disabledReason: widget.disabledReason,
      child: textField,
    );
  }
}
