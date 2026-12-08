import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../transactions/domain/entities/category.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../../../transactions/domain/repositories/category_repository.dart';
import '../../../wallets/domain/entities/wallet.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../data/datasources/ai_transaction_data_source.dart';
import '../../data/models/ai_models.dart';

/// Opens the AI Review Modal so users can inspect, edit, and confirm 1..N drafts
/// parsed from NLP or Receipt OCR before saving them atomically to the backend.
Future<bool?> showAiReviewModal(
  BuildContext context, {
  required AiTransactionDataSource aiDataSource,
  required WalletRepository walletRepository,
  required CategoryRepository categoryRepository,
  required List<ParsedTransactionDraft> initialDrafts,
  String? headerSubtitle,
  String? warningMessage,
  String? receiptImageUrl,
  List<ReceiptLineItem> receiptItems = const [],
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AiReviewModalSheet(
      aiDataSource: aiDataSource,
      walletRepository: walletRepository,
      categoryRepository: categoryRepository,
      initialDrafts: initialDrafts,
      headerSubtitle: headerSubtitle,
      warningMessage: warningMessage,
      receiptImageUrl: receiptImageUrl,
      receiptItems: receiptItems,
    ),
  );
}

class _EditableDraftEntry {
  _EditableDraftEntry({required this.draft})
      : titleController = TextEditingController(text: draft.title),
        amountController = TextEditingController(
          text: draft.amount > 0 ? draft.amount.round().toString() : '',
        ),
        noteController = TextEditingController(text: draft.note);

  ParsedTransactionDraft draft;
  final TextEditingController titleController;
  final TextEditingController amountController;
  final TextEditingController noteController;

  void dispose() {
    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
  }
}

class _AiReviewModalSheet extends StatefulWidget {
  const _AiReviewModalSheet({
    required this.aiDataSource,
    required this.walletRepository,
    required this.categoryRepository,
    required this.initialDrafts,
    this.headerSubtitle,
    this.warningMessage,
    this.receiptImageUrl,
    this.receiptItems = const [],
  });

  final AiTransactionDataSource aiDataSource;
  final WalletRepository walletRepository;
  final CategoryRepository categoryRepository;
  final List<ParsedTransactionDraft> initialDrafts;
  final String? headerSubtitle;
  final String? warningMessage;
  final String? receiptImageUrl;
  final List<ReceiptLineItem> receiptItems;

  @override
  State<_AiReviewModalSheet> createState() => _AiReviewModalSheetState();
}

