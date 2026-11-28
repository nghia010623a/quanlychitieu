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
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../widgets/wallet_widgets.dart';

enum WalletFormResult { created, updated, deleted }

/// `UI-02.3 Tạo Ví` & `UI-02.4 Sửa Ví` (including `UI-02.5 Xác nhận xóa Ví`).
class WalletFormPage extends StatefulWidget {
  const WalletFormPage({
    required this.repository,
    this.existingWallet,
    super.key,
  });

  final WalletRepository repository;
  final WalletEntity? existingWallet;

  bool get isEditing => existingWallet != null;

  @override
  State<WalletFormPage> createState() => _WalletFormPageState();
}

class _WalletFormPageState extends State<WalletFormPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _initialBalanceController;

  late WalletVisualKind _selectedKind;
  String? _nameError;
  String? _balanceError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingWallet;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _initialBalanceController = TextEditingController();
    _selectedKind = existing?.visualKind ?? WalletVisualKind.cash;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    String? nameError;
    if (name.isEmpty) {
      nameError = 'Vui lòng nhập tên Ví';
    } else if (name.length > 50) {
      nameError = 'Tên Ví tối đa 50 ký tự';
    }

    String? balanceError;
    double initialBalance = 0;
    if (!widget.isEditing) {
      final rawBalance = _initialBalanceController.text.trim();
      if (rawBalance.isNotEmpty) {
        final parsed = CurrencyFormatter.tryParseVnd(rawBalance);
        if (parsed == null || parsed < 0) {
          balanceError = 'Số dư ban đầu phải lớn hơn hoặc bằng 0';
        } else {
          initialBalance = parsed;
        }
      }
    }

    if (nameError != null || balanceError != null) {
      setState(() {
        _nameError = nameError;
        _balanceError = balanceError;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _balanceError = null;
      _isSubmitting = true;
    });

    try {
      if (widget.isEditing) {
        await widget.repository.updateWallet(
          walletId: widget.existingWallet!.id,
          walletName: name,
          visualKind: _selectedKind,
          description: _descriptionController.text.trim(),
        );
      } else {
        await widget.repository.createWallet(
          walletName: name,
          initialBalance: initialBalance,
          visualKind: _selectedKind,
          description: _descriptionController.text.trim(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing ? 'Đã lưu thay đổi Ví' : 'Đã tạo Ví mới',
          ),
        ),
      );
      Navigator.of(context).pop(
        widget.isEditing ? WalletFormResult.updated : WalletFormResult.created,
      );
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

  Future<void> _confirmDelete() async {
    final wallet = widget.existingWallet;
    if (wallet == null || _isSubmitting) return;

    final confirmed = await showDeleteWalletDialog(
      context,
      walletName: wallet.name,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.repository.deleteWallet(wallet.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa Ví thành công')),
      );
      Navigator.of(context).pop(WalletFormResult.deleted);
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

    return AppPageScaffold(
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Hủy',
                variant: AppButtonVariant.secondary,
                onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 2,
              child: AppButton(
                label: _isSubmitting
                    ? 'Đang lưu...'
                    : (isEditing ? 'Lưu thay đổi' : 'Tạo Ví'),
                onPressed: _isSubmitting ? null : _submit,
              ),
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
            child: AppPageBar(title: isEditing ? 'Sửa Ví' : 'Tạo Ví'),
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
                Text('Tên Ví *', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _nameController,
                  hintText: 'Nhập tên Ví',
                  errorText: _nameError,
                  enabled: !_isSubmitting,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_nameError != null) {
                      setState(() => _nameError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Bắt buộc • Tối đa 50 ký tự',
                  style: AppTypography.captionSmall,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Loại Ví', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                AppSegmentedTabs(
                  labels: WalletVisualKind.values.map((e) => e.label).toList(),
                  selectedIndex: _selectedKind.index,
                  onChanged: (index) {
                    if (_isSubmitting) return;
                    setState(() {
                      _selectedKind = WalletVisualKind.values[index];
                    });
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Biểu tượng', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    AppCategoryIcon(
                      icon: _selectedKind.icon,
                      size: 40,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      'Ví cá nhân',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Mô tả (không bắt buộc)',
                  style: AppTypography.cardTitle,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _descriptionController,
                  hintText: 'Khoản dự phòng cá nhân',
                  enabled: !_isSubmitting,
                ),
                const SizedBox(height: AppSpacing.xl),
                if (isEditing) ...[
                  Text('Số dư hiện tại', style: AppTypography.cardTitle),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      CurrencyFormatter.formatVnd(
                        widget.existingWallet!.balance,
                      ),
                      style: AppTypography.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Không sửa trực tiếp số dư. Hãy thêm giao dịch.',
                    style: AppTypography.captionSmall,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton(
                    label: 'Xóa Ví',
                    variant: AppButtonVariant.danger,
                    onPressed: _isSubmitting ? null : _confirmDelete,
                  ),
                ] else ...[
                  Text(
                    'Số dư ban đầu (VND)',
                    style: AppTypography.cardTitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextField(
                    controller: _initialBalanceController,
                    hintText: '0 ₫',
                    suffixText: '₫',
                    errorText: _balanceError,
                    enabled: !_isSubmitting,
                    keyboardType: TextInputType.number,
                    inputFormatters: [VndInputFormatter()],
                    onChanged: (_) {
                      if (_balanceError != null) {
                        setState(() => _balanceError = null);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Chỉ nhập số ≥ 0. Bỏ trống được tính là 0 ₫.',
                    style: AppTypography.captionSmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
