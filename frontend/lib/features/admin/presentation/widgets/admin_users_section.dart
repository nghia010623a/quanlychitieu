import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../data/admin_repository.dart';
import '../admin_formatters.dart';

class AdminUsersSection extends StatelessWidget {
  const AdminUsersSection({
    required this.data,
    required this.loading,
    required this.updating,
    required this.errorText,
    required this.searchController,
    required this.statusFilter,
    required this.roleFilter,
    required this.currentAdminUserId,
    required this.onSearch,
    required this.onStatusFilterChanged,
    required this.onRoleFilterChanged,
    required this.onPageChanged,
    required this.onOpenDetail,
    required this.onChangeStatus,
    required this.onChangeRole,
    required this.onRevokeSessions,
    required this.onRetry,
    super.key,
  });

  final AdminUsersPage? data;
  final bool loading;
  final bool updating;
  final String? errorText;
  final TextEditingController searchController;
  final String statusFilter;
  final String roleFilter;
  final int? currentAdminUserId;
  final VoidCallback onSearch;
  final ValueChanged<String> onStatusFilterChanged;
  final ValueChanged<String> onRoleFilterChanged;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<AdminUser> onOpenDetail;
  final ValueChanged<AdminUser> onChangeStatus;
  final ValueChanged<AdminUser> onChangeRole;
  final ValueChanged<AdminUser> onRevokeSessions;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final pageData = data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AdminSectionHeader(
          title: 'Quản lý người dùng',
          subtitle:
              'Tìm kiếm tài khoản, xem ví/hoạt động, phân quyền và thu hồi phiên đăng nhập.',
        ),
        const SizedBox(height: 16),
        if (pageData != null) ...[
          _buildKpis(pageData),
          const SizedBox(height: 14),
        ],
        _buildFilterCard(),
        const SizedBox(height: 14),
        if (updating) const LinearProgressIndicator(minHeight: 2),
        if (loading && pageData == null)
          const SizedBox(
            height: 260,
            child: AppStateView.loading(title: 'Đang tải danh sách tài khoản...'),
          )
        else if (errorText != null && pageData == null)
          SizedBox(
            height: 300,
            child: AppStateView.error(
              title: 'Không tải được danh sách người dùng',
              subtitle: errorText,
              onAction: onRetry,
            ),
          )
        else if (pageData != null) ...[
          if (pageData.users.isEmpty)
            const SizedBox(
              height: 240,
              child: AppStateView.empty(
                title: 'Không tìm thấy tài khoản phù hợp',
                subtitle: 'Thử thay đổi từ khóa hoặc bộ lọc trạng thái/vai trò.',
                icon: Icons.manage_search_rounded,
              ),
            )
          else ...[
            for (final user in pageData.users)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _UserTile(
                  user: user,
                  isSelf: currentAdminUserId == user.userId,
                  onTap: () => onOpenDetail(user),
                  onChangeStatus: () => onChangeStatus(user),
                  onChangeRole: () => onChangeRole(user),
                  onRevokeSessions: () => onRevokeSessions(user),
                ),
              ),
            const SizedBox(height: 4),
            _buildPagination(pageData),
          ],
        ],
      ],
    );
  }

  Widget _buildKpis(AdminUsersPage pageData) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 760 ? 4 : 2;
        const spacing = 10.0;
        final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        final items = [
          ('Tổng tài khoản', '${pageData.totalUsers}', Icons.people_alt_rounded, AppColors.navy),
          ('Đang hoạt động', '${pageData.activeUsers}', Icons.verified_user_rounded, AppColors.success),
          (
            'Khóa / Vô hiệu',
            '${pageData.lockedUsers + pageData.disabledUsers}',
            Icons.lock_outline_rounded,
            AppColors.warningText,
          ),
          (
            'Quản trị viên',
            '${pageData.adminUsers}',
            Icons.admin_panel_settings_rounded,
            const Color(0xFF28559A),
          ),
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: w,
                child: AdminKpiCard(
                  title: item.$1,
                  value: item.$2,
                  icon: item.$3,
                  accentColor: item.$4,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildFilterCard() {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: InputDecoration(
              hintText: 'Tìm theo tên, @nickname, email hoặc số điện thoại',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (searchController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Xóa tìm kiếm',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        searchController.clear();
                        onSearch();
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    tooltip: 'Tìm kiếm',
                    onPressed: onSearch,
                  ),
                ],
              ),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Trạng thái:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate,
                ),
              ),
              for (final st in const ['ALL', 'ACTIVE', 'LOCKED', 'DISABLED'])
                ChoiceChip(
                  label: Text(AdminFmt.userStatusLabel(st)),
                  selected: statusFilter == st,
                  onSelected: (_) => onStatusFilterChanged(st),
                  selectedColor: AppColors.primarySurface,
                  labelStyle: TextStyle(
                    color: statusFilter == st ? AppColors.navy : AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: statusFilter == st ? AppColors.primary : AppColors.border,
                  ),
                ),
              const SizedBox(width: 8),
              const Text(
                'Vai trò:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate,
                ),
              ),
              for (final r in const ['ALL', 'USER', 'ADMIN'])
                ChoiceChip(
                  label: Text(AdminFmt.userRoleLabel(r)),
                  selected: roleFilter == r,
                  onSelected: (_) => onRoleFilterChanged(r),
                  selectedColor: AppColors.primarySurface,
                  labelStyle: TextStyle(
                    color: roleFilter == r ? AppColors.navy : AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: roleFilter == r ? AppColors.primary : AppColors.border,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(AdminUsersPage pageData) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed:
              pageData.page > 0 ? () => onPageChanged(pageData.page - 1) : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text(
          'Trang ${pageData.totalPages == 0 ? 0 : pageData.page + 1} / ${pageData.totalPages}',
          style: const TextStyle(
            color: AppColors.slate,
            fontWeight: FontWeight.w600,
          ),
        ),
        IconButton(
          onPressed: pageData.page + 1 < pageData.totalPages
              ? () => onPageChanged(pageData.page + 1)
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.isSelf,
    required this.onTap,
    required this.onChangeStatus,
    required this.onChangeRole,
    required this.onRevokeSessions,
  });

  final AdminUser user;
  final bool isSelf;
  final VoidCallback onTap;
  final VoidCallback onChangeStatus;
  final VoidCallback onChangeRole;
  final VoidCallback onRevokeSessions;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: user.role == 'ADMIN'
                ? const Color(0xFFE0ECFF)
                : AppColors.primarySurface,
            foregroundColor: AppColors.navy,
            child: Text(
              (user.nickname.isEmpty ? '?' : user.nickname[0]).toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    if (isSelf) ...[
                      const SizedBox(width: 6),
                      const AdminPillBadge(
                        label: 'Bạn',
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    '@${user.nickname}',
                    if (user.email?.isNotEmpty == true) user.email!,
                    if (user.phone?.isNotEmpty == true) user.phone!,
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.slate, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AdminPillBadge(
                      label: AdminFmt.userStatusLabel(user.status),
                      color: AdminFmt.userStatusColor(user.status),
                    ),
                    AdminPillBadge(
                      label: AdminFmt.userRoleLabel(user.role),
                      color: AdminFmt.userRoleColor(user.role),
                    ),
                    if (user.createdAt != null)
                      Text(
                        'Tham gia: ${AdminFmt.date(user.createdAt)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Tùy chọn',
            onSelected: (value) {
              switch (value) {
                case 'detail':
                  onTap();
                case 'status':
                  onChangeStatus();
                case 'role':
                  onChangeRole();
                case 'revoke':
                  onRevokeSessions();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'detail', child: Text('Xem chi tiết')),
              PopupMenuItem(value: 'status', child: Text('Đổi trạng thái')),
              PopupMenuItem(value: 'role', child: Text('Phân quyền vai trò')),
              PopupMenuItem(
                value: 'revoke',
                child: Text('Thu hồi phiên đăng nhập'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminUserDetailDialog extends StatelessWidget {
  const AdminUserDetailDialog({
    required this.detail,
    required this.isSelf,
    required this.onChangeStatus,
    required this.onChangeRole,
    required this.onRevokeSessions,
    super.key,
  });

  final AdminUserDetail detail;
  final bool isSelf;
  final VoidCallback onChangeStatus;
  final VoidCallback onChangeRole;
  final VoidCallback onRevokeSessions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primarySurface,
                    foregroundColor: AppColors.navy,
                    child: Text(
                      (detail.nickname.isEmpty ? '?' : detail.nickname[0])
                          .toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.displayName,
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '@${detail.nickname} · ID #${detail.userId}',
                          style: const TextStyle(
                            color: AppColors.slate,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      AdminPillBadge(
                        label: AdminFmt.userStatusLabel(detail.status),
                        color: AdminFmt.userStatusColor(detail.status),
                      ),
                      AdminPillBadge(
                        label: AdminFmt.userRoleLabel(detail.role),
                        color: AdminFmt.userRoleColor(detail.role),
                      ),
                      AdminPillBadge(
                        label: '${detail.activeSessions} phiên hoạt động',
                        color: const Color(0xFF28559A),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoGrid(detail: detail),
                  const SizedBox(height: 16),
                  const Text(
                    'Ví cá nhân',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (detail.wallets.isEmpty)
                    const Text(
                      'Người dùng chưa tạo ví cá nhân.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    )
                  else
                    for (final w in detail.wallets)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 18,
                              color: AppColors.navy,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                w.walletName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.navy,
                                ),
                              ),
                            ),
                            Text(
                              AdminFmt.vnd(w.balance),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                  const SizedBox(height: 12),
                  const Text(
                    'Giao dịch gần đây',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (detail.recentTransactions.isEmpty)
                    const Text(
                      'Chưa có giao dịch nào.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    )
                  else
                    for (final tx in detail.recentTransactions)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.description.isEmpty
                                        ? tx.transactionCode
                                        : tx.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '${AdminFmt.txTypeLabel(tx.transactionType)} · ${tx.categoryName} · ${AdminFmt.dateTime(tx.transactionTime)}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AdminFmt.vnd(tx.amount),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AdminFmt.txTypeColor(tx.transactionType),
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: onRevokeSessions,
                    icon: const Icon(Icons.phonelink_erase_rounded, size: 17),
                    label: const Text('Đăng xuất các phiên'),
                  ),
                  if (!isSelf) ...[
                    OutlinedButton.icon(
                      onPressed: onChangeRole,
                      icon: const Icon(Icons.shield_outlined, size: 17),
                      label: const Text('Đổi vai trò'),
                    ),
                    FilledButton.icon(
                      onPressed: onChangeStatus,
                      icon: const Icon(Icons.manage_accounts_rounded, size: 17),
                      label: const Text('Đổi trạng thái'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.detail});

  final AdminUserDetail detail;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Email', detail.email ?? 'Chưa cập nhật'),
      ('Số điện thoại', detail.phone ?? 'Chưa cập nhật'),
      ('Tổng số dư ví', AdminFmt.vnd(detail.totalBalance)),
      ('Số giao dịch', '${detail.transactionCount}'),
      ('Ngày tạo', AdminFmt.dateTime(detail.createdAt)),
      ('Cập nhật cuối', AdminFmt.dateTime(detail.updatedAt)),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    rows[i].$1,
                    style: const TextStyle(
                      color: AppColors.slate,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
