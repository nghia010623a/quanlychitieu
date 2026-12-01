import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../data/models/group_models.dart';

/// Bottom sheet chọn ví cá nhân dùng để đóng góp vào quỹ nhóm.
Future<int?> showGroupWalletPickerSheet(
    BuildContext context, {
      required List<PersonalWalletOptionModel> wallets,
      required int selectedIndex,
    }) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.navy.withValues(alpha: 0.4),
    builder: (sheetContext) {
      return AppBottomSheetFrame(
        title: 'Chọn nguồn tiền',
        subtitle: 'Số tiền đóng góp sẽ được trừ trực tiếp từ ví bạn chọn.',
        showDragHandle: true,
        showShadow: true,
        topRadius: 28,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        titleStyle: AppTypography.title.copyWith(fontSize: 18),
        titleSpacing: AppSpacing.lg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(wallets.length, (i) {
            final wallet = wallets[i];
            final isSelected = selectedIndex == i;
            return Padding(
              padding: EdgeInsets.only(bottom: i < wallets.length - 1 ? AppSpacing.sm : 0),
              child: Material(
                color: isSelected ? AppColors.primarySoft : AppColors.white,
                borderRadius: AppRadii.cardBorder,
                child: InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(i),
                  borderRadius: AppRadii.cardBorder,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.cardBorder,
                      border: Border.all(
                        color: isSelected ? const Color(0xFF76B6F2) : AppColors.progressTrack,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        AppCategoryIcon(
                          icon: Icons.account_balance_wallet_outlined,
                          size: 38,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(wallet.walletName, style: AppTypography.bodySemiBold),
                              Text(
                                'Số dư: ${CurrencyFormatter.formatVnd(wallet.balance)}',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF3A8FDC),
                            size: 22,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      );
    },
  );
}