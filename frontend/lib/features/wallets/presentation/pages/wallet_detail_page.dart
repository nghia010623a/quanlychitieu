import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../transactions/transactions.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../widgets/wallet_widgets.dart';
import 'wallet_form_page.dart';

/// `UI-02.2 Chi tiết Ví`: Wallet balance, income/expense summary, segmented
/// transaction filter, month filter, and edit navigation.
class WalletDetailPage extends StatefulWidget {
  const WalletDetailPage({
    required this.repository,
    required this.walletId,
    this.initialWallet,
    this.transactionRepository,
    this.categoryRepository,
    this.onAddTransaction,
    super.key,
  });

  final WalletRepository repository;
  final int walletId;
  final WalletEntity? initialWallet;
  final TransactionRepository? transactionRepository;
  final CategoryRepository? categoryRepository;
  final ValueChanged<WalletEntity>? onAddTransaction;

  @override
  State<WalletDetailPage> createState() => _WalletDetailPageState();
}

class _WalletDetailPageState extends State<WalletDetailPage> {
  WalletDetailSummary? _detail;
  bool _isLoading = true;
  String? _errorMessage;
  WalletTransactionFilter _filter = WalletTransactionFilter.all;
  int? _selectedMonth;
  int? _selectedYear;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = _detail == null;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchWalletDetail(
        widget.walletId,
        filter: _filter,
        month: _selectedMonth,
        year: _selectedYear,
      );
      if (!mounted) return;
      setState(() {
        _detail = result;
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

  Future<void> _openEditWallet() async {
    final wallet = _detail?.wallet ?? widget.initialWallet;
    if (wallet == null) return;

    final result = await Navigator.of(context).push<WalletFormResult>(
      MaterialPageRoute<WalletFormResult>(
        builder: (_) => WalletFormPage(
          repository: widget.repository,
          existingWallet: wallet,
        ),
      ),
    );

    if (!mounted || result == null) return;
    _hasChanges = true;

    if (result == WalletFormResult.deleted) {
      Navigator.of(context).pop(true);
      return;
    }

    await _loadDetail();
  }

  Future<void> _pickMonthFilter() async {
    final now = DateTime.now();
    final initial = DateTime(_selectedYear ?? now.year, _selectedMonth ?? now.month);
    final options = List<DateTime>.generate(
      12,
      (index) => DateTime(now.year, now.month - index),
    );

    final picked = await showAppBottomSheet<DateTime?>(
      context,
      title: 'Chọn tháng lọc',
      topRadius: AppRadii.panel,
      padding: const EdgeInsets.all(AppSpacing.page),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      flexibleChild: true,
      child: Builder(
        builder: (sheetContext) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Tất cả thời gian'),
              trailing: _selectedMonth == null
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(DateTime(0)),
            ),
            ...options.map((date) {
              final isSelected = _selectedMonth == date.month &&
                  _selectedYear == date.year &&
                  _selectedMonth != null;
              return ListTile(
                title: Text(AppDateTime.formatMonthYear(date)),
                trailing: isSelected ||
                        (_selectedMonth == null &&
                            date.month == initial.month &&
                            date.year == initial.year)
                    ? const Icon(
                        Icons.calendar_month_rounded,
                        color: AppColors.primary,
                      )
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(date),
              );
            }),
          ],
        ),
      ),
    );

