import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../wallets/domain/entities/wallet.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/category_repository.dart';

/// `UI-04.2 Bộ lọc giao dịch.png`: Filter by transaction type, category,
/// wallet, date range, and amount range.
class TransactionFilterPage extends StatefulWidget {
  const TransactionFilterPage({
    required this.categoryRepository,
    required this.walletRepository,
    this.initialFilter = const TransactionFilterParams(),
    super.key,
  });

  final CategoryRepository categoryRepository;
  final WalletRepository walletRepository;
  final TransactionFilterParams initialFilter;

  @override
  State<TransactionFilterPage> createState() => _TransactionFilterPageState();
}

class _TransactionFilterPageState extends State<TransactionFilterPage> {
  late TransactionType? _selectedType;
  late int? _selectedCategoryId;
  late int? _selectedWalletId;
  late DateTime? _startDate;
  late DateTime? _endDate;
  late final TextEditingController _minAmountController;
  late final TextEditingController _maxAmountController;

  List<CategoryEntity> _categories = const [];
  List<WalletEntity> _wallets = const [];
  bool _isLoadingOptions = true;
  String? _validationError;

  static const List<TransactionType> _extraTypes = [
    TransactionType.deposit,
    TransactionType.withdraw,
    TransactionType.transfer,
    TransactionType.groupContribution,
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilter;
    _selectedType = initial.type;
    _selectedCategoryId = initial.categoryId;
    _selectedWalletId = initial.walletId;
    _startDate = initial.startDate;
    _endDate = initial.endDate;
    _minAmountController = TextEditingController(
      text: initial.minAmount != null
          ? CurrencyFormatter.formatVnd(initial.minAmount!, withSymbol: false)
          : '',
    );
    _maxAmountController = TextEditingController(
      text: initial.maxAmount != null
          ? CurrencyFormatter.formatVnd(initial.maxAmount!, withSymbol: false)
          : '',
    );
    _loadFilterOptions();
  }

  @override
  void dispose() {
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    try {
      final results = await Future.wait<Object>([
        widget.categoryRepository.fetchCategories(),
        widget.walletRepository.fetchWallets(),
      ]);
      if (!mounted) return;
      final cats = results[0] as List<CategoryEntity>;
      final walletSummary = results[1] as WalletListSummary;
      setState(() {
        _categories = cats;
        _wallets = walletSummary.wallets;
        _isLoadingOptions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingOptions = false);
    }
  }

  List<CategoryEntity> get _visibleCategories {
    final expected = _selectedType?.expectedCategoryType;
    if (expected == null) return _categories;
    return _categories.where((c) => c.type == expected).toList();
  }

  int get _mainSegmentIndex {
    if (_selectedType == TransactionType.income) return 1;
    if (_selectedType == TransactionType.expense) return 2;
    return 0;
  }

  void _onSelectType(TransactionType? type) {
    setState(() {
      _selectedType = type;
      if (_selectedCategoryId != null && type?.expectedCategoryType != null) {
        final stillValid = _categories.any(
          (c) => c.id == _selectedCategoryId && c.type == type!.expectedCategoryType,
        );
        if (!stillValid) {
          _selectedCategoryId = null;
        }
      }
    });
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = (isStart ? _startDate : _endDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _validationError = null;
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedType = null;
      _selectedCategoryId = null;
      _selectedWalletId = null;
      _startDate = null;
      _endDate = null;
      _minAmountController.clear();
      _maxAmountController.clear();
      _validationError = null;
    });
  }

