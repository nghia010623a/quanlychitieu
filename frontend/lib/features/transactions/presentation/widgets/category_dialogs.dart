import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dialog.dart';

/// Confirmation dialog matching `07 — Xác nhận xóa danh mục.png` and Backend
/// `CategoryService.deleteCategory` fallback reassignment to "Khác".
Future<bool> showDeleteCategoryDialog(
  BuildContext context, {
  required String categoryName,
  String fallbackName = 'Khác',
}) {
  return showAppDialog(
    context,
    icon: Icons.delete_outline_rounded,
    iconColor: AppColors.danger,
    iconBackgroundColor: AppColors.shoppingSurface,
    title: 'Xóa danh mục $categoryName?',
    message:
        'Danh mục “$categoryName” sẽ bị xóa. Các giao dịch thuộc danh mục này sẽ được chuyển sang “$fallbackName”, không bị xóa.',
    confirmLabel: 'Xóa danh mục',
    confirmBackgroundColor: AppColors.danger,
    confirmForegroundColor: AppColors.white,
    cancelLabel: 'Hủy',
  );
}
