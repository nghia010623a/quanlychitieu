import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import 'category_manage_page.dart';

/// `02 — Chọn danh mục · Chi tiêu.png` & `03 — Chọn danh mục · Thu nhập.png`.
class CategoryPickerPage extends StatefulWidget {
  const CategoryPickerPage({
    required this.repository,
    this.initialType = CategoryType.expense,
    this.initialSelectedCategoryId,
    this.transactionTitle,
    this.transactionAmount,
    super.key,
  });

  final CategoryRepository repository;
  final CategoryType initialType;
  final int? initialSelectedCategoryId;
  final String? transactionTitle;
  final double? transactionAmount;

  @override
  State<CategoryPickerPage> createState() => _CategoryPickerPageState();
}

class _CategoryPickerPageState extends State<CategoryPickerPage> {
  late CategoryType _selectedType;
  List<CategoryEntity> _categories = const [];
  CategoryEntity? _selectedCategory;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _loadCategories();
  }

  Future<void> _loadCategories({int? preferredId}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchCategories(
        type: _selectedType,
      );
      if (!mounted) return;
      final targetId = preferredId ??
          _selectedCategory?.id ??
          widget.initialSelectedCategoryId;
      CategoryEntity? nextSelected;
      if (targetId != null) {
        for (final item in result) {
          if (item.id == targetId) {
            nextSelected = item;
            break;
          }
        }
      }
      nextSelected ??= result.isNotEmpty ? result.first : null;

      setState(() {
        _categories = result;
        _selectedCategory = nextSelected;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _openCategoryManage() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CategoryManagePage(
          repository: widget.repository,
          initialType: _selectedType,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _loadCategories();
    }
  }

  String _buildBannerSubtitle(CategoryEntity category) {
    final cleanTitle = widget.transactionTitle?.trim() ?? '';
    final amount = widget.transactionAmount;
    if (cleanTitle.isNotEmpty && amount != null && amount > 0) {
      return '$cleanTitle · ${CurrencyFormatter.formatVnd(amount)}';
    }
    if (cleanTitle.isNotEmpty) {
      return cleanTitle;
    }
    if (amount != null && amount > 0) {
      return CurrencyFormatter.formatVnd(amount);
    }
    return category.type == CategoryType.income
        ? 'Áp dụng cho giao dịch thu nhập'
        : 'Áp dụng cho giao dịch chi tiêu';
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: AppButton(
          label: 'Xác nhận',
          onPressed: _selectedCategory != null
              ? () => Navigator.of(context).pop(_selectedCategory)
              : null,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: const AppPageBar(title: 'Chọn danh mục'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: AppSegmentedTabs(
              labels: CategoryType.values.map((e) => e.label).toList(),
              selectedIndex: _selectedType.index,
              onChanged: (index) {
                final next = CategoryType.values[index];
                if (next == _selectedType) return;
                setState(() {
                  _selectedType = next;
                  _selectedCategory = null;
                });
                _loadCategories();
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const AppStateView.loading();
    }

    if (_errorMessage != null) {
      return AppStateView.error(
        title: 'Không thể tải danh mục',
        subtitle: _errorMessage,
        onAction: _loadCategories,
      );
    }

    if (_categories.isEmpty) {
      return AppStateView.empty(
        title: 'Chưa có danh mục nào',
        subtitle: 'Hãy thêm danh mục trong mục Quản lý danh mục.',
        icon: Icons.category_outlined,
        actionLabel: 'Quản lý danh mục',
        onAction: _openCategoryManage,
      );
    }

    final heading = _selectedType == CategoryType.income
        ? 'Chọn nguồn thu nhập của bạn'
        : 'Chọn danh mục cho khoản chi';
    final selected = _selectedCategory;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        Text(heading, style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.98,
          ),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final item = _categories[index];
            final isSelected = selected?.id == item.id;
            return _CategoryGridTile(
              category: item,
              selected: isSelected,
              onTap: () => setState(() => _selectedCategory = item),
            );
          },
        ),
        if (selected != null) ...[
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                AppCategoryIcon(
                  icon: selected.icon,
                  tone: selected.tone,
                  size: 42,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đã chọn: ${selected.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySemiBold,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _buildBannerSubtitle(selected),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        InkWell(
          onTap: _openCategoryManage,
          borderRadius: AppRadii.iconBorder,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(
              'Bạn có thể quản lý và thêm danh mục trong mục Danh mục.',
              style: AppTypography.caption.copyWith(
                color: const Color(0xFF3699ED),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryGridTile extends StatelessWidget {
  const _CategoryGridTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryEntity category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: AppRadii.cardBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.cardBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.cardBorder,
            border: Border.all(
              color: selected ? const Color(0xFF3699ED) : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
            boxShadow: AppShadows.card,
          ),
          child: Stack(
            children: [
              if (selected)
                const Positioned(
                  top: 0,
                  right: 2,
                  child: Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.navy,
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppCategoryIcon(
                      icon: category.icon,
                      tone: category.tone,
                      size: 40,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
