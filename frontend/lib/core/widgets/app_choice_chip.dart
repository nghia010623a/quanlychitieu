import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Pill-shaped selectable chip used for category/filter/preset choices.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.height,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: 9,
    ),
    this.centered = false,
    this.selectedTextStyle,
    this.unselectedTextStyle,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double? height;
  final EdgeInsetsGeometry padding;
  final bool centered;
  final TextStyle? selectedTextStyle;
  final TextStyle? unselectedTextStyle;

  @override
  Widget build(BuildContext context) {
    final defaultSelectedStyle = AppTypography.label.copyWith(
      color: AppColors.navy,
      fontWeight: FontWeight.w700,
    );
    final defaultUnselectedStyle = AppTypography.label.copyWith(
      color: AppColors.slate,
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.white,
        borderRadius: AppRadii.pillBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.pillBorder,
          child: Container(
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: AppRadii.pillBorder,
              boxShadow: AppShadows.control,
            ),
            alignment: centered ? Alignment.center : null,
            child: Text(
              label,
              style: selected
                  ? (selectedTextStyle ?? defaultSelectedStyle)
                  : (unselectedTextStyle ?? defaultUnselectedStyle),
            ),
          ),
        ),
      ),
    );
  }
}
