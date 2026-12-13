import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminGroupsSection extends StatelessWidget {
  const AdminGroupsSection({
    required this.groups,
    required this.searchController,
    required this.statusFilter,
    required this.onSearch,
    required this.onStatusFilterChanged,
    required this.onToggleStatus,
    super.key,
  });

  final List<AdminGroupItem> groups;
  final TextEditingController searchController;
  final String statusFilter;
  final VoidCallback onSearch;
  final ValueChanged<String> onStatusFilterChanged;
  final ValueChanged<AdminGroupItem> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final activeCount = groups.where((g) => g.status == 'ACTIVE').length;
    final totalBalance = groups.fold<double>(0, (sum, g) => sum + g.balance);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Quản lý quỹ nhóm',
          subtitle:
              'Giám sát số dư quỹ chung, trưởng nhóm, số thành viên và trạng thái hoạt động.',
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
                    title: 'Tổng số quỹ nhóm',
                    value: '${groups.length}',
                    icon: Icons.groups_rounded,
                    accentColor: const Color(0xFF28559A),
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Quỹ đang hoạt động',
                    value: '$activeCount',
                    icon: Icons.check_circle_outline_rounded,
                    accentColor: AppColors.success,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Tổng số dư quỹ',
                    value: AdminFmt.vnd(totalBalance),
                    icon: Icons.savings_outlined,
                    accentColor: AppColors.warningText,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => onSearch(),
                decoration: InputDecoration(
                  hintText: 'Tìm theo tên quỹ, mục đích hoặc trưởng nhóm',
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
              Wrap(
                spacing: 8,
                children: [
                  for (final st in const ['ALL', 'ACTIVE', 'CLOSED'])
                    ChoiceChip(
                      label: Text(AdminFmt.groupStatusLabel(st)),
                      selected: statusFilter == st,
                      onSelected: (_) => onStatusFilterChanged(st),
                      selectedColor: AppColors.primarySurface,
                      labelStyle: TextStyle(
                        color: statusFilter == st ? AppColors.navy : AppColors.slate,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide(
                        color: statusFilter == st ? AppColors.primary : AppColors.border,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (groups.isEmpty)
          const SizedBox(
            height: 240,
            child: AppStateView.empty(
              title: 'Chưa có quỹ nhóm phù hợp',
              subtitle: 'Thử thay đổi từ khóa hoặc bộ lọc trạng thái.',
              icon: Icons.groups_outlined,
            ),
          )
        else
          for (final g in groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GroupCard(
                group: g,
                onToggleStatus: () => onToggleStatus(g),
              ),
            ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.onToggleStatus});

  final AdminGroupItem group;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final isActive = group.status == 'ACTIVE';
    return AppCard(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Color(0xFF28559A),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        group.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AdminPillBadge(
                      label: AdminFmt.groupStatusLabel(group.status),
                      color: AdminFmt.groupStatusColor(group.status),
                    ),
                  ],
                ),
                if (group.purpose.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    group.purpose,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.slate, fontSize: 12.5),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Text(
                      'Trưởng nhóm: @${group.ownerNickname}',
                      style: const TextStyle(
                        color: AppColors.slate,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${group.memberCount} thành viên',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    if (group.createdAt != null)
                      Text(
                        'Tạo: ${AdminFmt.date(group.createdAt)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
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
                AdminFmt.vnd(group.balance),
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: onToggleStatus,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor:
                      isActive ? AppColors.danger : AppColors.success,
                  side: BorderSide(
                    color: (isActive ? AppColors.danger : AppColors.success)
                        .withValues(alpha: 0.4),
                  ),
                ),
                child: Text(isActive ? 'Đóng quỹ' : 'Mở lại quỹ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
