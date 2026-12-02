/// Compact checkbox + label row used by the App Drawer fetch-method cards
/// and dialogs.
library;

import 'package:flutter/material.dart';

import '../../theme/app_theme_colors.dart';

class CheckboxRow extends StatelessWidget {
  final String label;
  final bool value;
  final void Function(bool?) onChanged;

  const CheckboxRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: context.appPrimary,
              side: BorderSide(color: context.appTextSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: context.appTextSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
