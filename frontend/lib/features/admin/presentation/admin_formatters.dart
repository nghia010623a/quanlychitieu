import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../data/admin_repository.dart';

abstract final class AdminFmt {
  static String vnd(num amount) => CurrencyFormatter.formatVnd(amount);

  static String compactVnd(num amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1e9) {
      return '$sign${(abs / 1e9).toStringAsFixed(1)}B';
    }
    if (abs >= 1e6) {
      return '$sign${(abs / 1e6).toStringAsFixed(1)}M';
    }
    if (abs >= 1e3) {
      return '$sign${(abs / 1e3).toStringAsFixed(0)}K';
    }
    return '$sign${abs.toStringAsFixed(0)}';
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '—';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${AppDateTime.formatFullDate(dt)} · $hh:$mm';
  }

  static String date(DateTime? dt) =>
      dt == null ? '—' : AppDateTime.formatFullDate(dt);

  static String userStatusLabel(String status) => switch (status.toUpperCase()) {
    'ACTIVE' => 'Hoạt động',
    'LOCKED' => 'Đã khóa',
    'DISABLED' => 'Vô hiệu hóa',
    'ALL' => 'Tất cả',
    _ => status,
  };

  static Color userStatusColor(String status) => switch (status.toUpperCase()) {
    'ACTIVE' => AppColors.success,
    'LOCKED' => AppColors.warningText,
    'DISABLED' => AppColors.danger,
    _ => AppColors.slate,
  };

  static String userRoleLabel(String role) => switch (role.toUpperCase()) {
    'ADMIN' => 'Quản trị viên',
    'USER' => 'Người dùng',
    'ALL' => 'Tất cả',
    _ => role,
  };

  static Color userRoleColor(String role) =>
      role.toUpperCase() == 'ADMIN' ? const Color(0xFF28559A) : AppColors.slate;

  static String txTypeLabel(String type) => switch (type.toUpperCase()) {
    'INCOME' => 'Thu nhập',
    'EXPENSE' => 'Chi tiêu',
    'DEPOSIT' => 'Nạp tiền',
    'WITHDRAW' => 'Rút quỹ',
    'TRANSFER' => 'Chuyển ví',
    'GROUP_CONTRIBUTION' => 'Đóng góp quỹ',
    'ALL' => 'Tất cả',
    _ => type,
  };

  static Color txTypeColor(String type) => switch (type.toUpperCase()) {
    'INCOME' || 'DEPOSIT' => AppColors.success,
    'EXPENSE' || 'WITHDRAW' => AppColors.danger,
    'GROUP_CONTRIBUTION' => const Color(0xFF28559A),
    'TRANSFER' => AppColors.warningText,
    _ => AppColors.slate,
  };

  static IconData txTypeIcon(String type) => switch (type.toUpperCase()) {
    'INCOME' || 'DEPOSIT' => Icons.south_west_rounded,
    'EXPENSE' || 'WITHDRAW' => Icons.north_east_rounded,
    'GROUP_CONTRIBUTION' => Icons.groups_rounded,
    'TRANSFER' => Icons.swap_horiz_rounded,
    _ => Icons.receipt_long_rounded,
  };

  static String txStatusLabel(String status) => switch (status.toUpperCase()) {
    'SUCCESS' => 'Thành công',
    'PROCESSING' => 'Đang xử lý',
    'FAILED' => 'Thất bại',
    'CANCELLED' => 'Đã hủy',
    'REVERSED' => 'Đã hoàn tác',
    'ALL' => 'Tất cả',
    _ => status,
  };

  static Color txStatusColor(String status) => switch (status.toUpperCase()) {
    'SUCCESS' => AppColors.success,
    'PROCESSING' => AppColors.warningText,
    'FAILED' => AppColors.danger,
    'CANCELLED' || 'REVERSED' => AppColors.muted,
    _ => AppColors.slate,
  };

  static String txSourceLabel(String source) => switch (source.toUpperCase()) {
    'MANUAL' => 'Thủ công',
    'NLP' => 'AI Trợ lý',
    'OCR' => 'Quét hóa đơn',
    'AUTO_RULE' => 'Phân bổ tự động',
    'PAYOS' => 'PayOS QR',
    'GROUP_WITHDRAWAL' => 'Rút quỹ nhóm',
    _ => source,
  };

  static String withdrawalStatusLabel(String status) =>
      switch (status.toUpperCase()) {
        'PENDING' => 'Chờ duyệt',
        'APPROVED' => 'Đã duyệt',
        'REJECTED' => 'Từ chối',
        'COMPLETED' => 'Hoàn tất',
        'ALL' => 'Tất cả',
        _ => status,
      };

  static Color withdrawalStatusColor(String status) =>
      switch (status.toUpperCase()) {
        'PENDING' => AppColors.warningText,
        'APPROVED' || 'COMPLETED' => AppColors.success,
        'REJECTED' => AppColors.danger,
        _ => AppColors.slate,
      };

  static String groupStatusLabel(String status) => switch (status.toUpperCase()) {
    'ACTIVE' => 'Đang hoạt động',
    'CLOSED' => 'Đã đóng',
    'ALL' => 'Tất cả',
    _ => status,
  };

  static Color groupStatusColor(String status) =>
      status.toUpperCase() == 'ACTIVE' ? AppColors.success : AppColors.muted;
}

