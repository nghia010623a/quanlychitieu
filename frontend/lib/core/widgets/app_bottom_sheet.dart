import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Shows a modal bottom sheet wrapped in [AppBottomSheetFrame].
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  String? subtitle,
  bool showDragHandle = false,
  bool showShadow = false,
  double topRadius = 24,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(20, 14, 20, 20),
  TextStyle? titleStyle,
  double titleSpacing = AppSpacing.md,
  CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
  bool flexibleChild = false,
  bool isScrollControlled = false,
  Color? barrierColor,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: barrierColor,
    builder: (_) => AppBottomSheetFrame(
      title: title,
      subtitle: subtitle,
      showDragHandle: showDragHandle,
      showShadow: showShadow,
      topRadius: topRadius,
      padding: padding,
      titleStyle: titleStyle,
      titleSpacing: titleSpacing,
      crossAxisAlignment: crossAxisAlignment,
      flexibleChild: flexibleChild,
      child: child,
    ),
  );
}

/// Standardized rounded white bottom sheet container for Keepoo modals.
class AppBottomSheetFrame extends StatelessWidget {
  const AppBottomSheetFrame({
    required this.title,
    required this.child,
    this.subtitle,
    this.showDragHandle = false,
    this.showShadow = false,
    this.topRadius = 24,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 20),
    this.titleStyle,
    this.titleSpacing = AppSpacing.md,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.flexibleChild = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final bool showDragHandle;
  final bool showShadow;
  final double topRadius;
  final EdgeInsetsGeometry padding;
  final TextStyle? titleStyle;
  final double titleSpacing;
  final CrossAxisAlignment crossAxisAlignment;
  final bool flexibleChild;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(top: Radius.circular(topRadius));

    final content = Material(
      color: AppColors.white,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: crossAxisAlignment,
            children: [
              if (showDragHandle) ...[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.disabledSurface,
                      borderRadius: AppRadii.pillBorder,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              Text(
                title,
                style: titleStyle ?? AppTypography.title,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle!,
                  style: AppTypography.caption,
                ),
              ],
              SizedBox(height: titleSpacing),
              if (flexibleChild) Flexible(child: child) else child,
            ],
          ),
        ),
      ),
    );

    if (!showShadow) return content;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F172D4D),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: content,
    );
  }
}
