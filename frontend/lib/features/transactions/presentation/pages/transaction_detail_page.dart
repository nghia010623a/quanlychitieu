import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_category_icon.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/category_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../widgets/add_transaction_sheet.dart';

/// `UI-04.3 Chi tiết giao dịch.png`: Transaction detail view with Edit & Delete.
class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({
    required this.repository,
    required this.categoryRepository,
    required this.walletRepository,
    required this.transactionId,
    this.initialTransaction,
    super.key,
  });

  final TransactionRepository repository;
  final CategoryRepository categoryRepository;
  final WalletRepository walletRepository;
  final int transactionId;
  final TransactionEntity? initialTransaction;

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  TransactionEntity? _transaction;
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _transaction = widget.initialTransaction;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = _transaction == null;
      _errorMessage = null;
    });

    try {
      final result =
          await widget.repository.fetchTransactionDetail(widget.transactionId);
      if (!mounted) return;
      setState(() {
        _transaction = result;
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

  Future<void> _openEdit() async {
    final tx = _transaction;
    if (tx == null || !tx.isEditable || _isDeleting) return;

    final updated = await Navigator.of(context).push<TransactionEntity>(
      MaterialPageRoute<TransactionEntity>(
        builder: (_) => TransactionFormPage(
          repository: widget.repository,
          categoryRepository: widget.categoryRepository,
          walletRepository: widget.walletRepository,
          existingTransaction: tx,
        ),
      ),
    );

    if (updated != null && mounted) {
      _hasChanges = true;
      setState(() => _transaction = updated);
      await _loadDetail();
    }
  }

  Future<void> _confirmDelete() async {
    final tx = _transaction;
    if (tx == null || !tx.isDeletable || _isDeleting) return;

    final willRevertBalance = tx.status == TransactionStatus.success &&
        (tx.isIncome || tx.isExpense);
    final warningText = willRevertBalance
        ? 'Giao dịch “${tx.title}” sẽ bị hủy và số dư ví liên quan sẽ được hoàn tác tương ứng.'
        : (tx.type == TransactionType.transfer
            ? 'Giao dịch chuyển khoản “${tx.title}” sẽ chuyển sang trạng thái đã hủy. Thao tác này không hoàn tác số dư các ví liên quan.'
            : 'Giao dịch “${tx.title}” sẽ chuyển sang trạng thái đã hủy và không làm thay đổi số dư ví.');

    final confirmed = await showAppDialog(
      context,
      icon: Icons.delete_outline_rounded,
      iconColor: AppColors.danger,
      iconBackgroundColor: AppColors.shoppingSurface,
      title: 'Xóa giao dịch này?',
      message: warningText,
      confirmLabel: 'Xóa giao dịch',
      confirmBackgroundColor: AppColors.danger,
      confirmForegroundColor: AppColors.white,
      cancelLabel: 'Hủy',
    );

    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.repository.deleteTransaction(tx.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy giao dịch thành công')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  String _formatAmountDisplay(TransactionEntity tx) {
    if (tx.isIncome) {
      return CurrencyFormatter.formatSignedVnd(tx.amount.abs());
    }
    if (tx.isExpense) {
      return CurrencyFormatter.formatSignedVnd(-tx.amount.abs());
    }
    return CurrencyFormatter.formatVnd(tx.amount);
  }

  Color _amountColor(TransactionEntity tx) {
    if (tx.isIncome) return AppColors.success;
    if (tx.isExpense) return AppColors.danger;
    return AppColors.navy;
  }

  @override
  Widget build(BuildContext context) {
    final tx = _transaction;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasChanges);
      },
      child: AppPageScaffold(
        bottomBar: tx == null
            ? null
            : Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (tx.isEditable) ...[
                      AppButton(
                        label: 'Chỉnh sửa',
                        onPressed: _isDeleting ? null : _openEdit,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (tx.isDeletable)
                      AppButton(
                        label: _isDeleting ? 'Đang xóa...' : 'Xóa giao dịch',
                        variant: AppButtonVariant.danger,
                        onPressed: _isDeleting ? null : _confirmDelete,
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
                title: 'Chi tiết giao dịch',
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
    if (_isLoading && _transaction == null) {
      return const AppStateView.loading();
    }

    if (_errorMessage != null && _transaction == null) {
      return AppStateView.error(
        title: 'Không thể tải chi tiết giao dịch',
        subtitle: _errorMessage,
        onAction: _loadDetail,
      );
    }

    final tx = _transaction!;
    final dateStr = AppDateTime.formatFullDate(tx.transactionTime);
    final hh = tx.transactionTime.hour.toString().padLeft(2, '0');
    final mm = tx.transactionTime.minute.toString().padLeft(2, '0');
    final noteText = tx.note.trim().isNotEmpty
        ? tx.note.trim()
        : 'Không có ghi chú';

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
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              children: [
                AppCategoryIcon(
                  icon: tx.icon,
                  tone: tx.tone,
                  size: 48,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  tx.type.label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.slate,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formatAmountDisplay(tx),
                  style: AppTypography.display.copyWith(
                    color: _amountColor(tx),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  tx.title,
                  textAlign: TextAlign.center,
                  style: AppTypography.title,
                ),
                if (tx.source != TransactionSource.manual) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tx.source == TransactionSource.ocr
                              ? Icons.receipt_long_rounded
                              : (tx.source == TransactionSource.autoRule
                                  ? Icons.auto_awesome_motion_rounded
                                  : Icons.auto_awesome_rounded),
                          size: 14,
                          color: AppColors.navy,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tx.source.label,
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (tx.status != TransactionStatus.success) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.progressTrack,
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Text(
                      tx.status.label,
                      style: AppTypography.captionSmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: [
                _DetailInfoRow(
                  icon: tx.icon,
                  tone: tx.tone,
                  label: 'Danh mục',
                  value: tx.displayCategory,
                ),
                const Divider(height: 1, color: AppColors.border),
                _DetailInfoRow(
                  icon: Icons.account_balance_wallet_outlined,
                  tone: AppCategoryTone.neutral,
                  label: 'Ví cá nhân',
                  value: (tx.walletName != null && tx.walletName!.trim().isNotEmpty)
                      ? tx.walletName!
                      : 'Chưa gắn ví',
                ),
                const Divider(height: 1, color: AppColors.border),
                _DetailInfoRow(
                  icon: Icons.calendar_today_outlined,
                  tone: AppCategoryTone.neutral,
                  label: 'Ngày giờ',
                  value: '$dateStr · $hh:$mm',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ghi chú',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.slate,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  noteText,
                  style: AppTypography.body.copyWith(
                    color: tx.note.trim().isNotEmpty
                        ? AppColors.navy
                        : AppColors.placeholder,
                  ),
                ),
              ],
            ),
          ),
          if (tx.receiptImageUrl != null &&
              tx.receiptImageUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.receipt_long_rounded,
                        size: 18,
                        color: AppColors.navy,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Ảnh hóa đơn minh chứng',
                        style: AppTypography.cardTitle,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: AppRadii.controlBorder,
                    child: Image.network(
                      tx.receiptImageUrl!.startsWith('http')
                          ? tx.receiptImageUrl!
                          : '${AppConfig.baseUrl}${tx.receiptImageUrl!}',
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 96,
                        width: double.infinity,
                        color: AppColors.background,
                        alignment: Alignment.center,
                        child: Text(
                          'Không tải được ảnh hóa đơn (${tx.receiptImageUrl})',
                          textAlign: TextAlign.center,
                          style: AppTypography.caption,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!tx.isEditable) ...[
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                tx.source == TransactionSource.autoRule
                    ? 'Đây là giao dịch phân bổ tự động. Hãy xóa giao dịch thu nhập gốc để hoàn tác tự động.'
                    : 'Giao dịch loại ${tx.type.label} (${tx.status.label}) không hỗ trợ chỉnh sửa trực tiếp.',
                style: AppTypography.caption,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Mã giao dịch: ${tx.transactionCode}',
            style: AppTypography.caption,
          ),
        ],
      ),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final AppCategoryTone tone;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          AppCategoryIcon(icon: icon, tone: tone, size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.caption),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySemiBold,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
