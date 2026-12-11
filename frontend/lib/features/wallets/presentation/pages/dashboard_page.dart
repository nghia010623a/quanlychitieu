import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../automation/automation.dart';
import '../../../transactions/transactions.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../widgets/wallet_widgets.dart';
import 'wallet_detail_page.dart';
import 'wallet_form_page.dart';
import 'wallet_list_page.dart';
import '../../../groups/groups.dart';

/// `UI-01.1 Dashboard — Tổng quan`: Total balance, monthly income/expense,
/// compact wallets list, quick navigation shortcuts, and recent transactions.
class DashboardPage extends StatefulWidget {
  const DashboardPage({
    required this.repository,
    this.transactionRepository,
    this.categoryRepository,
    this.aiTransactionDataSource,
    this.allocationRuleDataSource,
    this.onOpenTab,
    this.onTransactionsChanged,
    this.refreshListenable,
    this.userGreetingName,
    super.key,
  });

  final WalletRepository repository;
  final TransactionRepository? transactionRepository;
  final CategoryRepository? categoryRepository;
  final AiTransactionDataSource? aiTransactionDataSource;
  final AllocationRuleDataSource? allocationRuleDataSource;
  final ValueChanged<int>? onOpenTab;
  final VoidCallback? onTransactionsChanged;
  final ValueListenable<int>? refreshListenable;
  final String? userGreetingName;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DashboardSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    widget.refreshListenable?.addListener(_handleExternalRefresh);
    _loadDashboard();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshListenable != widget.refreshListenable) {
      oldWidget.refreshListenable?.removeListener(_handleExternalRefresh);
      widget.refreshListenable?.addListener(_handleExternalRefresh);
    }
  }

  @override
  void dispose() {
    widget.refreshListenable?.removeListener(_handleExternalRefresh);
    super.dispose();
  }

  void _handleExternalRefresh() {
    if (mounted) {
      _loadDashboard();
    }
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = _summary == null;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchDashboard();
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

  Future<void> _openWalletList() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WalletListPage(
          repository: widget.repository,
          transactionRepository: widget.transactionRepository,
          categoryRepository: widget.categoryRepository,
          showBackButton: true,
        ),
      ),
    );
    if (changed == true && mounted) {
      widget.onTransactionsChanged?.call();
      _loadDashboard();
    }
  }

  Future<void> _openWalletDetail(WalletEntity wallet) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => WalletDetailPage(
          repository: widget.repository,
          walletId: wallet.id,
          initialWallet: wallet,
          transactionRepository: widget.transactionRepository,
          categoryRepository: widget.categoryRepository,
        ),
      ),
    );
    if (changed == true && mounted) {
      widget.onTransactionsChanged?.call();
      _loadDashboard();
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
      widget.onTransactionsChanged?.call();
      _loadDashboard();
    }
  }

  Future<void> _openCreateWallet() async {
    final result = await Navigator.of(context).push<WalletFormResult>(
      MaterialPageRoute<WalletFormResult>(
        builder: (_) => WalletFormPage(repository: widget.repository),
      ),
    );
    if (result != null && mounted) {
      _loadDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final greeting = (widget.userGreetingName != null &&
            widget.userGreetingName!.trim().isNotEmpty)
        ? 'Chào ${widget.userGreetingName!.trim()}, quản lý chi tiêu hôm nay nhé!'
        : 'Chào bạn, quản lý chi tiêu hôm nay nhé!';

    return AppPageScaffold(
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: AppButton(
          label: 'Quản lý Ví',
          onPressed: _openWalletList,
        ),
      ),
      body: _buildBody(greeting),
    );
  }

  Widget _buildBody(String greeting) {
    if (_isLoading) {
      return const AppStateView.loading();
    }

    if (_errorMessage != null && _summary == null) {
      return AppStateView.error(
        title: 'Không thể tải tổng quan',
        subtitle: _errorMessage,
        onAction: _loadDashboard,
      );
    }

    final summary = _summary!;
    final visibleWallets = summary.wallets.take(2).toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        children: [
          Text('Tổng quan', style: AppTypography.display),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            greeting,
            style: AppTypography.body.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: AppSpacing.sm),
          WalletBalanceSummaryCard(
            title: 'Tổng số dư cá nhân',
            amount: summary.totalBalance,
            subtitle: 'Số dư trên các Ví của bạn',
            monthlyIncome: summary.monthlyIncome,
            monthlyExpense: summary.monthlyExpense,
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionHeader(
            title: 'Ví của bạn',
            actionLabel: 'Xem tất cả',
            onAction: _openWalletList,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (visibleWallets.isEmpty)
            AppCard(
              onTap: _openCreateWallet,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: AppRadii.iconBorder,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.add_rounded,
                      color: Color(0xFF3699ED),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Chưa có Ví nào', style: AppTypography.cardTitle),
                        Text(
                          'Nhấn để tạo Ví đầu tiên của bạn',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            ...visibleWallets.map(
              (wallet) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: WalletListTileCard(
                  wallet: wallet,
                  onTap: () => _openWalletDetail(wallet),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              _QuickActionTile(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Giao dịch',
                onTap: () => widget.onOpenTab?.call(1),
              ),
              const SizedBox(width: AppSpacing.sm),
              _QuickActionTile(
                icon: Icons.pie_chart_outline_rounded,
                label: 'Ngân sách',
                onTap: () => widget.onOpenTab?.call(2),
              ),
              const SizedBox(width: AppSpacing.sm),
              _QuickActionTile(
                icon: Icons.groups_outlined,
                label: 'Quỹ nhóm',
                onTap: () => widget.onOpenTab?.call(3),
              ),
              const SizedBox(width: AppSpacing.sm),
              _QuickActionTile(
                icon: Icons.person_add_outlined,
                label: 'Bạn bè',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FriendsPage(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _SectionHeader(
            title: 'Giao dịch gần đây',
            actionLabel: 'Xem tất cả',
            onAction: () => widget.onOpenTab?.call(1),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (summary.recentTransactions.isEmpty)
            AppCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Center(
                  child: Text(
                    'Chưa có giao dịch gần đây',
                    style: AppTypography.caption,
                  ),
                ),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Column(
                children: [
                  for (var i = 0;
                      i < summary.recentTransactions.length;
                      i++) ...[
                    WalletTransactionRow(
                      transaction: summary.recentTransactions[i],
                      onTap: widget.transactionRepository != null &&
                              widget.categoryRepository != null
                          ? () => _openTransactionDetail(
                                summary.recentTransactions[i],
                              )
                          : null,
                    ),
                    if (i < summary.recentTransactions.length - 1)
                      const Divider(height: 1, color: AppColors.border),
                  ],
                ],
              ),
            ),
          if (widget.aiTransactionDataSource != null &&
              widget.categoryRepository != null) ...[
            const SizedBox(height: AppSpacing.lg),
            AiQuickInputBar(
              aiDataSource: widget.aiTransactionDataSource!,
              walletRepository: widget.repository,
              categoryRepository: widget.categoryRepository!,
              onTransactionsSaved: () {
                widget.onTransactionsChanged?.call();
                _loadDashboard();
              },
            ),
          ],
          if (widget.allocationRuleDataSource != null) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AllocationRulesPage(
                      dataSource: widget.allocationRuleDataSource!,
                      walletRepository: widget.repository,
                      showBackButton: true,
                    ),
                  ),
                );
              },
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: AppRadii.iconBorder,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_motion_rounded,
                      color: AppColors.navy,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Phân bổ thu nhập tự động',
                          style: AppTypography.cardTitle,
                        ),
                        Text(
                          'Tự động trích % thu nhập vào Quỹ Tiết Kiệm & Quỹ Nhóm',
                          style: AppTypography.caption,
                        ),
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
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppTypography.section),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            actionLabel,
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.slate,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.xs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: const Color(0xFF3699ED)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