class AdminPillBadge extends StatelessWidget {
  const AdminPillBadge({
    required this.label,
    required this.color,
    this.icon,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class AdminKpiCard extends StatelessWidget {
  const AdminKpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.subtitle,
    this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.slate,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AdminSectionHeader extends StatelessWidget {
  const AdminSectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.slate, fontSize: 13),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Interactive dual-bar cashflow chart with gridlines and selected-month detail.
class AdminCashflowChart extends StatefulWidget {
  const AdminCashflowChart({
    required this.series,
    this.title = 'Biểu đồ thu chi theo tháng',
    super.key,
  });

  final List<AdminMonthlyPoint> series;
  final String title;

  @override
  State<AdminCashflowChart> createState() => _AdminCashflowChartState();
}

class _AdminCashflowChartState extends State<AdminCashflowChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant AdminCashflowChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.series.length) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.series.isEmpty) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'Chưa có dữ liệu dòng tiền trong khoảng thời gian này.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      );
    }

    final maxVal = widget.series.fold<double>(1.0, (prev, p) {
      final localMax = p.income > p.expense ? p.income : p.expense;
      return localMax > prev ? localMax : prev;
    });
    final selectedIdx =
        _selectedIndex ?? (widget.series.length - 1).clamp(0, widget.series.length - 1);
    final selected = widget.series[selectedIdx];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                  fontSize: 15,
                ),
              ),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(color: AppColors.success, label: 'Thu'),
                  SizedBox(width: 14),
                  _LegendDot(color: AppColors.dangerBright, label: 'Chi'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                Text(
                  'Tháng ${selected.month}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  'Thu: ${AdminFmt.vnd(selected.income)}',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  'Chi: ${AdminFmt.vnd(selected.expense)}',
                  style: const TextStyle(
                    color: AppColors.dangerDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      AdminFmt.compactVnd(maxVal),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      AdminFmt.compactVnd(maxVal / 2),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 22),
                      child: Text(
                        '0',
                        style: TextStyle(fontSize: 10, color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(height: 1, color: AppColors.border),
                          Container(height: 1, color: AppColors.border),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 22),
                            child: Container(
                              height: 1,
                              color: AppColors.borderStrong,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < widget.series.length; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selectedIndex = i),
                                child: _MonthBarGroup(
                                  point: widget.series[i],
                                  maxValue: maxVal,
                                  isSelected: i == selectedIdx,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthBarGroup extends StatelessWidget {
  const _MonthBarGroup({
    required this.point,
    required this.maxValue,
    required this.isSelected,
  });

  final AdminMonthlyPoint point;
  final double maxValue;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final label = point.month.length >= 7 ? point.month.substring(5) : point.month;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 16),
                      height: (146 * (point.income / maxValue)).clamp(3.0, 146.0),
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 16),
                      height:
                          (146 * (point.expense / maxValue)).clamp(3.0, 146.0),
                      decoration: const BoxDecoration(
                        color: AppColors.dangerBright,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'T$label',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.navy : AppColors.slate,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.slate,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
