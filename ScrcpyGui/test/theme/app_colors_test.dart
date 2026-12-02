import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/models/color_preset.dart';
import 'package:scrcpy_gui_prod/theme/app_colors.dart';

void main() {
  test('Filled action buttons get white icons', () {
    expect(onColor(AppColors.actionGreen), Colors.white);
    expect(onColor(AppColors.actionRed), Colors.white);
  });
}
