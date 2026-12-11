import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../automation/automation.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../widgets/add_transaction_sheet.dart';
import 'category_manage_page.dart';
import 'transaction_detail_page.dart';
import 'transaction_filter_page.dart';

/// `UI-04.1 Danh sách giao dịch.png`: Search, filter, segmented tabs,
/// income/expense totals, date-grouped list, and add/category navigation.
class TransactionListPage extends StatefulWidget {
  const TransactionListPage({
    required this.repository,
    required this.categoryRepository,
    required this.walletRepository,
    this.aiTransactionDataSource,
    this.showBackButton = false,
    this.onTransactionsChanged,
    this.refreshListenable,
    super.key,
  });

  final TransactionRepository repository;
  final CategoryRepository categoryRepository;
  final WalletRepository walletRepository;
  final AiTransactionDataSource? aiTransactionDataSource;
  final bool showBackButton;
  final VoidCallback? onTransactionsChanged;
  final ValueListenable<int>? refreshListenable;

  @override
  State<TransactionListPage> createState() => _TransactionListPageState();
}

class _TransactionListPageState extends State<TransactionListPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  TransactionFilterParams _filter = const TransactionFilterParams();
  TransactionListSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    widget.refreshListenable?.addListener(_handleExternalRefresh);
    _loadTransactions();
  }

  @override
  void didUpdateWidget(covariant TransactionListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshListenable != widget.refreshListenable) {
      oldWidget.refreshListenable?.removeListener(_handleExternalRefresh);
      widget.refreshListenable?.addListener(_handleExternalRefresh);
    }
  }

  @override
  void dispose() {
    widget.refreshListenable?.removeListener(_handleExternalRefresh);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleExternalRefresh() {
    if (mounted) {
      _loadTransactions();
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = _summary == null;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchTransactions(filter: _filter);
      if (!mounted) return;
      setState(() {
        _summary = result;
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

  int get _segmentIndex {
    if (_filter.type == TransactionType.income) return 1;
    if (_filter.type == TransactionType.expense) return 2;
    return 0;
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final trimmed = value.trim();
      final next = trimmed.isEmpty
          ? _filter.copyWith(clearKeyword: true)
          : _filter.copyWith(keyword: trimmed);
      setState(() => _filter = next);
      _loadTransactions();
    });
  }

  Future<void> _openFilterPage() async {
    final result = await Navigator.of(context).push<TransactionFilterParams>(
      MaterialPageRoute<TransactionFilterParams>(
        builder: (_) => TransactionFilterPage(
          categoryRepository: widget.categoryRepository,
          walletRepository: widget.walletRepository,
          initialFilter: _filter,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
      await _loadTransactions();
    }
  }

  Future<void> _openCategoryManage() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CategoryManagePage(
          repository: widget.categoryRepository,
        ),
      ),
    );
    if (changed == true && mounted) {
      await _loadTransactions();
    }
  }

  Future<void> _openCreateTransaction() async {
    final initialType = _filter.type?.supportsCrudForm == true
        ? _filter.type!
        : TransactionType.expense;

    final created = await Navigator.of(context).push<TransactionEntity>(
      MaterialPageRoute<TransactionEntity>(
        builder: (_) => TransactionFormPage(
          repository: widget.repository,
          categoryRepository: widget.categoryRepository,
          walletRepository: widget.walletRepository,
          initialType: initialType,
        ),
      ),
    );
    if (created != null && mounted) {
      widget.onTransactionsChanged?.call();
      await _loadTransactions();
    }
  }

  Future<void> _openTransactionDetail(TransactionEntity tx) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailPage(
          repository: widget.repository,
          categoryRepository: widget.categoryRepository,
          walletRepository: widget.walletRepository,
          transactionId: tx.id,
          initialTransaction: tx,
        ),
      ),
    );
    if (changed == true && mounted) {
      widget.onTransactionsChanged?.call();
      await _loadTransactions();
    }
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {
      _filter = const TransactionFilterParams();
    });
    _loadTransactions();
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
          label: '+ Thêm giao dịch',
          onPressed: _openCreateTransaction,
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
              title: 'Danh sách giao dịch',
              showBack: widget.showBackButton,
              trailing: AppSmallButton(
                label: 'Danh mục',
                variant: AppSmallButtonVariant.secondary,
                onPressed: _openCategoryManage,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: _searchController,
                    height: 46,
                    borderRadius: AppRadii.pillBorder,
                    hintText: 'Tìm giao dịch...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.slate,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.slate,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _searchDebounce?.cancel();
                              setState(() {
                                _filter = _filter.copyWith(clearKeyword: true);
                              });
                              _loadTransactions();
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: AppSpacing.md,
                    ),
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) {
                      _searchDebounce?.cancel();
                      final trimmed = _searchController.text.trim();
                      setState(() {
                        _filter = trimmed.isEmpty
                            ? _filter.copyWith(clearKeyword: true)
                            : _filter.copyWith(keyword: trimmed);
                      });
                      _loadTransactions();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  height: 46,
                  child: FilledButton(
                    onPressed: _openFilterPage,
                    style: FilledButton.styleFrom(
                      backgroundColor: _filter.hasAdvancedFilters
                          ? AppColors.primarySurface
                          : AppColors.primary,
                      foregroundColor: AppColors.navy,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lọc',
                          style: AppTypography.button.copyWith(
                            fontSize: 14,
                            color: AppColors.navy,
                          ),
                        ),
                        if (_filter.hasAdvancedFilters) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.navy,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: AppSegmentedTabs(
              labels: const ['Tất cả', 'Thu nhập', 'Chi tiêu'],
              selectedIndex: _segmentIndex,
              onChanged: (index) {
                TransactionType? nextType;
                if (index == 1) nextType = TransactionType.income;
                if (index == 2) nextType = TransactionType.expense;
                setState(() {
                  _filter = nextType == null
                      ? _filter.copyWith(clearType: true)
                      : _filter.copyWith(type: nextType);
                });
                _loadTransactions();
              },
            ),
          ),
          if (widget.aiTransactionDataSource != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: AiQuickInputBar(
                aiDataSource: widget.aiTransactionDataSource!,
                walletRepository: widget.walletRepository,
                categoryRepository: widget.categoryRepository,
                compact: true,
                onTransactionsSaved: () {
                  widget.onTransactionsChanged?.call();
                  _loadTransactions();
                },
              ),
            ),
          ],
          if (_filter.hasAdvancedFilters) ...[
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _activeFilterHint(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.captionSmall.copyWith(
                        color: const Color(0xFF3699ED),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearAllFilters,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Xóa lọc',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  String _activeFilterHint() {
    final parts = <String>[];
    if (_filter.type != null && !_filter.type!.supportsCrudForm) {
      parts.add(_filter.type!.label);
    }
    if (_filter.categoryId != null) parts.add('Theo danh mục');
    if (_filter.walletId != null) parts.add('Theo ví');
    if (_filter.startDate != null || _filter.endDate != null) {
      parts.add('Khoảng ngày');
    }
    if (_filter.minAmount != null || _filter.maxAmount != null) {
      parts.add('Khoảng tiền');
    }
    return 'Đang lọc: ${parts.join(' · ')}';
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const AppStateView.loading();
    }

    if (_errorMessage != null && _summary == null) {
      return AppStateView.error(
        title: 'Không thể tải danh sách giao dịch',
        subtitle: _errorMessage,
        onAction: _loadTransactions,
      );
    }

    final summary = _summary!;
    final grouped = _groupByDate(summary.transactions);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadTransactions,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Thu nhập', style: AppTypography.caption),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.formatVnd(summary.totalIncome),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.section.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppColors.border,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Chi tiêu', style: AppTypography.caption),
                      const SizedBox(height: 4),
                      Text(
                        CurrencyFormatter.formatVnd(summary.totalExpense),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.section.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (summary.transactions.isEmpty)
            AppStateView.empty(
              title: _filter.hasAnyFilter
                  ? 'Không tìm thấy giao dịch phù hợp'
                  : 'Chưa có giao dịch nào',
              subtitle: _filter.hasAnyFilter
                  ? 'Thử thay đổi từ khóa hoặc bộ lọc tìm kiếm.'
                  : 'Nhấn "+ Thêm giao dịch" để ghi lại thu chi của bạn.',
              icon: Icons.receipt_long_outlined,
              actionLabel: _filter.hasAnyFilter ? 'Xóa bộ lọc' : null,
              onAction: _filter.hasAnyFilter ? _clearAllFilters : null,
            )
          else
            ...grouped.entries.map((entry) {
              final items = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xs,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            _TransactionRow(
                              transaction: items[i],
                              onTap: () => _openTransactionDetail(items[i]),
                            ),
                            if (i < items.length - 1)
                              const Divider(height: 1, color: AppColors.border),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Map<String, List<TransactionEntity>> _groupByDate(
    List<TransactionEntity> transactions,
  ) {
    final map = <String, List<TransactionEntity>>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final tx in transactions) {
      final dt = tx.transactionTime;
      final target = DateTime(dt.year, dt.month, dt.day);
      final diff = today.difference(target).inDays;
      final fullDate = AppDateTime.formatFullDate(dt);
      final label = diff == 0
          ? 'Hôm nay · $fullDate'
          : (diff == 1 ? 'Hôm qua · $fullDate' : fullDate);
      map.putIfAbsent(label, () => []).add(tx);
    }
    return map;
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.onTap,
  });

  final TransactionEntity transaction;
  final VoidCallback onTap;

  String _formatAmount() {
    if (transaction.isIncome) {
      return CurrencyFormatter.formatSignedVnd(transaction.amount.abs());
    }
    if (transaction.isExpense) {
      return CurrencyFormatter.formatSignedVnd(-transaction.amount.abs());
    }
    return CurrencyFormatter.formatVnd(transaction.amount);
  }

  Color _amountColor() {
    if (transaction.isIncome) return AppColors.success;
    if (transaction.isExpense) return AppColors.danger;
    return AppColors.navy;
  }

  @override
  Widget build(BuildContext context) {
    final hh = transaction.transactionTime.hour.toString().padLeft(2, '0');
    final mm = transaction.transactionTime.minute.toString().padLeft(2, '0');
    final subtitleParts = <String>[
      if (!transaction.type.supportsCrudForm) transaction.type.label,
      if (transaction.categoryName != null &&
          transaction.categoryName!.trim().isNotEmpty)
        transaction.categoryName!.trim()
      else if (transaction.type.supportsCrudForm)
        transaction.displayCategory,
      '$hh:$mm',
    ];

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.iconBorder,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            AppCategoryIcon(
              icon: transaction.icon,
              tone: transaction.tone,
              size: 40,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              _formatAmount(),
              style: AppTypography.bodySemiBold.copyWith(color: _amountColor()),
            ),
          ],
        ),
      ),
    );
  }
}
