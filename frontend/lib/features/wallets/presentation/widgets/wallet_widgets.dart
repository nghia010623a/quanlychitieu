import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../domain/entities/wallet.dart';

/// Confirmation dialog matching `UI-02.5 Xác nhận xóa Ví.png`.
Future<bool> showDeleteWalletDialog(
  BuildContext context, {
  required String walletName,
}) {
  return showAppDialog(
    context,
    icon: Icons.delete_outline_rounded,
    iconColor: AppColors.danger,
    iconBackgroundColor: AppColors.shoppingSurface,
    title: 'Xóa Ví này?',
    message:
        'Ví "$walletName" sẽ bị xóa khỏi danh sách và tổng số dư. Lịch sử giao dịch vẫn được lưu trữ để bạn tra cứu.',
    confirmLabel: 'Xóa Ví',
    confirmBackgroundColor: const Color(0xFFFF0000),
    confirmForegroundColor: AppColors.white,
    cancelLabel: 'Hủy',
  );
}

/// Summary card showing total balance and optional monthly income/expense.
class WalletBalanceSummaryCard extends StatelessWidget {
  const WalletBalanceSummaryCard({
    required this.title,
    required this.amount,
    required this.subtitle,
    this.monthlyIncome,
    this.monthlyExpense,
    this.icon = Icons.account_balance_wallet_outlined,
    super.key,
  });

  final String title;
  final double amount;
  final String subtitle;
  final double? monthlyIncome;
  final double? monthlyExpense;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final hasCashflow = monthlyIncome != null && monthlyExpense != null;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.slate,
                  ),
                ),
              ),
              Icon(
                icon,
                size: 22,
                color: const Color(0xFF3699ED),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            CurrencyFormatter.formatVnd(amount),
            style: AppTypography.display,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.caption,
          ),
          if (hasCashflow) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _CashflowStat(
                    label: 'Tổng thu tháng',
                    amount: monthlyIncome!,
                    isIncome: true,
                  ),
                ),
                Container(
                  width: 1,
                  height: 34,
                  color: AppColors.border,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _CashflowStat(
                    label: 'Tổng chi tháng',
                    amount: monthlyExpense!,
                    isIncome: false,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CashflowStat extends StatelessWidget {
  const _CashflowStat({
    required this.label,
    required this.amount,
    required this.isIncome,
  });

  final String label;
  final double amount;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    final color = isIncome ? AppColors.success : AppColors.danger;
    final formatted = isIncome
        ? '+${CurrencyFormatter.formatVnd(amount.abs())}'
        : '-${CurrencyFormatter.formatVnd(amount.abs())}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.captionSmall),
        const SizedBox(height: 2),
        Text(
          formatted,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySemiBold.copyWith(color: color),
        ),
      ],
    );
  }
}

/// Wallet card item matching `UI-01.1` and `UI-02.1`.
class WalletListTileCard extends StatelessWidget {
  const WalletListTileCard({
    required this.wallet,
    this.onTap,
    super.key,
  });

  final WalletEntity wallet;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppCategoryIcon(
            icon: wallet.visualKind.icon,
            size: 36,
            iconSize: 20,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  wallet.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatVnd(wallet.balance),
                  style: AppTypography.section,
                ),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.placeholder,
            ),
        ],
      ),
    );
  }
}

/// Transaction row item used in Dashboard recent transactions and Wallet Detail.
class WalletTransactionRow extends StatelessWidget {
  const WalletTransactionRow({
    required this.transaction,
    this.showWalletName = false,
    this.onTap,
    super.key,
  });

  final WalletTransactionItem transaction;
  final bool showWalletName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hour = transaction.transactionTime.hour.toString().padLeft(2, '0');
    final minute =
        transaction.transactionTime.minute.toString().padLeft(2, '0');
    final timeStr = '$hour:$minute';
    final datePart = AppDateTime.formatDayMonth(transaction.transactionTime);

    final subtitleParts = <String>[
      transaction.displayCategory,
      if (showWalletName &&
          transaction.walletName != null &&
          transaction.walletName!.isNotEmpty)
        transaction.walletName!,
      '$timeStr · $datePart',
    ];

    final amountColor =
        transaction.isIncome ? AppColors.success : AppColors.danger;

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          AppCategoryIcon(
            icon: transaction.icon,
            tone: transaction.tone,
            size: 40,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySemiBold,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatSignedVnd(transaction.signedAmount),
            style: AppTypography.bodySemiBold.copyWith(color: amountColor),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.iconBorder,
      child: content,
    );
  }
}
