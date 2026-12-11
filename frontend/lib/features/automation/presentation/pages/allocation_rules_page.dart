import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_date_time.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_page_bar.dart';
import '../../../../core/widgets/app_segmented_tabs.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../../../core/widgets/app_toggle.dart';
import '../../../wallets/domain/entities/wallet.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../data/datasources/allocation_rule_data_source.dart';
import '../../data/models/allocation_models.dart';

/// Settings screen for Auto-Allocation Rules & Allocation Execution History.
class AllocationRulesPage extends StatefulWidget {
  const AllocationRulesPage({
    required this.dataSource,
    required this.walletRepository,
    this.showBackButton = true,
    super.key,
  });

  final AllocationRuleDataSource dataSource;
  final WalletRepository walletRepository;
  final bool showBackButton;

  @override
  State<AllocationRulesPage> createState() => _AllocationRulesPageState();
}

class _AllocationRulesPageState extends State<AllocationRulesPage> {
  int _tabIndex = 0; // 0 = Quy tắc, 1 = Lịch sử
  bool _isLoading = true;
  String? _errorMessage;
  List<AllocationRuleModel> _rules = const [];
  List<AllocationLogModel> _logs = const [];
  List<TargetFundOptionModel> _targetFunds = const [];
  List<WalletEntity> _personalWallets = const [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        widget.dataSource.fetchRules(),
        widget.dataSource.fetchLogs(),
        widget.dataSource.fetchTargetFunds(),
        widget.walletRepository.fetchWallets(),
      ]);
      if (!mounted) return;
      setState(() {
        _rules = results[0] as List<AllocationRuleModel>;
        _logs = results[1] as List<AllocationLogModel>;
        _targetFunds = results[2] as List<TargetFundOptionModel>;
        _personalWallets = (results[3] as WalletListSummary).wallets;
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

  Future<void> _toggleRule(AllocationRuleModel rule, bool nextActive) async {
    try {
      await widget.dataSource.toggleRule(rule.ruleId, nextActive);
      if (!mounted) return;
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _deleteRule(AllocationRuleModel rule) async {
    final confirmed = await showAppDialog(
      context,
      icon: Icons.delete_outline_rounded,
      iconColor: AppColors.danger,
      iconBackgroundColor: AppColors.shoppingSurface,
      title: 'Xóa quy tắc phân bổ?',
      message:
          'Quy tắc "${rule.ruleName}" sẽ bị xóa. Lịch sử các lần phân bổ trước đó vẫn được lưu giữ.',
      confirmLabel: 'Xóa quy tắc',
      confirmBackgroundColor: AppColors.danger,
      confirmForegroundColor: AppColors.white,
      cancelLabel: 'Hủy',
    );
    if (!confirmed || !mounted) return;

    try {
      await widget.dataSource.deleteRule(rule.ruleId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã xóa quy tắc phân bổ')),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _openEditor({AllocationRuleModel? existing}) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllocationRuleEditorSheet(
        dataSource: widget.dataSource,
        personalWallets: _personalWallets,
        targetFunds: _targetFunds,
        existingRule: existing,
      ),
    );
    if (saved == true && mounted) {
      await _loadAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Đã tạo quy tắc phân bổ tự động!'
                : 'Đã cập nhật quy tắc phân bổ!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      bottomBar: _tabIndex == 0
          ? Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.lg,
              ),
              child: AppButton(
                key: const Key('add_allocation_rule_button'),
                label: '+ Thêm quy tắc phân bổ',
                onPressed: _isLoading ? null : () => _openEditor(),
              ),
            )
          : null,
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
              title: 'Phân bổ thu nhập tự động',
              showBack: widget.showBackButton,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: AppSegmentedTabs(
              labels: const ['Quy tắc', 'Lịch sử phân bổ'],
              selectedIndex: _tabIndex,
              onChanged: (idx) => setState(() => _tabIndex = idx),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const AppStateView.loading();
    }
    if (_errorMessage != null) {
      return AppStateView.error(
        title: 'Không thể tải cấu hình phân bổ',
        subtitle: _errorMessage,
        onAction: _loadAll,
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _loadAll,
      child: _tabIndex == 0 ? _buildRulesList() : _buildLogsList(),
    );
  }

  Widget _buildRulesList() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tự động chia tiền vào các Quỹ', style: AppTypography.cardTitle),
                    const SizedBox(height: 4),
                    Text(
                      'Mỗi khi có giao dịch Thu nhập khớp quy tắc đang bật, hệ thống tự động trích % sang Quỹ/Ví đích và hỗ trợ hoàn tác khi xóa thu nhập gốc.',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_rules.isEmpty)
          AppStateView.empty(
            icon: Icons.account_tree_outlined,
            title: 'Chưa có quy tắc phân bổ nào',
            subtitle:
                'Thiết lập quy tắc để tự động trích lương vào Quỹ Tiết Kiệm hoặc Quỹ Nhóm.',
          )
        else
          ..._rules.map(
            (rule) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _RuleCard(
                rule: rule,
                onToggle: (val) => _toggleRule(rule, val),
                onEdit: () => _openEditor(existing: rule),
                onDelete: () => _deleteRule(rule),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLogsList() {
    if (_logs.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 48),
          AppStateView.empty(
            icon: Icons.history_rounded,
            title: 'Chưa có lịch sử phân bổ',
            subtitle:
                'Khi có giao dịch Thu nhập khớp quy tắc, lịch sử chuyển tiền tự động sẽ hiển thị tại đây.',
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      itemCount: _logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, index) {
        final log = _logs[index];
        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: log.isReversed
                      ? AppColors.progressTrack
                      : AppColors.primarySurface,
                  borderRadius: AppRadii.iconBorder,
                ),
                child: Icon(
                  log.isReversed
                      ? Icons.undo_rounded
                      : Icons.call_split_rounded,
                  color: log.isReversed ? AppColors.slate : AppColors.navy,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(log.ruleName, style: AppTypography.bodySemiBold),
                    const SizedBox(height: 2),
                    Text(
                      '${log.sourceWalletName ?? "Ví nguồn"} → ${log.targetWalletName ?? "Quỹ đích"} (${log.percentage.toStringAsFixed(0)}%)',
                      style: AppTypography.caption,
                    ),
                    if (log.createdAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        AppDateTime.formatFullDate(log.createdAt!),
                        style: AppTypography.captionSmall,
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatVnd(log.allocatedAmount),
                    style: AppTypography.bodySemiBold.copyWith(
                      color: log.isReversed ? AppColors.slate : AppColors.success,
                      decoration:
                          log.isReversed ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: log.isReversed
                          ? AppColors.progressTrack
                          : AppColors.success.withValues(alpha: 0.14),
                      borderRadius: AppRadii.pillBorder,
                    ),
                    child: Text(
                      log.isReversed ? 'Đã hoàn tác' : 'Đã phân bổ',
                      style: AppTypography.captionSmall.copyWith(
                        color:
                            log.isReversed ? AppColors.slate : AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final AllocationRuleModel rule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pctFraction = (rule.totalPercentage / 100).clamp(0.0, 1.0);
    final keepPct = (100 - rule.totalPercentage).clamp(0.0, 100.0);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rule.ruleName, style: AppTypography.cardTitle),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 14,
                          color: AppColors.slate,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Nguồn: ${rule.sourceWalletName}',
                            style: AppTypography.caption,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppToggle(
                value: rule.isActive,
                semanticLabel: 'Bật/tắt ${rule.ruleName}',
                onChanged: onToggle,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadii.pillBorder,
            child: LinearProgressIndicator(
              value: pctFraction,
              minHeight: 7,
              backgroundColor: AppColors.progressTrack,
              valueColor: AlwaysStoppedAnimation<Color>(
                rule.isActive ? AppColors.primary : AppColors.slate,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Phân bổ: ${rule.totalPercentage.toStringAsFixed(0)}%',
                style: AppTypography.captionSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              Text(
                'Giữ lại ví nguồn: ${keepPct.toStringAsFixed(0)}%',
                style: AppTypography.captionSmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: rule.items
                .map(
                  (item) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadii.pillBorder,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      '${item.isGroupWallet ? "👥 " : ""}${item.targetWalletName}: ${item.percentage.toStringAsFixed(0)}%',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Divider(height: 1, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Chỉnh sửa'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: const Icon(Icons.delete_outline_rounded, size: 16),
                label: const Text('Xóa'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DraftAllocationRow {
  _DraftAllocationRow({
    required this.targetWalletId,
    required this.percentage,
  }) : pctController = TextEditingController(
          text: percentage.round().toString(),
        );

  int? targetWalletId;
  double percentage;
  final TextEditingController pctController;

  void dispose() {
    pctController.dispose();
  }
}

class _AllocationRuleEditorSheet extends StatefulWidget {
  const _AllocationRuleEditorSheet({
    required this.dataSource,
    required this.personalWallets,
    required this.targetFunds,
    this.existingRule,
  });

  final AllocationRuleDataSource dataSource;
  final List<WalletEntity> personalWallets;
  final List<TargetFundOptionModel> targetFunds;
  final AllocationRuleModel? existingRule;

  @override
  State<_AllocationRuleEditorSheet> createState() =>
      _AllocationRuleEditorSheetState();
}

class _AllocationRuleEditorSheetState
    extends State<_AllocationRuleEditorSheet> {
  late final TextEditingController _nameController;
  int? _sourceWalletId; // null = mọi ví nhận thu nhập
  bool _isActive = true;
  final List<_DraftAllocationRow> _rows = [];
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRule;
    _nameController = TextEditingController(
      text: existing?.ruleName ?? 'Chia thu nhập tự động',
    );
    _sourceWalletId = existing?.sourceWalletId;
    _isActive = existing?.isActive ?? true;

    if (existing != null && existing.items.isNotEmpty) {
      for (final item in existing.items) {
        _rows.add(
          _DraftAllocationRow(
            targetWalletId: item.targetWalletId,
            percentage: item.percentage,
          ),
        );
      }
    } else {
      final firstTarget = _firstAvailableTargetId();
      _rows.add(
        _DraftAllocationRow(targetWalletId: firstTarget, percentage: 20),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  double get _totalPercentage =>
      _rows.fold<double>(0, (sum, row) => sum + row.percentage);

  bool get _isOverLimit => _totalPercentage > 100.0001;

  int? _firstAvailableTargetId() {
    final used = _rows.map((r) => r.targetWalletId).whereType<int>().toSet();
    for (final fund in widget.targetFunds) {
      if (fund.walletId == _sourceWalletId) continue;
      if (!used.contains(fund.walletId)) return fund.walletId;
    }
    return null;
  }

  void _addRow() {
    final nextId = _firstAvailableTargetId();
    if (nextId == null) {
      setState(() {
        _errorText = 'Không còn Quỹ/Ví đích khả dụng để thêm vào quy tắc.';
      });
      return;
    }
    final remaining = (100 - _totalPercentage).clamp(5, 20).toDouble();
    setState(() {
      _errorText = null;
      _rows.add(
        _DraftAllocationRow(targetWalletId: nextId, percentage: remaining),
      );
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 1) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      _errorText = null;
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_isOverLimit) {
      setState(() {
        _errorText = 'Tổng tỷ lệ phân bổ không được vượt quá 100%';
      });
      return;
    }

    final items = <AllocationRuleItemInput>[];
    final seen = <int>{};
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (row.targetWalletId == null) {
        setState(() {
          _errorText = 'Vui lòng chọn Quỹ/Ví đích cho mục #${i + 1}';
        });
        return;
      }
      if (_sourceWalletId != null && row.targetWalletId == _sourceWalletId) {
        setState(() {
          _errorText = 'Quỹ/Ví đích không được trùng với ví nguồn nhận thu nhập';
        });
        return;
      }
      if (!seen.add(row.targetWalletId!)) {
        setState(() {
          _errorText = 'Không được chọn trùng lặp cùng một Quỹ/Ví đích';
        });
        return;
      }
      if (row.percentage <= 0 || row.percentage > 100) {
        setState(() {
          _errorText = 'Tỷ lệ phân bổ của mỗi quỹ phải từ 1% đến 100%';
        });
        return;
      }
      items.add(
        AllocationRuleItemInput(
          targetWalletId: row.targetWalletId!,
          percentage: row.percentage,
        ),
      );
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final input = UpsertAllocationRuleInput(
      ruleName: _nameController.text.trim(),
      sourceWalletId: _sourceWalletId,
      isActive: _isActive,
      items: items,
    );

    try {
      if (widget.existingRule == null) {
        await widget.dataSource.createRule(input);
      } else {
        await widget.dataSource.updateRule(widget.existingRule!.ruleId, input);
      }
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.9;
    final totalPct = _totalPercentage;
    final remaining = (100 - totalPct).clamp(0, 100);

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
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.existingRule == null
                              ? 'Tạo quy tắc phân bổ mới'
                              : 'Chỉnh sửa quy tắc phân bổ',
                          style: AppTypography.title,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(AppSpacing.page),
                    children: [
                      if (_errorText != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.md),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.shoppingSurface,
                            borderRadius: AppRadii.controlBorder,
                            border: Border.all(
                              color: AppColors.danger.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            _errorText!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              key: const Key('allocation_rule_name_field'),
                              controller: _nameController,
                              decoration: _fieldDecoration('Tên quy tắc'),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<int?>(
                              key: const Key('allocation_source_wallet_dropdown'),
                              initialValue: _sourceWalletId,
                              isExpanded: true,
                              decoration: _fieldDecoration('Ví nhận thu nhập (Nguồn)'),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('Mọi ví nhận thu nhập'),
                                ),
                                ...widget.personalWallets.map(
                                  (w) => DropdownMenuItem<int?>(
                                    value: w.id,
                                    child: Text(w.name),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _sourceWalletId = val;
                                  // Clear any row targeting the newly selected source wallet
                                  for (final r in _rows) {
                                    if (val != null && r.targetWalletId == val) {
                                      r.targetWalletId = null;
                                    }
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Kích hoạt quy tắc ngay',
                                  style: AppTypography.bodyMedium,
                                ),
                                AppToggle(
                                  value: _isActive,
                                  onChanged: (v) =>
                                      setState(() => _isActive = v),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Tổng phân bổ: ${totalPct.toStringAsFixed(0)}% / 100%',
                                  style: AppTypography.bodySemiBold.copyWith(
                                    color: _isOverLimit
                                        ? AppColors.danger
                                        : AppColors.navy,
                                  ),
                                ),
                                Text(
                                  _isOverLimit
                                      ? 'Vượt quá 100%!'
                                      : 'Giữ lại: ${remaining.toStringAsFixed(0)}%',
                                  style: AppTypography.captionSmall.copyWith(
                                    color: _isOverLimit
                                        ? AppColors.danger
                                        : AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            ClipRRect(
                              borderRadius: AppRadii.pillBorder,
                              child: LinearProgressIndicator(
                                value: (totalPct / 100).clamp(0.0, 1.0),
                                minHeight: 8,
                                backgroundColor: AppColors.progressTrack,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _isOverLimit
                                      ? AppColors.danger
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Danh sách Quỹ/Ví đích', style: AppTypography.cardTitle),
                          TextButton.icon(
                            key: const Key('add_target_fund_row_button'),
                            onPressed: _addRow,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Thêm quỹ'),
                          ),
                        ],
                      ),
                      for (var i = 0; i < _rows.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _buildAllocationRowCard(i),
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
                  child: AppButton(
                    key: const Key('save_allocation_rule_button'),
                    label: _isSaving ? 'Đang lưu...' : 'Lưu quy tắc',
                    onPressed: (_isSaving || _isOverLimit) ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAllocationRowCard(int index) {
    final row = _rows[index];
    final availableFunds = widget.targetFunds
        .where((f) => _sourceWalletId == null || f.walletId != _sourceWalletId)
        .toList();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue:
                      availableFunds.any((f) => f.walletId == row.targetWalletId)
                          ? row.targetWalletId
                          : null,
                  isExpanded: true,
                  decoration: _fieldDecoration('Quỹ/Ví đích #${index + 1}'),
                  items: availableFunds
                      .map(
                        (f) => DropdownMenuItem<int>(
                          value: f.walletId,
                          child: Text(
                            '${f.isGroupWallet ? "[Nhóm] " : ""}${f.walletName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      row.targetWalletId = val;
                    });
                  },
                ),
              ),
              if (_rows.length > 1) ...[
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => _removeRow(index),
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: row.percentage.clamp(1.0, 100.0),
                  min: 1,
                  max: 100,
                  divisions: 99,
                  activeColor: AppColors.primary,
                  inactiveColor: AppColors.progressTrack,
                  onChanged: (val) {
                    setState(() {
                      row.percentage = val.roundToDouble();
                      row.pctController.text = row.percentage.round().toString();
                    });
                  },
                ),
              ),
              SizedBox(
                width: 72,
                child: TextField(
                  key: Key('allocation_pct_field_$index'),
                  controller: row.pctController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: _fieldDecoration('%', suffixText: '%'),
                  onChanged: (text) {
                    final parsed = double.tryParse(text.trim());
                    setState(() {
                      row.percentage = (parsed ?? 0).clamp(0.0, 200.0);
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, {String? suffixText}) {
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
