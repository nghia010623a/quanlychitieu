import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../transactions/transactions.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../widgets/wallet_widgets.dart';
import 'wallet_detail_page.dart';
import 'wallet_form_page.dart';

/// `UI-02.1 Danh sách Ví`: Total personal balance card, all wallets, and empty state.
class WalletListPage extends StatefulWidget {
  const WalletListPage({
    required this.repository,
    this.transactionRepository,
    this.categoryRepository,
    this.showBackButton = true,
    super.key,
  });

  final WalletRepository repository;
  final TransactionRepository? transactionRepository;
  final CategoryRepository? categoryRepository;
  final bool showBackButton;

  @override
  State<WalletListPage> createState() => _WalletListPageState();
}

class _WalletListPageState extends State<WalletListPage> {
  WalletListSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadWallets();
  }

  Future<void> _loadWallets() async {
    setState(() {
      _isLoading = _summary == null;
      _errorMessage = null;
    });

    try {
      final result = await widget.repository.fetchWallets();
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

  Future<void> _openCreateWallet() async {
    final result = await Navigator.of(context).push<WalletFormResult>(
      MaterialPageRoute<WalletFormResult>(
        builder: (_) => WalletFormPage(repository: widget.repository),
      ),
    );
    if (result != null && mounted) {
      _hasChanges = true;
      await _loadWallets();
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
      _hasChanges = true;
      await _loadWallets();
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
            label: '+ Tạo Ví',
            onPressed: _openCreateWallet,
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
                title: 'Ví cá nhân',
                showBack: widget.showBackButton,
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

    if (_errorMessage != null && _summary == null) {
      return AppStateView.error(
        title: 'Không thể tải danh sách ví',
        subtitle: _errorMessage,
        onAction: _loadWallets,
      );
    }

    final summary = _summary!;
    final isEmpty = summary.wallets.isEmpty;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadWallets,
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
            title: 'Tổng số dư cá nhân',
            amount: summary.totalBalance,
            subtitle: isEmpty
                ? 'Bạn chưa có Ví cá nhân'
                : 'Tiền tệ: Việt Nam đồng (${summary.currency})',
          ),
          const SizedBox(height: AppSpacing.xl),
          if (isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.lg),
              child: AppStateView.empty(
                title: 'Bạn chưa có Ví nào',
                subtitle:
                    'Tạo Ví đầu tiên để theo dõi số dư và quản lý thu chi của bạn.',
                icon: Icons.account_balance_wallet_outlined,
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text('Tất cả Ví', style: AppTypography.section),
                ),
                Text(
                  'Cá nhân',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...summary.wallets.map(
              (wallet) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: WalletListTileCard(
                  wallet: wallet,
                  onTap: () => _openWalletDetail(wallet),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
