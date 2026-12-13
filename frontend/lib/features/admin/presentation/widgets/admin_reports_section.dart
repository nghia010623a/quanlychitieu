import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminReportsSection extends StatelessWidget {
  const AdminReportsSection({
    required this.report,
    required this.fromDate,
    required this.toDate,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onApplyPreset,
    required this.onRefresh,
    super.key,
  });

  final AdminReportData report;
  final DateTime? fromDate;
  final DateTime? toDate;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final void Function(DateTime from, DateTime to) onApplyPreset;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Báo cáo & Phân tích tài chính',
          subtitle:
              'Thống kê thu chi theo khoảng thời gian, cơ cấu danh mục và nguồn nhập giao dịch.',
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Tháng này'),
                    onPressed: () {
                      final start = DateTime(now.year, now.month, 1);
                      final end = DateTime(now.year, now.month + 1, 0);
                      onApplyPreset(start, end);
                    },
                  ),
                  ActionChip(
                    label: const Text('Tháng trước'),
                    onPressed: () {
                      final start = DateTime(now.year, now.month - 1, 1);
                      final end = DateTime(now.year, now.month, 0);
                      onApplyPreset(start, end);
                    },
                  ),
                  ActionChip(
                    label: const Text('3 tháng gần nhất'),
                    onPressed: () {
                      final start = DateTime(now.year, now.month - 2, 1);
                      final end = DateTime(now.year, now.month + 1, 0);
                      onApplyPreset(start, end);
                    },
                  ),
                  ActionChip(
                    label: const Text('6 tháng gần nhất'),
                    onPressed: () {
                      final start = DateTime(now.year, now.month - 5, 1);
                      final end = DateTime(now.year, now.month + 1, 0);
                      onApplyPreset(start, end);
                    },
                  ),
                  ActionChip(
                    label: const Text('Năm nay'),
                    onPressed: () {
                      final start = DateTime(now.year, 1, 1);
                      final end = DateTime(now.year, 12, 31);
                      onApplyPreset(start, end);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickFrom,
                      icon: const Icon(Icons.date_range_rounded, size: 17),
                      label: Text(
                        fromDate == null
                            ? 'Từ: ${report.from}'
                            : 'Từ: ${AdminFmt.date(fromDate)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickTo,
                      icon: const Icon(Icons.event_rounded, size: 17),
                      label: Text(
                        toDate == null
                            ? 'Đến: ${report.to}'
                            : 'Đến: ${AdminFmt.date(toDate)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: onRefresh,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: AppColors.white,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Lọc'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 560
                ? 2
                : 1;
            const spacing = 10.0;
            final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Tổng thu trong kỳ',
                    value: AdminFmt.vnd(report.income),
                    subtitle: '${report.incomeCount} giao dịch thu',
                    icon: Icons.south_west_rounded,
                    accentColor: AppColors.success,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Tổng chi trong kỳ',
                    value: AdminFmt.vnd(report.expense),
                    subtitle: '${report.expenseCount} giao dịch chi',
                    icon: Icons.north_east_rounded,
                    accentColor: AppColors.dangerBright,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Chênh lệch ròng',
                    value: AdminFmt.vnd(report.net),
                    subtitle: report.net >= 0 ? 'Thặng dư' : 'Thâm hụt',
                    icon: Icons.balance_rounded,
                    accentColor:
                        report.net >= 0 ? AppColors.success : AppColors.danger,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Giao dịch thành công',
                    value: '${report.transactions}',
                    subtitle: '${report.from} → ${report.to}',
                    icon: Icons.verified_rounded,
                    accentColor: const Color(0xFF28559A),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AdminCashflowChart(
          series: report.series,
          title: 'Biểu đồ thu và chi theo tháng',
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 820;
            final expenseCard = _BreakdownCard(
              title: 'Top danh mục chi tiêu',
              emptyText: 'Chưa có chi tiêu trong kỳ này.',
              items: report.topExpenseCategories,
              totalAmount: report.expense,
              barColor: AppColors.dangerBright,
            );
            final incomeCard = _BreakdownCard(
              title: 'Top danh mục thu nhập',
              emptyText: 'Chưa có thu nhập trong kỳ này.',
              items: report.topIncomeCategories,
              totalAmount: report.income,
              barColor: AppColors.success,
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: expenseCard),
                  const SizedBox(width: 14),
                  Expanded(child: incomeCard),
                ],
              );
            }
            return Column(
              children: [
                expenseCard,
                const SizedBox(height: 12),
                incomeCard,
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Phân bố theo nguồn ghi nhận',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 12),
              if (report.sourceBreakdown.isEmpty)
                const Text(
                  'Chưa có dữ liệu nguồn giao dịch.',
                  style: TextStyle(color: AppColors.muted),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final s in report.sourceBreakdown)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AdminFmt.txSourceLabel(s.source),
                              style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${s.count} GD · ${AdminFmt.vnd(s.amount)}',
                              style: const TextStyle(
                                color: AppColors.slate,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.emptyText,
    required this.items,
    required this.totalAmount,
    required this.barColor,
  });

  final String title;
  final String emptyText;
  final List<AdminCategoryBreakdown> items;
  final double totalAmount;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                emptyText,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _BreakdownRow(
                item: items[i],
                totalAmount: totalAmount,
                barColor: barColor,
              ),
            ],
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.item,
    required this.totalAmount,
    required this.barColor,
  });

  final AdminCategoryBreakdown item;
  final double totalAmount;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final ratio = totalAmount > 0 ? (item.amount / totalAmount).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${item.categoryName} (${item.count})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${AdminFmt.vnd(item.amount)} · $percent%',
              style: const TextStyle(
                color: AppColors.slate,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.progressTrack,
            color: barColor,
          ),
        ),
      ],
    );
  }
}
