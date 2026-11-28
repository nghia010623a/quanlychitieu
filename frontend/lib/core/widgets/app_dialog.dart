import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Shows a standardized Keepoo modal dialog with an icon badge, title, message,
/// primary action button, and optional secondary cancel button.
Future<bool> showAppDialog(
  BuildContext context, {
  required IconData icon,
  required Color iconColor,
  required Color iconBackgroundColor,
  required String title,
  required String message,
  required String confirmLabel,
  Color confirmBackgroundColor = AppColors.danger,
  Color confirmForegroundColor = AppColors.white,
  String? cancelLabel,
  bool barrierDismissible = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: AppColors.navy.withValues(alpha: 0.4),
    builder: (dialogContext) {
      return AppDialog(
        icon: icon,
        iconColor: iconColor,
        iconBackgroundColor: iconBackgroundColor,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        confirmBackgroundColor: confirmBackgroundColor,
        confirmForegroundColor: confirmForegroundColor,
        cancelLabel: cancelLabel,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      );
    },
  );
  return result ?? false;
}

/// Standardized Keepoo confirmation/info dialog widget.
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onConfirm,
    this.confirmBackgroundColor = AppColors.danger,
    this.confirmForegroundColor = AppColors.white,
    this.cancelLabel,
    this.onCancel,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String title;
  final String message;
  final String confirmLabel;
  final Color confirmBackgroundColor;
  final Color confirmForegroundColor;
  final String? cancelLabel;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.profile),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconBackgroundColor,
                borderRadius: BorderRadius.circular(AppRadii.card),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 28,
                color: iconColor,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: AppTypography.title,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: AppTypography.body.copyWith(color: AppColors.slate),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: confirmBackgroundColor,
                  foregroundColor: confirmForegroundColor,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  confirmLabel,
                  style: AppTypography.button.copyWith(
                    color: confirmForegroundColor,
                  ),
                ),
              ),
            ),
            if (cancelLabel != null) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: onCancel ?? () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.borderStrong),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    cancelLabel!,
                    style: AppTypography.button.copyWith(color: AppColors.navy),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
