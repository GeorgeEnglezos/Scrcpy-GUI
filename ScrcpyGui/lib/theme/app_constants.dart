/// Application-wide UI constants and dimensions.
///
/// This file defines standardized dimensions, padding, and sizing values
/// used consistently across the application for UI components.
library;

import 'package:flutter/painting.dart';

/// Standard height for input rows and interactive elements
const double kRowHeight = 52;

/// Horizontal padding inside input elements
const double kRowHorizontalPadding = 16;

/// Vertical padding inside input elements
const double kRowVerticalPadding = 12;

/// Standard font size for body text and input fields
const double kFontSize = 14;

/// Font size for labels and secondary text
const double kLabelFontSize = 13;

/// Standard size for checkboxes and check icons
const double kCheckboxSize = 20;

/// Monospace text for commands, logs, key chips and scripts. Windows has no
/// font named "monospace", so Consolas comes first.
const TextStyle kMonoStyle = TextStyle(
  fontFamily: 'Consolas',
  fontFamilyFallback: ['Menlo', 'DejaVu Sans Mono', 'monospace'],
);
