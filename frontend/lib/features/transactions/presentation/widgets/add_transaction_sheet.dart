import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../wallets/domain/entities/wallet.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../pages/category_picker_page.dart';

/// `UI-04.4 Thêm giao dịch.png` & `01 — Sửa giao dịch.png`:
/// Full-screen Add / Edit transaction page opened via `Navigator.push`.
class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({
    required this.repository,
    required this.categoryRepository,
    required this.walletRepository,
    this.existingTransaction,
    this.initialType = TransactionType.expense,
    this.initialWallet,
    super.key,
  });

  final TransactionRepository repository;
  final CategoryRepository categoryRepository;
  final WalletRepository walletRepository;
  final TransactionEntity? existingTransaction;
  final TransactionType initialType;
  final WalletEntity? initialWallet;

  bool get isEditing => existingTransaction != null;

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  static const List<TransactionType> _crudTypes = [
    TransactionType.income,
    TransactionType.expense,
  ];

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _selectedType;
  late DateTime _selectedDateTime;

  List<CategoryEntity> _allCategories = const [];
  List<WalletEntity> _wallets = const [];
  CategoryEntity? _selectedCategory;
  WalletEntity? _selectedWallet;

  bool _isLoadingOptions = true;
  bool _isSubmitting = false;
  String? _loadError;
  String? _amountError;
  String? _walletError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    final rawType = existing?.type ?? widget.initialType;
    _selectedType = rawType.supportsCrudForm ? rawType : TransactionType.expense;
    _selectedDateTime = existing?.transactionTime ?? DateTime.now();

    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? CurrencyFormatter.formatVnd(existing.amount, withSymbol: false)
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');

    if (existing != null && !existing.isEditable) {
      _isLoadingOptions = false;
    } else {
      _loadOptions();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoadingOptions = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<Object>([
        widget.categoryRepository.fetchCategories(),
        widget.walletRepository.fetchWallets(),
      ]);
      if (!mounted) return;

      final categories = results[0] as List<CategoryEntity>;
      final walletSummary = results[1] as WalletListSummary;
      final wallets = walletSummary.wallets;

      final existing = widget.existingTransaction;
      WalletEntity? selectedWallet = _selectedWallet;
      if (selectedWallet == null) {
        final targetWalletId = existing?.walletId ?? widget.initialWallet?.id;
        if (targetWalletId != null) {
          for (final w in wallets) {
            if (w.id == targetWalletId) {
              selectedWallet = w;
              break;
            }
          }
        }
        selectedWallet ??= widget.initialWallet ??
            (wallets.isNotEmpty ? wallets.first : null);
      }

      CategoryEntity? selectedCategory = _selectedCategory;
      if (selectedCategory == null) {
        final expectedCatType = _selectedType.expectedCategoryType;
        final matchingCategories = expectedCatType == null
            ? categories
            : categories.where((c) => c.type == expectedCatType).toList();
        if (existing?.categoryId != null) {
          for (final c in matchingCategories) {
            if (c.id == existing!.categoryId) {
              selectedCategory = c;
              break;
            }
          }
        }
        selectedCategory ??=
            matchingCategories.isNotEmpty ? matchingCategories.first : null;
      }

      setState(() {
        _allCategories = categories;
        _wallets = wallets;
        _selectedWallet = selectedWallet;
        _selectedCategory = selectedCategory;
        _isLoadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingOptions = false;
      });
    }
  }

  void _onTypeChanged(TransactionType nextType) {
    if (_isSubmitting || nextType == _selectedType) return;
    final expectedCatType = nextType.expectedCategoryType;
    CategoryEntity? nextCategory = _selectedCategory;
    if (expectedCatType != null &&
        (nextCategory == null || nextCategory.type != expectedCatType)) {
      final candidates = _allCategories
          .where((c) => c.type == expectedCatType)
          .toList();
      nextCategory = candidates.isNotEmpty ? candidates.first : null;
    }

    setState(() {
      _selectedType = nextType;
      _selectedCategory = nextCategory;
      _amountError = null;
    });
  }

  Future<void> _pickCategory() async {
    if (_isSubmitting) return;
    final initialCatType = _selectedType.expectedCategoryType ??
        CategoryType.expense;
    final parsedAmount = CurrencyFormatter.tryParseVnd(_amountController.text);

    final picked = await Navigator.of(context).push<CategoryEntity>(
      MaterialPageRoute<CategoryEntity>(
        builder: (_) => CategoryPickerPage(
          repository: widget.categoryRepository,
          initialType: initialCatType,
          initialSelectedCategoryId: _selectedCategory?.id,
          transactionTitle: _titleController.text.trim(),
          transactionAmount: parsedAmount,
        ),
      ),
    );

    if (!mounted) return;
    // Reload category list in case user created/edited categories from picker.
    try {
      final refreshed = await widget.categoryRepository.fetchCategories();
      if (mounted) {
        _allCategories = refreshed;
      }
    } catch (_) {}

    if (picked == null || !mounted) return;
    setState(() {
      _selectedCategory = picked;
      _selectedType = picked.type == CategoryType.income
          ? TransactionType.income
          : TransactionType.expense;
      _amountError = null;
    });
  }

  Future<void> _pickWallet() async {
    if (_isSubmitting) return;
    if (_wallets.isEmpty) {
      setState(() {
        _walletError = 'Bạn chưa có Ví nào. Hãy tạo Ví trước khi ghi giao dịch.';
      });
      return;
    }

    final picked = await showAppBottomSheet<WalletEntity>(
      context,
      title: 'Chọn Ví cá nhân',
      topRadius: AppRadii.panel,
      padding: const EdgeInsets.all(AppSpacing.page),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      flexibleChild: true,
      child: Builder(
        builder: (sheetContext) => ListView.separated(
          shrinkWrap: true,
          itemCount: _wallets.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: AppColors.border),
          itemBuilder: (_, index) {
            final wallet = _wallets[index];
            final isSelected = _selectedWallet?.id == wallet.id;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppCategoryIcon(
                icon: wallet.visualKind.icon,
                size: 40,
              ),
              title: Text(
                wallet.name,
                style: AppTypography.bodySemiBold,
              ),
              subtitle: Text(
                CurrencyFormatter.formatVnd(wallet.balance),
                style: AppTypography.caption,
              ),
              trailing: isSelected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF3699ED),
                    )
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(wallet),
            );
          },
        ),
      ),
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedWallet = picked;
        _walletError = null;
        _amountError = null;
      });
    }
  }

  Future<void> _pickDate() async {
    if (_isSubmitting) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDateTime.hour,
        _selectedDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    if (_isSubmitting) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        _selectedDateTime.year,
        _selectedDateTime.month,
        _selectedDateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  double _projectedBalanceForWallet(WalletEntity wallet) {
    final existing = widget.existingTransaction;
    if (existing == null || existing.walletId != wallet.id) {
      return wallet.balance;
    }
    return existing.type == TransactionType.expense
        ? wallet.balance + existing.amount
        : wallet.balance - existing.amount;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final parsedAmount = CurrencyFormatter.tryParseVnd(_amountController.text);
    String? amountError;
    if (parsedAmount == null || parsedAmount <= 0) {
      amountError = 'Vui lòng nhập số tiền lớn hơn 0';
    }

    String? walletError;
    final wallet = _selectedWallet;
    if (wallet == null) {
      walletError = 'Vui lòng chọn ví cho giao dịch';
    } else if (amountError == null &&
        _selectedType == TransactionType.expense &&
        _projectedBalanceForWallet(wallet) < parsedAmount!) {
      amountError = 'Số dư ví không đủ để thực hiện chi tiêu';
    }

    if (amountError != null || walletError != null) {
      setState(() {
        _amountError = amountError;
        _walletError = walletError;
      });
      return;
    }

    setState(() {
      _amountError = null;
      _walletError = null;
      _isSubmitting = true;
    });

    final title = _titleController.text.trim();
    final note = _noteController.text.trim();

    try {
      final saved = widget.isEditing
          ? await widget.repository.updateTransaction(
              transactionId: widget.existingTransaction!.id,
              transactionType: _selectedType,
              walletId: wallet!.id,
              categoryId: _selectedCategory?.id,
              amount: parsedAmount!,
              title: title,
              note: note,
              transactionTime: _selectedDateTime,
            )
          : await widget.repository.createTransaction(
              transactionType: _selectedType,
              walletId: wallet!.id,
              categoryId: _selectedCategory?.id,
              amount: parsedAmount!,
              title: title.isNotEmpty ? title : null,
              note: note.isNotEmpty ? note : null,
              transactionTime: _selectedDateTime,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing ? 'Đã lưu thay đổi' : 'Đã lưu giao dịch mới',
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
    final existing = widget.existingTransaction;
    if (existing != null && !existing.isEditable) {
      return AppPageScaffold(
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: const AppPageBar(title: 'Sửa giao dịch'),
            ),
            Expanded(
              child: AppStateView.error(
                title: 'Không thể chỉnh sửa giao dịch',
                subtitle:
                    'Chỉ hỗ trợ chỉnh sửa giao dịch Thu nhập hoặc Chi tiêu đang ở trạng thái thành công.',
                actionLabel: 'Quay lại',
                onAction: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      );
    }

    final isEditing = widget.isEditing;
    final dateText = AppDateTime.formatFullDate(_selectedDateTime);
    final timeText =
        '${_selectedDateTime.hour.toString().padLeft(2, '0')}:${_selectedDateTime.minute.toString().padLeft(2, '0')}';

    return AppPageScaffold(
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: isEditing
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppButton(
                    label: _isSubmitting ? 'Đang lưu...' : 'Lưu thay đổi',
                    onPressed: _isSubmitting || _isLoadingOptions ? null : _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Hủy',
                    variant: AppButtonVariant.secondary,
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              )
            : AppButton(
                label: _isSubmitting ? 'Đang lưu...' : 'Lưu giao dịch',
                onPressed: _isSubmitting || _isLoadingOptions ? null : _submit,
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
              title: isEditing ? 'Sửa giao dịch' : 'Thêm giao dịch',
            ),
          ),
          Expanded(
            child: _isLoadingOptions
                ? const AppStateView.loading()
                : (_loadError != null
                    ? AppStateView.error(
                        title: 'Không thể tải dữ liệu biểu mẫu',
                        subtitle: _loadError,
                        onAction: _loadOptions,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.xs,
                          AppSpacing.page,
                          AppSpacing.xl,
                        ),
                        children: [
                          AppSegmentedTabs(
                            labels: _crudTypes.map((e) => e.label).toList(),
                            selectedIndex:
                                _selectedType == TransactionType.income ? 0 : 1,
                            onChanged: (index) =>
                                _onTypeChanged(_crudTypes[index]),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text('Tên giao dịch', style: AppTypography.cardTitle),
                          const SizedBox(height: AppSpacing.xs),
                          AppTextField(
                            controller: _titleController,
                            hintText: 'Nhập tên giao dịch',
                            enabled: !_isSubmitting,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text('Số tiền', style: AppTypography.cardTitle),
                          const SizedBox(height: AppSpacing.xs),
                          AppTextField(
                            controller: _amountController,
                            hintText: '0 ₫',
                            suffixText: '₫',
                            errorText: _amountError,
                            enabled: !_isSubmitting,
                            keyboardType: TextInputType.number,
                            inputFormatters: [VndInputFormatter()],
                            onChanged: (_) {
                              if (_amountError != null) {
                                setState(() => _amountError = null);
                              }
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text('Danh mục', style: AppTypography.cardTitle),
                          const SizedBox(height: AppSpacing.xs),
                          _SelectorCard(
                            label: _selectedCategory?.name ?? 'Chọn danh mục',
                            isPlaceholder: _selectedCategory == null,
                            leading: _selectedCategory != null
                                ? AppCategoryIcon(
                                    icon: _selectedCategory!.icon,
                                    tone: _selectedCategory!.tone,
                                    size: 32,
                                  )
                                : null,
                            onTap: _pickCategory,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text('Ví cá nhân', style: AppTypography.cardTitle),
                          const SizedBox(height: AppSpacing.xs),
                          _SelectorCard(
                            label: _selectedWallet?.name ?? 'Chọn ví cá nhân',
                            subtitle: _selectedWallet != null
                                ? 'Số dư: ${CurrencyFormatter.formatVnd(_selectedWallet!.balance)}'
                                : null,
                            isPlaceholder: _selectedWallet == null,
                            errorText: _walletError,
                            onTap: _pickWallet,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Ngày', style: AppTypography.cardTitle),
                                    const SizedBox(height: AppSpacing.xs),
                                    AppCard(
                                      onTap: _pickDate,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.lg,
                                        vertical: 14,
                                      ),
                                      child: Text(
                                        dateText,
                                        style: AppTypography.body,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Giờ', style: AppTypography.cardTitle),
                                    const SizedBox(height: AppSpacing.xs),
                                    AppCard(
                                      onTap: _pickTime,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.lg,
                                        vertical: 14,
                                      ),
                                      child: Text(
                                        timeText,
                                        style: AppTypography.body,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text('Ghi chú', style: AppTypography.cardTitle),
                          const SizedBox(height: AppSpacing.xs),
                          AppTextField(
                            controller: _noteController,
                            hintText: 'Nhập ghi chú (không bắt buộc)',
                            enabled: !_isSubmitting,
                          ),
                        ],
                      )),
          ),
        ],
      ),
    );
  }
}

class _SelectorCard extends StatelessWidget {
  const _SelectorCard({
    required this.label,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.isPlaceholder = false,
    this.errorText,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final bool isPlaceholder;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        color: isPlaceholder
                            ? AppColors.placeholder
                            : AppColors.navy,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppTypography.captionSmall),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.slate,
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.captionSmall.copyWith(
              color: AppColors.danger,
            ),
          ),
        ],
      ],
    );
  }
}
