/// Styled TextField with automatic controller management, label, tooltip,
/// and external value synchronization.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  /// Placeholder shown while the field is empty.
  final String? hint;

  /// Edits these reject are never applied, e.g. [digitsOnly].
  final List<TextInputFormatter>? inputFormatters;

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
    this.hint,
    this.inputFormatters,
  });

  /// Keeps an edit only when the whole new text matches [pattern], so a
  /// paste cannot slip an invalid value in. An older saved value the pattern
  /// rejects can still be shortened, so Backspace clears it.
  static List<TextInputFormatter> _whole(String pattern) {
    final re = RegExp(pattern);
    return [
      TextInputFormatter.withFunction(
        (old, next) =>
            re.hasMatch(next.text) ||
                (next.text.length < old.text.length && !re.hasMatch(old.text))
            ? next
            : old,
      ),
    ];
  }

  static final digitsOnly = _whole(r'^\d*$');

  /// Window positions may be negative (window.md).
  static final signedDigits = _whole(r'^-?\d*$');

  /// The angle is a float on the server side, so a sign and a decimal
  /// point are allowed (video.md).
  static final signedDecimal = _whole(r'^-?\d*\.?\d*$');

  /// Bit rates take an optional K or M suffix in either case (video.md,
  /// audio.md).
  static final bitRate = _whole(r'^\d*[KkMm]?$');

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
    final hint = widget.hint;
    final textField = DisabledFade(
      enabled: widget.enabled,
      child: SizedBox(
        height: kRowHeight,
        child: TextField(
          controller: _controller,
          enabled: widget.enabled,
          onChanged: widget.onChanged,
          inputFormatters: widget.inputFormatters,
          style: TextStyle(
            color: context.appTextPrimary,
            fontSize: kFontSize,
            fontWeight: FontWeight.w500,
          ),
          decoration: hint == null
              ? context.fieldDecoration(widget.label)
              : context
                    .fieldDecoration(widget.label)
                    .copyWith(
                      hintText: hint,
                      // Dimmer than a typed value, so an example is not read as
                      // a value that is already set.
                      hintStyle: TextStyle(
                        color: context.appTextSecondary.withValues(alpha: 0.55),
                        fontSize: kFontSize,
                      ),
                      // A resting label covers the hint, so float it.
                      floatingLabelBehavior: FloatingLabelBehavior.always,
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
