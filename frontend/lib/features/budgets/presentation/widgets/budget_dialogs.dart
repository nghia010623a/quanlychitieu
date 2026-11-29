import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/budget.dart';

/// Shows UI-08.8 confirmation dialog before deleting a budget.
Future<bool> showDeleteBudgetDialog(
  BuildContext context, {
  required String categoryName,
}) {
  return showAppDialog(
    context,
    icon: Icons.delete_outline_rounded,
    iconColor: AppColors.danger,
    iconBackgroundColor: AppColors.shoppingSurface,
    title: 'Xóa ngân sách $categoryName?',
    message:
        'Các giao dịch đã ghi nhận vẫn được giữ nguyên. Chỉ hạn mức và lịch sử tiến độ của ngân sách này bị xóa.',
    confirmLabel: 'Xóa ngân sách',
    confirmBackgroundColor: const Color(0xFFFF0000),
    confirmForegroundColor: AppColors.white,
    cancelLabel: 'Giữ lại',
  );
}

/// Shows UI-08.9 confirmation dialog after creating a budget.
Future<void> showBudgetCreatedDialog(
  BuildContext context, {
  required BudgetEntity budget,
}) async {
  final periodText = switch (budget.periodType) {
    BudgetPeriodType.month =>
      'tháng ${budget.startDate.month}/${budget.startDate.year}',
    BudgetPeriodType.week =>
      'tuần ${AppDateTime.formatCompactRange(budget.startDate, budget.endDate)}',
    BudgetPeriodType.quarter =>
      'quý ${((budget.startDate.month - 1) ~/ 3) + 1}/${budget.startDate.year}',
    BudgetPeriodType.custom =>
      'từ ${AppDateTime.formatCompactRange(budget.startDate, budget.endDate)}',
  };

  await showAppDialog(
    context,
    icon: Icons.check_rounded,
    iconColor: const Color(0xFF3699ED),
    iconBackgroundColor: AppColors.primarySoft,
    title: 'Đã tạo ngân sách',
    message:
        'Ngân sách ${budget.category.name} $periodText (${CurrencyFormatter.formatVnd(budget.limitAmount)}) đã được tạo. Keepoo sẽ nhắc bạn khi chi đạt ${budget.alertPercent}% hạn mức.',
    confirmLabel: 'Xem ngân sách',
    confirmBackgroundColor: AppColors.primary,
    confirmForegroundColor: AppColors.navy,
    barrierDismissible: false,
  );
}