  void _applyFilters() {
    final minAmount = _minAmountController.text.trim().isNotEmpty
        ? CurrencyFormatter.tryParseVnd(_minAmountController.text)
        : null;
    final maxAmount = _maxAmountController.text.trim().isNotEmpty
        ? CurrencyFormatter.tryParseVnd(_maxAmountController.text)
        : null;

    if (_startDate != null &&
        _endDate != null &&
        _startDate!.isAfter(_endDate!)) {
      setState(() {
        _validationError = 'Ngày bắt đầu không được lớn hơn ngày kết thúc';
      });
      return;
    }
    if (minAmount != null && maxAmount != null && minAmount > maxAmount) {
      setState(() {
        _validationError = 'Số tiền tối thiểu không được lớn hơn số tiền tối đa';
      });
      return;
    }

    Navigator.of(context).pop(
      TransactionFilterParams(
        type: _selectedType,
        categoryId: _selectedCategoryId,
        walletId: _selectedWalletId,
        startDate: _startDate,
        endDate: _endDate,
        minAmount: minAmount,
        maxAmount: maxAmount,
        keyword: widget.initialFilter.keyword,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _visibleCategories;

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
              label: 'Đặt lại',
              variant: AppButtonVariant.secondary,
              onPressed: _resetFilters,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Áp dụng bộ lọc',
              onPressed: _applyFilters,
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
            child: const AppPageBar(title: 'Bộ lọc giao dịch'),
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
                Text('Loại giao dịch', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                AppSegmentedTabs(
                  labels: const ['Tất cả', 'Thu nhập', 'Chi tiêu'],
                  selectedIndex: _mainSegmentIndex,
                  onChanged: (index) {
                    if (index == 0) _onSelectType(null);
                    if (index == 1) _onSelectType(TransactionType.income);
                    if (index == 2) _onSelectType(TransactionType.expense);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: _extraTypes.map((type) {
                    final selected = _selectedType == type;
                    return AppChoiceChip(
                      label: type.label,
                      selected: selected,
                      onTap: () => _onSelectType(selected ? null : type),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Danh mục', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                if (_isLoadingOptions)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: LinearProgressIndicator(color: AppColors.primary),
                  )
                else
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      AppChoiceChip(
                        label: 'Tất cả',
                        selected: _selectedCategoryId == null,
                        onTap: () => setState(() => _selectedCategoryId = null),
                      ),
                      ...categories.map(
                        (cat) => AppChoiceChip(
                          label: cat.name,
                          selected: _selectedCategoryId == cat.id,
                          onTap: () => setState(() {
                            _selectedCategoryId =
                                _selectedCategoryId == cat.id ? null : cat.id;
                          }),
                        ),
                      ),
                    ],
                  ),
                if (_wallets.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Text('Ví cá nhân', style: AppTypography.cardTitle),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      AppChoiceChip(
                        label: 'Tất cả ví',
                        selected: _selectedWalletId == null,
                        onTap: () => setState(() => _selectedWalletId = null),
                      ),
                      ..._wallets.map(
                        (wallet) => AppChoiceChip(
                          label: wallet.name,
                          selected: _selectedWalletId == wallet.id,
                          onTap: () => setState(() {
                            _selectedWalletId =
                                _selectedWalletId == wallet.id ? null : wallet.id;
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text('Khoảng thời gian', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _DatePickerBox(
                        label: 'Từ ngày',
                        value: _startDate != null
                            ? AppDateTime.formatFullDate(_startDate!)
                            : 'Chọn ngày',
                        hasValue: _startDate != null,
                        onTap: () => _pickDate(isStart: true),
                        onClear: _startDate != null
                            ? () => setState(() => _startDate = null)
                            : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _DatePickerBox(
                        label: 'Đến ngày',
                        value: _endDate != null
                            ? AppDateTime.formatFullDate(_endDate!)
                            : 'Chọn ngày',
                        hasValue: _endDate != null,
                        onTap: () => _pickDate(isStart: false),
                        onClear: _endDate != null
                            ? () => setState(() => _endDate = null)
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Khoảng số tiền', style: AppTypography.cardTitle),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _AmountInputBox(
                        label: 'Từ số tiền',
                        controller: _minAmountController,
                        hintText: '0 ₫',
                        onChanged: () {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _AmountInputBox(
                        label: 'Đến số tiền',
                        controller: _maxAmountController,
                        hintText: '5.000.000 ₫',
                        onChanged: () {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _validationError!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Chỉ hiển thị các giao dịch phù hợp với tất cả điều kiện đã chọn.',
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

class _DatePickerBox extends StatelessWidget {
  const _DatePickerBox({
    required this.label,
    required this.value,
    required this.hasValue,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final bool hasValue;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySemiBold),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: hasValue ? AppColors.navy : AppColors.placeholder,
                  ),
                ),
              ),
              if (onClear != null)
                GestureDetector(
                  onTap: onClear,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppColors.slate,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AmountInputBox extends StatelessWidget {
  const _AmountInputBox({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySemiBold),
        const SizedBox(height: AppSpacing.xs),
        AppTextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [VndInputFormatter()],
          hintText: hintText,
          suffixText: '₫',
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}
