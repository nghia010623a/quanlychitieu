import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminOverviewSection extends StatelessWidget {
  const AdminOverviewSection({
    required this.overview,
    required this.onNavigateSection,
    required this.onInspectTransaction,
    super.key,
  });

  final AdminOverview overview;
  final ValueChanged<int> onNavigateSection;
  final ValueChanged<AdminTransactionItem> onInspectTransaction;

  @override
  Widget build(BuildContext context) {
    final netTotal = overview.totalIncome - overview.totalExpense;
    final netMonth = overview.thisMonthIncome - overview.thisMonthExpense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Tổng quan vận hành',
          subtitle: 'Theo dõi sức khỏe hệ thống, dòng tiền và hàng chờ xử lý.',
        ),
        const SizedBox(height: 16),

        // Pending withdrawals alert banner
        if (overview.pendingWithdrawals > 0) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF5E1), Color(0xFFFFEBD0)],
              ),
              borderRadius: AppRadii.cardBorder,
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppColors.warningText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${overview.pendingWithdrawals} yêu cầu rút quỹ chờ duyệt',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tổng giá trị chờ chuyển: ${AdminFmt.vnd(overview.pendingWithdrawalAmount)}',
                        style: const TextStyle(
                          color: AppColors.warningText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => onNavigateSection(3),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: AppColors.white,
                  ),
                  child: const Text('Xử lý ngay'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Responsive KPI Grid
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cols = width >= 980
                ? 4
                : width >= 600
                ? 2
                : 1;
            const spacing = 12.0;
            final cardWidth = (width - spacing * (cols - 1)) / cols;
            final cards = [
              AdminKpiCard(
                title: 'Người dùng hệ thống',
                value: '${overview.users}',
                subtitle:
                    '${overview.activeUsers} hoạt động · ${overview.lockedUsers + overview.disabledUsers} khóa/tắt',
                icon: Icons.people_alt_rounded,
                accentColor: const Color(0xFF28559A),
                onTap: () => onNavigateSection(1),
              ),
              AdminKpiCard(
                title: 'Tổng thu thành công',
                value: AdminFmt.vnd(overview.totalIncome),
                subtitle: 'Tháng này: ${AdminFmt.vnd(overview.thisMonthIncome)}',
                icon: Icons.south_west_rounded,
                accentColor: AppColors.success,
                onTap: () => onNavigateSection(6),
              ),
              AdminKpiCard(
                title: 'Tổng chi thành công',
                value: AdminFmt.vnd(overview.totalExpense),
                subtitle: 'Tháng này: ${AdminFmt.vnd(overview.thisMonthExpense)}',
                icon: Icons.north_east_rounded,
                accentColor: AppColors.dangerBright,
                onTap: () => onNavigateSection(6),
              ),
              AdminKpiCard(
                title: 'Giao dịch & Quỹ nhóm',
                value: '${overview.activeTransactions} / ${overview.transactions}',
                subtitle:
                    '${overview.activeGroups}/${overview.groups} quỹ nhóm hoạt động',
                icon: Icons.account_balance_rounded,
                accentColor: AppColors.warningText,
                onTap: () => onNavigateSection(4),
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final card in cards)
                  SizedBox(width: cardWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // Chart + User & Net Health Breakdown
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 860;
            final chart = AdminCashflowChart(
              series: overview.monthlySeries,
              title: 'Dòng tiền hệ thống 6 tháng gần nhất',
            );
            final sidePanel = Column(
              children: [
                _UserDistributionCard(
                  overview: overview,
                  onTapUsers: () => onNavigateSection(1),
                ),
                const SizedBox(height: 12),
                _NetCashflowSummaryCard(
                  netTotal: netTotal,
                  netMonth: netMonth,
                  categoriesCount: overview.categories,
                  onOpenCategories: () => onNavigateSection(5),
                ),
              ],
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: chart),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: sidePanel),
                ],
              );
            }
            return Column(
              children: [
                chart,
                const SizedBox(height: 12),
                sidePanel,
              ],
            );
          },
        ),
        const SizedBox(height: 16),

        // Recent transactions
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Giao dịch gần đây',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onNavigateSection(2),
                    child: const Text('Xem tất cả'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (overview.recentTransactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Chưa có giao dịch nào trong hệ thống.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                )
              else
                for (var i = 0; i < overview.recentTransactions.length; i++) ...[
                  if (i > 0) const Divider(height: 16, color: AppColors.border),
                  _RecentTxRow(
                    item: overview.recentTransactions[i],
                    onTap: () =>
                        onInspectTransaction(overview.recentTransactions[i]),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _UserDistributionCard extends StatelessWidget {
  const _UserDistributionCard({
    required this.overview,
    required this.onTapUsers,
  });

  final AdminOverview overview;
  final VoidCallback onTapUsers;

  @override
  Widget build(BuildContext context) {
    final total = overview.users <= 0 ? 1 : overview.users;
    final activeRatio = overview.activeUsers / total;
    final lockedRatio = overview.lockedUsers / total;
    final disabledRatio = overview.disabledUsers / total;

    return AppCard(
      onTap: onTapUsers,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Trạng thái tài khoản',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                    fontSize: 14.5,
                  ),
                ),
              ),
              AdminPillBadge(
                label: '${overview.adminUsers} Admin',
                color: const Color(0xFF28559A),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (overview.activeUsers > 0)
                    Expanded(
                      flex: (activeRatio * 1000).round().clamp(1, 1000),
                      child: Container(color: AppColors.success),
                    ),
                  if (overview.lockedUsers > 0)
                    Expanded(
                      flex: (lockedRatio * 1000).round().clamp(1, 1000),
                      child: Container(color: AppColors.warning),
                    ),
                  if (overview.disabledUsers > 0)
                    Expanded(
                      flex: (disabledRatio * 1000).round().clamp(1, 1000),
                      child: Container(color: AppColors.danger),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _StatusStat(
                color: AppColors.success,
                label: 'Hoạt động',
                count: overview.activeUsers,
              ),
              _StatusStat(
                color: AppColors.warning,
                label: 'Đã khóa',
                count: overview.lockedUsers,
              ),
              _StatusStat(
                color: AppColors.danger,
                label: 'Vô hiệu hóa',
                count: overview.disabledUsers,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusStat extends StatelessWidget {
  const _StatusStat({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label: $count',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.slate,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _NetCashflowSummaryCard extends StatelessWidget {
  const _NetCashflowSummaryCard({
    required this.netTotal,
    required this.netMonth,
    required this.categoriesCount,
    required this.onOpenCategories,
  });

  final double netTotal;
  final double netMonth;
  final int categoriesCount;
  final VoidCallback onOpenCategories;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Chênh lệch thu chi ròng',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            AdminFmt.vnd(netTotal),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: netTotal >= 0 ? AppColors.success : AppColors.danger,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tháng này: ${netMonth >= 0 ? '+' : ''}${AdminFmt.vnd(netMonth)}',
            style: const TextStyle(
              color: AppColors.slate,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Divider(height: 22, color: AppColors.border),
          InkWell(
            onTap: onOpenCategories,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                const Icon(
                  Icons.category_outlined,
                  size: 18,
                  color: Color(0xFF28559A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$categoriesCount danh mục đang cấu hình',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.slate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTxRow extends StatelessWidget {
  const _RecentTxRow({required this.item, required this.onTap});

  final AdminTransactionItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AdminFmt.txTypeColor(item.type);
    final isPositive = item.type == 'INCOME' || item.type == 'DEPOSIT';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(AdminFmt.txTypeIcon(item.type), size: 19, color: color),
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
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${item.owner} · ${item.category} · ${AdminFmt.dateTime(item.time)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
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
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 3),
                AdminPillBadge(
                  label: AdminFmt.txStatusLabel(item.status),
                  color: AdminFmt.txStatusColor(item.status),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
