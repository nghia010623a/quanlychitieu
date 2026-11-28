import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';
import '../widgets/category_dialogs.dart';
import 'category_form_page.dart';

/// `04 — Quản lý danh mục.png`: List income/expense categories, create, edit,
/// and delete user-owned categories (reassigned to "Khác" on Backend).
class CategoryManagePage extends StatefulWidget {
  const CategoryManagePage({
    required this.repository,
    this.initialType = CategoryType.expense,
    this.showBackButton = true,
    super.key,
  });

  final CategoryRepository repository;
  final CategoryType initialType;
  final bool showBackButton;

  @override
  State<CategoryManagePage> createState() => _CategoryManagePageState();
}

class _CategoryManagePageState extends State<CategoryManagePage> {
  late CategoryType _selectedType;
  List<CategoryEntity> _categories = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;
  int? _deletingCategoryId;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchCategories(
        type: _selectedType,
      );
      if (!mounted) return;
      setState(() {
        _categories = result;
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

  Future<void> _openCreateCategory() async {
    final created = await Navigator.of(context).push<CategoryEntity>(
      MaterialPageRoute<CategoryEntity>(
        builder: (_) => CategoryFormPage(
          repository: widget.repository,
          initialType: _selectedType,
        ),
      ),
    );
    if (created != null && mounted) {
      _hasChanges = true;
      if (created.type != _selectedType) {
        _selectedType = created.type;
      }
      await _loadCategories();
    }
  }

  Future<void> _openEditCategory(CategoryEntity category) async {
    if (!category.editable) return;

    final updated = await Navigator.of(context).push<CategoryEntity>(
      MaterialPageRoute<CategoryEntity>(
        builder: (_) => CategoryFormPage(
          repository: widget.repository,
          existingCategory: category,
        ),
      ),
    );
    if (updated != null && mounted) {
      _hasChanges = true;
      if (updated.type != _selectedType) {
        _selectedType = updated.type;
      }
      await _loadCategories();
    }
  }

  String _resolveFallbackName() {
    for (final item in _categories) {
      if (item.isDefault && item.name.toLowerCase().contains('khác')) {
        return item.name;
      }
    }
    return 'Khác';
  }

  Future<void> _confirmDeleteCategory(CategoryEntity category) async {
    if (!category.editable || _deletingCategoryId != null) return;

    final confirmed = await showDeleteCategoryDialog(
      context,
      categoryName: category.name,
      fallbackName: _resolveFallbackName(),
    );
    if (!confirmed || !mounted) return;

    setState(() => _deletingCategoryId = category.id);
    try {
      await widget.repository.deleteCategory(category.id);
      if (!mounted) return;
      _hasChanges = true;
      setState(() => _deletingCategoryId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã xóa danh mục “${category.name}”',
          ),
        ),
      );
      await _loadCategories();
    } catch (e) {
      if (!mounted) return;
      setState(() => _deletingCategoryId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasChanges);
      },
      child: AppPageScaffold(
        bottomBar: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: AppButton(
            label: '+ Thêm danh mục',
            onPressed: _openCreateCategory,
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
              child: AppPageBar(
                title: 'Quản lý danh mục',
                showBack: widget.showBackButton,
                onBack: () => Navigator.of(context).pop(_hasChanges),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: AppSegmentedTabs(
                labels: CategoryType.values.map((e) => e.label).toList(),
                selectedIndex: _selectedType.index,
                onChanged: (index) {
                  final next = CategoryType.values[index];
                  if (next == _selectedType) return;
                  setState(() => _selectedType = next);
                  _loadCategories();
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(child: _buildBody()),
          ],
        ),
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
        subtitle: 'Thêm danh mục mới để phân loại giao dịch của bạn.',
        icon: Icons.category_outlined,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadCategories,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          Text(
            '${_selectedType.label} · ${_categories.length} danh mục',
            style: AppTypography.cardTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < _categories.length; i++) ...[
                  _CategoryListRow(
                    category: _categories[i],
                    isDeleting: _deletingCategoryId == _categories[i].id,
                    onEdit: () => _openEditCategory(_categories[i]),
                    onDelete: () => _confirmDeleteCategory(_categories[i]),
                  ),
                  if (i < _categories.length - 1)
                    const Divider(height: 1, color: AppColors.border),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryListRow extends StatelessWidget {
  const _CategoryListRow({
    required this.category,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final CategoryEntity category;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          AppCategoryIcon(
            icon: category.icon,
            tone: category.tone,
            size: 40,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySemiBold,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (category.editable) ...[
            AppSmallButton(
              label: 'Sửa',
              variant: AppSmallButtonVariant.secondary,
              onPressed: isDeleting ? null : onEdit,
            ),
            const SizedBox(width: AppSpacing.xs),
            AppSmallButton(
              label: isDeleting ? '...' : 'Xóa',
              variant: AppSmallButtonVariant.danger,
              onPressed: isDeleting ? null : onDelete,
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.progressTrack,
                borderRadius: AppRadii.pillBorder,
              ),
              child: Text(
                'Mặc định',
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.slate,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
