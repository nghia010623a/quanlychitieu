import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminCategoriesSection extends StatefulWidget {
  const AdminCategoriesSection({
    required this.categories,
    required this.onCreate,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final List<AdminCategoryItem> categories;
  final VoidCallback onCreate;
  final ValueChanged<AdminCategoryItem> onEdit;
  final ValueChanged<AdminCategoryItem> onDelete;

  @override
  State<AdminCategoriesSection> createState() => _AdminCategoriesSectionState();
}

class _AdminCategoriesSectionState extends State<AdminCategoriesSection> {
  final _searchController = TextEditingController();
  String _typeFilter = 'ALL';
  String _scopeFilter = 'ALL';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.categories.where((c) {
      if (_typeFilter != 'ALL' && c.type != _typeFilter) return false;
      if (_scopeFilter == 'SYSTEM' && !c.isDefault) return false;
      if (_scopeFilter == 'USER' && c.isDefault) return false;
      if (query.isNotEmpty &&
          !c.name.toLowerCase().contains(query) &&
          !c.owner.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList(growable: false);

    final systemCount = widget.categories.where((c) => c.isDefault).length;
    final expenseCount =
        widget.categories.where((c) => c.type == 'EXPENSE').length;
    final incomeCount =
        widget.categories.where((c) => c.type == 'INCOME').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminSectionHeader(
          title: 'Quản lý danh mục',
          subtitle:
              'Quản lý danh mục mặc định dùng chung cho toàn ứng dụng và danh mục người dùng tạo.',
          trailing: FilledButton.icon(
            onPressed: widget.onCreate,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Thêm danh mục'),
          ),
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
                    title: 'Tổng danh mục',
                    value: '${widget.categories.length}',
                    subtitle: '$systemCount mặc định hệ thống',
                    icon: Icons.category_rounded,
                    accentColor: const Color(0xFF28559A),
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Danh mục chi tiêu',
                    value: '$expenseCount',
                    icon: Icons.north_east_rounded,
                    accentColor: AppColors.dangerBright,
                  ),
                ),
                SizedBox(
                  width: w,
                  child: AdminKpiCard(
                    title: 'Danh mục thu nhập',
                    value: '$incomeCount',
                    icon: Icons.south_west_rounded,
                    accentColor: AppColors.success,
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
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Tìm tên danh mục hoặc người tạo',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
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
                runSpacing: 8,
                children: [
                  for (final entry in const [
                    ('ALL', 'Tất cả loại'),
                    ('EXPENSE', 'Chi tiêu'),
                    ('INCOME', 'Thu nhập'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: _typeFilter == entry.$1,
                      onSelected: (_) => setState(() => _typeFilter = entry.$1),
                      selectedColor: AppColors.primarySurface,
                    ),
                  for (final entry in const [
                    ('ALL', 'Tất cả nguồn'),
                    ('SYSTEM', 'Hệ thống'),
                    ('USER', 'Người dùng'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: _scopeFilter == entry.$1,
                      onSelected: (_) => setState(() => _scopeFilter = entry.$1),
                      selectedColor: AppColors.primarySurface,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const SizedBox(
            height: 220,
            child: AppStateView.empty(
              title: 'Không có danh mục phù hợp',
              subtitle: 'Thử thay đổi bộ lọc hoặc tạo danh mục mặc định mới.',
              icon: Icons.category_outlined,
            ),
          )
        else
          for (final item in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CategoryCard(
                item: item,
                onEdit: () => widget.onEdit(item),
                onDelete: () => widget.onDelete(item),
              ),
            ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final AdminCategoryItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isExpense = item.type == 'EXPENSE';
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AppCategoryIcon(
            icon: isExpense
                ? Icons.shopping_bag_outlined
                : Icons.account_balance_wallet_outlined,
            tone: isExpense ? AppCategoryTone.shopping : AppCategoryTone.food,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdminPillBadge(
                      label: isExpense ? 'Chi tiêu' : 'Thu nhập',
                      color: isExpense ? AppColors.danger : AppColors.success,
                    ),
                    AdminPillBadge(
                      label: item.isDefault ? 'Mặc định hệ thống' : item.owner,
                      color: item.isDefault
                          ? const Color(0xFF28559A)
                          : AppColors.slate,
                    ),
                    Text(
                      '${item.usageCount} giao dịch',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Chỉnh sửa',
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF28559A)),
            onPressed: onEdit,
          ),
          if (!item.isDefault)
            IconButton(
              tooltip: 'Xóa danh mục',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
