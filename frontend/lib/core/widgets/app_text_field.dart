import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    this.controller,
    this.focusNode,
    this.hintText = 'Nhập nội dung',
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.suffixText,
    this.suffixStyle,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.height = 48,
    this.borderRadius,
    this.contentPadding =
        const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    super.key,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final String? suffixText;
  final TextStyle? suffixStyle;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final double height;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry contentPadding;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: borderRadius ?? AppRadii.cardBorder,
            border: hasError
                ? Border.all(color: AppColors.danger, width: 1.5)
                : null,
            boxShadow: AppShadows.control,
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            obscureText: obscureText,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            style: AppTypography.body,
            cursorColor: AppColors.primary,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppTypography.body.copyWith(
                color: AppColors.placeholder,
              ),
              prefixIcon: prefixIcon,
              suffixIcon: suffixIcon,
              suffixText: suffixText,
              suffixStyle: suffixStyle ??
                  AppTypography.bodyMedium.copyWith(
                    color: AppColors.slate,
                  ),
              contentPadding: contentPadding,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.captionSmall.copyWith(
              color: AppColors.danger,
            ),
          ),
        ],
      ],
    );
  }
}
