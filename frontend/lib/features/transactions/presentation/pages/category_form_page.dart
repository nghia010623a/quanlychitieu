import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';

/// `05 — Thêm danh mục.png` & `06 — Chỉnh sửa danh mục.png`.
class CategoryFormPage extends StatefulWidget {
  const CategoryFormPage({
    required this.repository,
    this.existingCategory,
    this.initialType = CategoryType.expense,
    super.key,
  });

  final CategoryRepository repository;
  final CategoryEntity? existingCategory;
  final CategoryType initialType;

  bool get isEditing => existingCategory != null;

  @override
  State<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<CategoryFormPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  late CategoryType _selectedType;
  late CategoryVisualPreset _selectedVisual;
  String? _nameError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCategory;
    _selectedType = existing?.type ?? widget.initialType;
    _selectedVisual =
        existing?.resolvedVisual ?? CategoryVisualPreset.food;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Vui lòng nhập tên danh mục');
      return;
    }
    if (name.length > 100) {
      setState(() => _nameError = 'Tên danh mục tối đa 100 ký tự');
      return;
    }

    setState(() {
      _nameError = null;
      _isSubmitting = true;
    });

    try {
      final saved = widget.isEditing
          ? await widget.repository.updateCategory(
              categoryId: widget.existingCategory!.id,
              categoryName: name,
              categoryType: _selectedType,
              visualPreset: _selectedVisual,
              description: _descriptionController.text.trim(),
            )
          : await widget.repository.createCategory(
              categoryName: name,
              categoryType: _selectedType,
              visualPreset: _selectedVisual,
              description: _descriptionController.text.trim(),
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing ? 'Đã lưu danh mục' : 'Đã thêm danh mục mới',
          ),
        ),
      );
      Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;
    final previewName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : (isEditing ? widget.existingCategory!.name : 'Tên danh mục');
    final previewSubtitle = _selectedType == CategoryType.expense
        ? 'Danh mục chi tiêu'
        : 'Danh mục thu nhập';

    return AppPageScaffold(
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton(
              label: _isSubmitting
                  ? 'Đang lưu...'
                  : (isEditing ? 'Lưu thay đổi' : 'Thêm danh mục'),
              onPressed: _isSubmitting ? null : _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Hủy',
              variant: AppButtonVariant.secondary,
              onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            ),
          ],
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
              title: isEditing ? 'Chỉnh sửa danh mục' : 'Thêm danh mục',
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              children: [
                Text('Loại danh mục', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                AppSegmentedTabs(
                  labels: CategoryType.values.map((e) => e.label).toList(),
                  selectedIndex: _selectedType.index,
                  onChanged: (index) {
                    if (_isSubmitting) return;
                    setState(() {
                      _selectedType = CategoryType.values[index];
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Tên danh mục', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _nameController,
                  hintText: 'Nhập tên danh mục',
                  errorText: _nameError,
                  enabled: !_isSubmitting,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    setState(() {
                      if (_nameError != null) _nameError = null;
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      AppCategoryIcon(
                        icon: _selectedVisual.icon,
                        tone: _selectedVisual.tone,
                        size: 40,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              previewName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySemiBold,
                            ),
                            Text(
                              previewSubtitle,
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Biểu tượng', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: CategoryVisualPreset.selectablePresets.map((preset) {
                    final selected = preset == _selectedVisual;
                    return InkWell(
                      onTap: _isSubmitting
                          ? null
                          : () => setState(() => _selectedVisual = preset),
                      borderRadius: AppRadii.cardBorder,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: AppRadii.cardBorder,
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF3699ED)
                                : AppColors.border,
                            width: selected ? 1.8 : 1,
                          ),
                          boxShadow: AppShadows.control,
                        ),
                        alignment: Alignment.center,
                        child: AppCategoryIcon(
                          icon: preset.icon,
                          tone: preset.tone,
                          size: 38,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Mô tả', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _descriptionController,
                  hintText: 'Mô tả ngắn (không bắt buộc)',
                  enabled: !_isSubmitting,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  isEditing
                      ? 'Thay đổi được cập nhật cho các giao dịch đang sử dụng danh mục này.'
                      : 'Danh mục mới sẽ xuất hiện khi bạn thêm hoặc chỉnh sửa giao dịch.',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
