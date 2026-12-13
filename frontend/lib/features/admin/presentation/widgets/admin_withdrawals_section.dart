import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminWithdrawalsSection extends StatelessWidget {
  const AdminWithdrawalsSection({
    required this.items,
    required this.statusFilter,
    required this.onStatusFilterChanged,
    required this.onDecide,
    required this.onCopied,
    super.key,
  });

  final List<AdminWithdrawalItem> items;
  final String statusFilter;
  final ValueChanged<String> onStatusFilterChanged;
  final void Function(AdminWithdrawalItem item, bool approved) onDecide;
  final VoidCallback onCopied;

  @override
  Widget build(BuildContext context) {
    final pendingItems =
        items.where((e) => e.status == 'PENDING').toList(growable: false);
    final pendingTotal =
        pendingItems.fold<double>(0, (sum, e) => sum + e.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Duyệt rút quỹ nhóm',
          subtitle:
              'Kiểm tra số dư quỹ, đối chiếu tài khoản ngân hàng và phê duyệt chuyển khoản.',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 680 ? 3 : 1;
            const spacing = 10.0;
            final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Số yêu cầu hiển thị',
                    value: '${items.length}',
                    icon: Icons.receipt_long_rounded,
                    accentColor: AppColors.navy,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Đang chờ duyệt',
                    value: '${pendingItems.length}',
                    icon: Icons.hourglass_top_rounded,
                    accentColor: AppColors.warningText,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Giá trị chờ chuyển',
                    value: AdminFmt.vnd(pendingTotal),
                    icon: Icons.account_balance_rounded,
                    accentColor: AppColors.success,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final st in const ['PENDING', 'APPROVED', 'REJECTED', 'ALL'])
              ChoiceChip(
                label: Text(AdminFmt.withdrawalStatusLabel(st)),
                selected: statusFilter == st,
                onSelected: (_) => onStatusFilterChanged(st),
                selectedColor: AppColors.primarySurface,
                labelStyle: TextStyle(
                  color: statusFilter == st ? AppColors.navy : AppColors.slate,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide(
                  color: statusFilter == st ? AppColors.primary : AppColors.border,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          SizedBox(
            height: 240,
            child: AppStateView.empty(
              title: statusFilter == 'PENDING'
                  ? 'Không có yêu cầu rút quỹ chờ xử lý'
                  : 'Không có yêu cầu rút quỹ nào',
              subtitle:
                  'Các yêu cầu rút quỹ từ trưởng nhóm sẽ xuất hiện tại đây.',
              icon: Icons.check_circle_outline_rounded,
            ),
          )
        else
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _WithdrawalCard(
                item: item,
                onDecide: onDecide,
                onCopyAccount: () async {
                  await Clipboard.setData(
                    ClipboardData(text: item.accountNumber),
                  );
                  onCopied();
                },
              ),
            ),
      ],
    );
  }
}

class _WithdrawalCard extends StatelessWidget {
  const _WithdrawalCard({
    required this.item,
    required this.onDecide,
    required this.onCopyAccount,
  });

  final AdminWithdrawalItem item;
  final void Function(AdminWithdrawalItem item, bool approved) onDecide;
  final VoidCallback onCopyAccount;

  @override
  Widget build(BuildContext context) {
    final isPending = item.status == 'PENDING';
    final statusColor = AdminFmt.withdrawalStatusColor(item.status);
    final sufficientBalance = item.groupBalance >= item.amount;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.groupName.isEmpty
                          ? 'Quỹ #${item.groupId}'
                          : item.groupName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                        fontSize: 15.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Yêu cầu #${item.withdrawalId} · Quỹ #${item.groupId} · Tạo lúc ${AdminFmt.dateTime(item.createdAt)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AdminPillBadge(
                label: AdminFmt.withdrawalStatusLabel(item.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Số tiền yêu cầu rút',
                            style: TextStyle(
                              color: AppColors.slate,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AdminFmt.vnd(item.amount),
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Số dư quỹ hiện tại',
                          style: TextStyle(color: AppColors.slate, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AdminFmt.vnd(item.groupBalance),
                          style: TextStyle(
                            color: sufficientBalance
                                ? AppColors.success
                                : AppColors.danger,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 20, color: AppColors.border),
                Row(
                  children: [
                    const Icon(
                      Icons.account_balance_outlined,
                      size: 17,
                      color: AppColors.navy,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item.bankName} · ${item.accountNumber} · ${item.accountName}',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Sao chép số tài khoản',
                      onPressed: onCopyAccount,
                      icon: const Icon(Icons.copy_rounded, size: 17),
                    ),
                  ],
                ),
                if (item.requestedByNickname.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Người yêu cầu: ${item.requestedByFullName.isEmpty ? '' : '${item.requestedByFullName} '}(@${item.requestedByNickname})',
                    style: const TextStyle(color: AppColors.slate, fontSize: 12.5),
                  ),
                ],
                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Ghi chú người gửi: ${item.note}',
                    style: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (!isPending &&
                    (item.adminNote.isNotEmpty ||
                        item.processedByNickname.isNotEmpty)) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Xử lý bởi @${item.processedByNickname} (${AdminFmt.dateTime(item.processedAt)})${item.adminNote.isNotEmpty ? ' · Ghi chú: ${item.adminNote}' : ''}',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isPending) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => onDecide(item, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: AppColors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Từ chối'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: sufficientBalance ? () => onDecide(item, true) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.white,
                  ),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Đã chuyển & duyệt'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
