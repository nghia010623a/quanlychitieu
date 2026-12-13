import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminTransactionsSection extends StatelessWidget {
  const AdminTransactionsSection({
    required this.data,
    required this.searchController,
    required this.typeFilter,
    required this.statusFilter,
    required this.fromDate,
    required this.toDate,
    required this.onSearch,
    required this.onTypeChanged,
    required this.onStatusChanged,
    required this.onPickFromDate,
    required this.onPickToDate,
    required this.onClearDates,
    required this.onPageChanged,
    required this.onInspectTransaction,
    super.key,
  });

  final AdminTransactionsPage data;
  final TextEditingController searchController;
  final String typeFilter;
  final String statusFilter;
  final DateTime? fromDate;
  final DateTime? toDate;
  final VoidCallback onSearch;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onPickFromDate;
  final VoidCallback onPickToDate;
  final VoidCallback onClearDates;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<AdminTransactionItem> onInspectTransaction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Giám sát giao dịch',
          subtitle:
              'Tra cứu toàn bộ giao dịch trong hệ thống theo từ khóa, loại, trạng thái và thời gian.',
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSearch(),
                decoration: InputDecoration(
                  hintText: 'Tìm theo mô tả, mã GD hoặc @nickname',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            searchController.clear();
                            onSearch();
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: onSearch,
                      ),
                    ],
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 560;
                  final typeField = DropdownButtonFormField<String>(
                    initialValue: typeFilter,
                    decoration: const InputDecoration(
                      labelText: 'Loại giao dịch',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                      DropdownMenuItem(value: 'INCOME', child: Text('Thu nhập')),
                      DropdownMenuItem(value: 'EXPENSE', child: Text('Chi tiêu')),
                      DropdownMenuItem(value: 'DEPOSIT', child: Text('Nạp tiền')),
                      DropdownMenuItem(value: 'WITHDRAW', child: Text('Rút quỹ')),
                      DropdownMenuItem(value: 'TRANSFER', child: Text('Chuyển ví')),
                      DropdownMenuItem(
                        value: 'GROUP_CONTRIBUTION',
                        child: Text('Đóng góp quỹ'),
                      ),
                    ],
                    onChanged: (v) => onTypeChanged(v ?? 'ALL'),
                  );
                  final statusField = DropdownButtonFormField<String>(
                    initialValue: statusFilter,
                    decoration: const InputDecoration(
                      labelText: 'Trạng thái',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                      DropdownMenuItem(value: 'SUCCESS', child: Text('Thành công')),
                      DropdownMenuItem(value: 'PROCESSING', child: Text('Đang xử lý')),
                      DropdownMenuItem(value: 'CANCELLED', child: Text('Đã hủy')),
                      DropdownMenuItem(value: 'FAILED', child: Text('Thất bại')),
                    ],
                    onChanged: (v) => onStatusChanged(v ?? 'ALL'),
                  );

                  if (compact) {
                    return Column(
                      children: [
                        typeField,
                        const SizedBox(height: 10),
                        statusField,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: typeField),
                      const SizedBox(width: 10),
                      Expanded(child: statusField),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickFromDate,
                      icon: const Icon(Icons.date_range_rounded, size: 17),
                      label: Text(
                        fromDate == null
                            ? 'Từ ngày'
                            : AdminFmt.date(fromDate),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickToDate,
                      icon: const Icon(Icons.event_rounded, size: 17),
                      label: Text(
                        toDate == null ? 'Đến ngày' : AdminFmt.date(toDate),
                      ),
                    ),
                  ),
                  if (fromDate != null || toDate != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Xóa lọc ngày',
                      onPressed: onClearDates,
                      icon: const Icon(Icons.filter_alt_off_rounded),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Text(
                'Tìm thấy ${data.totalElements} giao dịch',
                style: const TextStyle(
                  color: AppColors.slate,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                'Trang ${data.totalPages == 0 ? 0 : data.page + 1} / ${data.totalPages}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (data.items.isEmpty)
          const SizedBox(
            height: 240,
            child: AppStateView.empty(
              title: 'Không có giao dịch nào',
              subtitle: 'Thử thay đổi bộ lọc hoặc khoảng thời gian.',
              icon: Icons.receipt_long_outlined,
            ),
          )
        else ...[
          for (final item in data.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TransactionCard(
                item: item,
                onTap: () => onInspectTransaction(item),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: data.page > 0
                    ? () => onPageChanged(data.page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                'Trang ${data.totalPages == 0 ? 0 : data.page + 1} / ${data.totalPages}',
                style: const TextStyle(
                  color: AppColors.slate,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                onPressed: data.page + 1 < data.totalPages
                    ? () => onPageChanged(data.page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.item, required this.onTap});

  final AdminTransactionItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AdminFmt.txTypeColor(item.type);
    final isPositive = item.type == 'INCOME' || item.type == 'DEPOSIT';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(AdminFmt.txTypeIcon(item.type), color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description.isEmpty ? item.code : item.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.code} · @${item.owner} · ${item.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.slate, fontSize: 12),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdminPillBadge(
                      label: AdminFmt.txTypeLabel(item.type),
                      color: color,
                    ),
                    AdminPillBadge(
                      label: AdminFmt.txStatusLabel(item.status),
                      color: AdminFmt.txStatusColor(item.status),
                    ),
                    AdminPillBadge(
                      label: AdminFmt.txSourceLabel(item.source),
                      color: AppColors.slate,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isPositive ? '+' : '-'}${AdminFmt.vnd(item.amount)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AdminFmt.dateTime(item.time),
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              if (item.receiptImageUrl.isNotEmpty) ...[
                const SizedBox(height: 4),
                const Icon(
                  Icons.receipt_rounded,
                  size: 15,
                  color: Color(0xFF28559A),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class AdminTransactionDetailDialog extends StatelessWidget {
  const AdminTransactionDetailDialog({required this.item, super.key});

  final AdminTransactionItem item;

  @override
  Widget build(BuildContext context) {
    final color = AdminFmt.txTypeColor(item.type);
    final receiptUrl = item.receiptImageUrl.isEmpty
        ? null
        : (item.receiptImageUrl.startsWith('http')
              ? item.receiptImageUrl
              : '${AppConfig.baseUrl}${item.receiptImageUrl}');

    final rows = [
      ('Mã giao dịch', item.code),
      ('Loại', AdminFmt.txTypeLabel(item.type)),
      ('Trạng thái', AdminFmt.txStatusLabel(item.status)),
      ('Nguồn tạo', AdminFmt.txSourceLabel(item.source)),
      (
        'Người thực hiện',
        item.ownerFullName.isEmpty
            ? '@${item.owner}'
            : '${item.ownerFullName} (@${item.owner})',
      ),
      ('Danh mục', item.category),
      if (item.sourceWallet.isNotEmpty) ('Ví nguồn', item.sourceWallet),
      if (item.destinationWallet.isNotEmpty)
        ('Ví đích', item.destinationWallet),
      ('Thời gian', AdminFmt.dateTime(item.time)),
      if (item.description.isNotEmpty) ('Mô tả', item.description),
    ];

    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(AdminFmt.txTypeIcon(item.type), color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chi tiết giao dịch',
                          style: TextStyle(
                            color: AppColors.slate,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          AdminFmt.vnd(item.amount),
                          style: TextStyle(
                            color: color,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 124,
                                child: Text(
                                  rows[i].$1,
                                  style: const TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  rows[i].$2,
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (receiptUrl != null) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Ảnh hóa đơn đính kèm',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(
                        receiptUrl,
                        height: 220,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          height: 100,
                          color: AppColors.background,
                          alignment: Alignment.center,
                          child: const Text(
                            'Không thể tải ảnh hóa đơn',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