class _AiReviewModalSheetState extends State<_AiReviewModalSheet> {
  late final List<_EditableDraftEntry> _entries;
  List<WalletEntity> _wallets = const [];
  List<CategoryEntity> _categories = const [];
  bool _loadingOptions = true;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _entries = widget.initialDrafts
        .map((d) => _EditableDraftEntry(draft: d))
        .toList();
    _loadOptions();
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  Future<void> _loadOptions() async {
    try {
      final results = await Future.wait<dynamic>([
        widget.walletRepository.fetchWallets(),
        widget.categoryRepository.fetchCategories(),
      ]);
      if (!mounted) return;
      final walletSummary = results[0] as WalletListSummary;
      final wallets = walletSummary.wallets;
      final categories = results[1] as List<CategoryEntity>;

      // Fill missing default wallet/category if AI left them null
      for (final entry in _entries) {
        var next = entry.draft;
        if (next.walletId == null && wallets.isNotEmpty) {
          next = next.copyWith(
            walletId: wallets.first.id,
            walletName: wallets.first.name,
          );
        } else if (next.walletId != null &&
            !wallets.any((w) => w.id == next.walletId)) {
          next = wallets.isNotEmpty
              ? next.copyWith(
                  walletId: wallets.first.id,
                  walletName: wallets.first.name,
                )
              : next.copyWith(clearWallet: true);
        }

        final validCats = _categoriesForType(categories, next.transactionType);
        if (next.categoryId != null &&
            !validCats.any((c) => c.id == next.categoryId)) {
          next = validCats.isNotEmpty
              ? next.copyWith(
                  categoryId: validCats.first.id,
                  categoryName: validCats.first.name,
                )
              : next.copyWith(clearCategory: true);
        } else if (next.categoryId == null && validCats.isNotEmpty) {
          next = next.copyWith(
            categoryId: validCats.first.id,
            categoryName: validCats.first.name,
          );
        }
        entry.draft = next;
      }

      setState(() {
        _wallets = wallets;
        _categories = categories;
        _loadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
        _errorText = 'Không thể tải danh sách ví/danh mục: '
            '${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  List<CategoryEntity> _categoriesForType(
    List<CategoryEntity> all,
    TransactionType type,
  ) {
    final expected = type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
    return all.where((c) => c.type == expected).toList();
  }

  double _parseAmountText(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned) ?? 0;
  }

  Future<void> _confirmSave() async {
    if (_isSaving || _entries.isEmpty) return;

    final prepared = <ParsedTransactionDraft>[];
    for (var i = 0; i < _entries.length; i++) {
      final entry = _entries[i];
      final title = entry.titleController.text.trim();
      final amount = _parseAmountText(entry.amountController.text);
      final note = entry.noteController.text.trim();

      if (amount <= 0) {
        setState(() {
          _errorText = 'Giao dịch #${i + 1}: Vui lòng nhập số tiền lớn hơn 0';
        });
        return;
      }
      if (entry.draft.walletId == null) {
        setState(() {
          _errorText = 'Giao dịch #${i + 1}: Vui lòng chọn ví thanh toán';
        });
        return;
      }

      prepared.add(
        entry.draft.copyWith(
          title: title.isEmpty ? entry.draft.transactionType.label : title,
          amount: amount,
          note: note,
        ),
      );
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      await widget.aiDataSource.confirmBatch(prepared);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _removeEntry(int index) {
    if (_entries.length <= 1) return;
    setState(() {
      final removed = _entries.removeAt(index);
      removed.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Material(
          color: AppColors.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.disabledSurface,
                            borderRadius: AppRadii.pillBorder,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              borderRadius: AppRadii.iconBorder,
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.navy,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Xác nhận giao dịch từ AI (${_entries.length})',
                                  style: AppTypography.title,
                                ),
                                if (widget.headerSubtitle != null &&
                                    widget.headerSubtitle!.trim().isNotEmpty)
                                  Text(
                                    widget.headerSubtitle!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption,
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _isSaving
                                ? null
                                : () => Navigator.of(context).pop(false),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.slate,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Flexible(
                  child: _loadingOptions
                      ? const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.page,
                            AppSpacing.md,
                            AppSpacing.page,
                            AppSpacing.md,
                          ),
                          children: [
                            if (widget.warningMessage != null &&
                                widget.warningMessage!.trim().isNotEmpty)
                              _BannerBox(
                                icon: Icons.info_outline_rounded,
                                color: AppColors.warning,
                                background: AppColors.primarySurface,
                                text: widget.warningMessage!,
                              ),
                            if (_errorText != null)
                              _BannerBox(
                                icon: Icons.error_outline_rounded,
                                color: AppColors.danger,
                                background: AppColors.shoppingSurface,
                                text: _errorText!,
                              ),
                            if (widget.receiptImageUrl != null &&
                                widget.receiptImageUrl!.trim().isNotEmpty)
                              _buildReceiptPreviewCard(),
                            for (var i = 0; i < _entries.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.md,
                                ),
                                child: _buildDraftCard(i),
                              ),
                          ],
                        ),
                ),
                Container(
                  color: AppColors.white,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: 'Hủy',
                          variant: AppButtonVariant.secondary,
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 3,
                        child: AppButton(
                          label: _isSaving
                              ? 'Đang lưu...'
                              : 'Xác nhận lưu (${_entries.length})',
                          onPressed: _isSaving ? null : _confirmSave,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptPreviewCard() {
    final rawUrl = widget.receiptImageUrl!;
    final resolvedUrl =
        rawUrl.startsWith('http') ? rawUrl : '${AppConfig.baseUrl}$rawUrl';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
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
                Text('Hóa đơn đã quét', style: AppTypography.cardTitle),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadii.controlBorder,
              child: Image.network(
                resolvedUrl,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 64,
                  width: double.infinity,
                  color: AppColors.background,
                  alignment: Alignment.center,
                  child: Text(
                    'Đã lưu ảnh minh chứng ($rawUrl)',
                    style: AppTypography.caption,
                  ),
                ),
              ),
            ),
            if (widget.receiptItems.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Chi tiết món hàng (${widget.receiptItems.length}):',
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ...widget.receiptItems.take(6).map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '• ${item.name} (x${item.quantity})',
                              style: AppTypography.caption,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatVnd(item.amount),
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDraftCard(int index) {
    final entry = _entries[index];
    final draft = entry.draft;
    final filteredCats = _categoriesForType(_categories, draft.transactionType);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadii.pillBorder,
                ),
                child: Text(
                  'Giao dịch #${index + 1}',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              _TypePill(
                label: 'Chi tiêu',
                selected: draft.transactionType == TransactionType.expense,
                activeColor: AppColors.danger,
                onTap: () => _switchType(entry, TransactionType.expense),
              ),
              const SizedBox(width: 6),
              _TypePill(
                label: 'Thu nhập',
                selected: draft.transactionType == TransactionType.income,
                activeColor: AppColors.success,
                onTap: () => _switchType(entry, TransactionType.income),
              ),
              if (_entries.length > 1) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Xóa giao dịch này khỏi danh sách',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: () => _removeEntry(index),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: entry.titleController,
            decoration: _inputDecoration('Tên giao dịch'),
            style: AppTypography.bodySemiBold,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: entry.amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            decoration: _inputDecoration('Số tiền (VND)', suffixText: '₫'),
            style: AppTypography.bodySemiBold.copyWith(
              color: draft.transactionType == TransactionType.income
                  ? AppColors.success
                  : AppColors.danger,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _wallets.any((w) => w.id == draft.walletId)
                      ? draft.walletId
                      : null,
                  isExpanded: true,
                  decoration: _inputDecoration('Ví'),
                  items: _wallets
                      .map(
                        (w) => DropdownMenuItem<int>(
                          value: w.id,
                          child: Text(
                            w.name,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final w = _wallets.firstWhere((e) => e.id == val);
                    setState(() {
                      entry.draft = entry.draft.copyWith(
                        walletId: w.id,
                        walletName: w.name,
                      );
                    });
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue:
                      filteredCats.any((c) => c.id == draft.categoryId)
                          ? draft.categoryId
                          : null,
                  isExpanded: true,
                  decoration: _inputDecoration('Danh mục'),
                  items: filteredCats
                      .map(
                        (c) => DropdownMenuItem<int>(
                          value: c.id,
                          child: Text(
                            c.name,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final c = filteredCats.firstWhere((e) => e.id == val);
                    setState(() {
                      entry.draft = entry.draft.copyWith(
                        categoryId: c.id,
                        categoryName: c.name,
                      );
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: entry.noteController,
            decoration: _inputDecoration('Ghi chú (không bắt buộc)'),
            style: AppTypography.body,
          ),
        ],
      ),
    );
  }

  void _switchType(_EditableDraftEntry entry, TransactionType nextType) {
    if (entry.draft.transactionType == nextType) return;
    final matchingCats = _categoriesForType(_categories, nextType);
    setState(() {
      entry.draft = entry.draft.copyWith(
        transactionType: nextType,
        categoryId: matchingCats.isNotEmpty ? matchingCats.first.id : null,
        categoryName: matchingCats.isNotEmpty ? matchingCats.first.name : null,
        clearCategory: matchingCats.isEmpty,
      );
    });
  }

  InputDecoration _inputDecoration(String label, {String? suffixText}) {
    return InputDecoration(
      labelText: label,
      suffixText: suffixText,
      isDense: true,
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: AppRadii.controlBorder,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadii.controlBorder,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadii.controlBorder,
        borderSide: const BorderSide(color: AppColors.navy, width: 1.4),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.pillBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? activeColor.withValues(alpha: 0.14) : AppColors.background,
          borderRadius: AppRadii.pillBorder,
          border: Border.all(
            color: selected ? activeColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: selected ? activeColor : AppColors.slate,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _BannerBox extends StatelessWidget {
  const _BannerBox({
    required this.icon,
    required this.color,
    required this.background,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.controlBorder,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: AppTypography.caption.copyWith(color: AppColors.navy),
            ),
          ),
        ],
      ),
    );
  }
}