    if (picked == null) return;
    setState(() {
      if (picked.year == 0) {
        _selectedMonth = null;
        _selectedYear = null;
      } else {
        _selectedMonth = picked.month;
        _selectedYear = picked.year;
      }
    });
    await _loadDetail();
  }

  Future<void> _handleAddTransaction() async {
    final wallet = _detail?.wallet ?? widget.initialWallet;
    if (wallet == null) return;
    if (widget.onAddTransaction != null) {
      widget.onAddTransaction!(wallet);
      return;
    }
    final txRepo = widget.transactionRepository;
    final catRepo = widget.categoryRepository;
    if (txRepo == null || catRepo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Chức năng thêm giao dịch chưa được cấu hình cho màn hình này.',
          ),
        ),
      );
      return;
    }

    final created = await Navigator.of(context).push<TransactionEntity>(
      MaterialPageRoute<TransactionEntity>(
        builder: (_) => TransactionFormPage(
          repository: txRepo,
          categoryRepository: catRepo,
          walletRepository: widget.repository,
          initialWallet: wallet,
        ),
      ),
    );
    if (created != null && mounted) {
      _hasChanges = true;
      await _loadDetail();
    }
  }

  Future<void> _openTransactionDetail(WalletTransactionItem item) async {
    final txRepo = widget.transactionRepository;
    final catRepo = widget.categoryRepository;
    if (txRepo == null || catRepo == null) return;

    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TransactionDetailPage(
          repository: txRepo,
          categoryRepository: catRepo,
          walletRepository: widget.repository,
          transactionId: item.id,
        ),
      ),
    );
    if (changed == true && mounted) {
      _hasChanges = true;
      await _loadDetail();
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
            label: 'Sửa Ví',
            variant: AppButtonVariant.secondary,
            onPressed: _detail != null ? _openEditWallet : null,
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
                title: 'Chi tiết Ví',
                onBack: () => Navigator.of(context).pop(_hasChanges),
              ),
            ),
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

    if (_errorMessage != null && _detail == null) {
      return AppStateView.error(
        title: 'Không thể tải chi tiết ví',
        subtitle: _errorMessage,
        onAction: _loadDetail,
      );
    }

    final detail = _detail!;
    final wallet = detail.wallet;
    final periodLabel = (_selectedMonth != null && _selectedYear != null)
        ? AppDateTime.formatMonthYear(DateTime(_selectedYear!, _selectedMonth!))
        : AppDateTime.formatMonthYear(DateTime.now());
    final hasFilter = _filter != WalletTransactionFilter.all ||
        _selectedMonth != null ||
        _selectedYear != null;

    final grouped = _groupByDate(detail.transactions);

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        children: [
          WalletBalanceSummaryCard(
            title: wallet.name,
            amount: wallet.balance,
            subtitle: '${wallet.visualKind.label} • ${wallet.subtitle}',
            icon: wallet.visualKind.icon,
            monthlyIncome: detail.monthlyIncome,
            monthlyExpense: detail.monthlyExpense,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: '+ Giao dịch',
                  height: 48,
                  onPressed: _handleAddTransaction,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Sửa Ví',
                  height: 48,
                  variant: AppButtonVariant.secondary,
                  onPressed: _openEditWallet,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text('Lịch sử giao dịch', style: AppTypography.section),
              ),
              InkWell(
                onTap: _pickMonthFilter,
                borderRadius: AppRadii.iconBorder,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        periodLabel,
                        style: AppTypography.caption.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.slate,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppSegmentedTabs(
            labels: WalletTransactionFilter.values.map((e) => e.label).toList(),
            selectedIndex: _filter.index,
            onChanged: (index) {
              final next = WalletTransactionFilter.values[index];
              if (next == _filter) return;
              setState(() => _filter = next);
              _loadDetail();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedMonth != null ? periodLabel : 'Tháng này',
                  style: AppTypography.section,
                ),
              ),
              if (hasFilter)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _filter = WalletTransactionFilter.all;
                      _selectedMonth = null;
                      _selectedYear = null;
                    });
                    _loadDetail();
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Bỏ lọc',
                    style: AppTypography.caption.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (grouped.isEmpty)
            AppCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: Text(
                    'Chưa có giao dịch nào phù hợp',
                    style: AppTypography.caption,
                  ),
                ),
              ),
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
                            WalletTransactionRow(
                              transaction: items[i],
                              onTap: widget.transactionRepository != null &&
                                      widget.categoryRepository != null
                                  ? () => _openTransactionDetail(items[i])
                                  : null,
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

  Map<String, List<WalletTransactionItem>> _groupByDate(
    List<WalletTransactionItem> transactions,
  ) {
    final map = <String, List<WalletTransactionItem>>{};
    final now = DateTime.now();
    for (final tx in transactions) {
      final date = tx.transactionTime;
      final isToday = date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      final label = isToday
          ? 'Hôm nay • ${AppDateTime.formatFullDate(date)}'
          : AppDateTime.formatFullDate(date);
      map.putIfAbsent(label, () => []).add(tx);
    }
    return map;
  }
}
