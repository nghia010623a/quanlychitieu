import 'package:flutter/material.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../auth/data/repositories/AuthRepo.dart';
import '../data/admin_repository.dart';
import 'admin_formatters.dart';
import 'widgets/admin_categories_section.dart';
import 'widgets/admin_groups_section.dart';
import 'widgets/admin_overview_section.dart';
import 'widgets/admin_reports_section.dart';
import 'widgets/admin_transactions_section.dart';
import 'widgets/admin_users_section.dart';
import 'widgets/admin_withdrawals_section.dart';

class _AdminNavItem {
  const _AdminNavItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final int index;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _navItems = <_AdminNavItem>[
  _AdminNavItem(
    index: 0,
    label: 'Tổng quan',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
  ),
  _AdminNavItem(
    index: 1,
    label: 'Người dùng',
    icon: Icons.people_outline_rounded,
    selectedIcon: Icons.people_rounded,
  ),
  _AdminNavItem(
    index: 2,
    label: 'Giao dịch',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
  ),
  _AdminNavItem(
    index: 3,
    label: 'Rút quỹ',
    icon: Icons.account_balance_outlined,
    selectedIcon: Icons.account_balance_rounded,
  ),
  _AdminNavItem(
    index: 4,
    label: 'Quỹ nhóm',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
  ),
  _AdminNavItem(
    index: 5,
    label: 'Danh mục',
    icon: Icons.category_outlined,
    selectedIcon: Icons.category_rounded,
  ),
  _AdminNavItem(
    index: 6,
    label: 'Báo cáo',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart_rounded,
  ),
];

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    required this.repository,
    required this.authRepo,
    super.key,
  });

  final AdminRepository repository;
  final AuthRepo authRepo;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  // Section selection
  int _selectedSection = 0;

  // Overview
  AdminOverview? _overview;
  bool _overviewLoading = true;
  Object? _overviewError;

  // Users
  final _userSearchController = TextEditingController();
  AdminUsersPage? _usersPage;
  bool _usersLoading = false;
  bool _usersUpdating = false;
  Object? _usersError;
  String _userStatusFilter = 'ALL';
  String _userRoleFilter = 'ALL';
  int _userPage = 0;

  // Transactions
  final _txSearchController = TextEditingController();
  AdminTransactionsPage? _transactionsPage;
  bool _txLoading = false;
  Object? _txError;
  String _txTypeFilter = 'ALL';
  String _txStatusFilter = 'ALL';
  DateTime? _txFromDate;
  DateTime? _txToDate;
  int _txPage = 0;

  // Withdrawals
  List<AdminWithdrawalItem>? _withdrawals;
  bool _withdrawalsLoading = false;
  Object? _withdrawalsError;
  String _withdrawalStatusFilter = 'PENDING';

  // Groups
  final _groupSearchController = TextEditingController();
  List<AdminGroupItem>? _groups;
  bool _groupsLoading = false;
  Object? _groupsError;
  String _groupStatusFilter = 'ALL';

  // Categories
  List<AdminCategoryItem>? _categories;
  bool _categoriesLoading = false;
  Object? _categoriesError;

  // Reports
  AdminReportData? _report;
  bool _reportLoading = false;
  Object? _reportError;
  DateTime? _reportFrom;
  DateTime? _reportTo;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    _txSearchController.dispose();
    _groupSearchController.dispose();
    super.dispose();
  }

  void _selectSection(int index) {
    setState(() => _selectedSection = index);
    switch (index) {
      case 0:
        _loadOverview();
      case 1:
        if (_usersPage == null) _loadUsers(initial: true);
      case 2:
        if (_transactionsPage == null) _loadTransactions();
      case 3:
        if (_withdrawals == null) _loadWithdrawals();
      case 4:
        if (_groups == null) _loadGroups();
      case 5:
        if (_categories == null) _loadCategories();
      case 6:
        if (_report == null) _loadReport();
    }
  }

  Future<void> _refreshCurrentSection() async {
    switch (_selectedSection) {
      case 0:
        await _loadOverview();
      case 1:
        await _loadUsers();
      case 2:
        await _loadTransactions();
      case 3:
        await _loadWithdrawals();
      case 4:
        await _loadGroups();
      case 5:
        await _loadCategories();
      case 6:
        await _loadReport();
    }
  }

  Future<void> _loadOverview() async {
    setState(() {
      _overviewLoading = _overview == null;
      _overviewError = null;
    });
    try {
      final result = await widget.repository.getOverview();
      if (mounted) setState(() => _overview = result);
    } catch (error) {
      if (mounted) setState(() => _overviewError = error);
    } finally {
      if (mounted) setState(() => _overviewLoading = false);
    }
  }

  Future<void> _loadUsers({bool initial = false}) async {
    setState(() {
      _usersLoading = initial || _usersPage == null;
      _usersError = null;
    });
    try {
      final result = await widget.repository.getUsers(
        query: _userSearchController.text,
        status: _userStatusFilter,
        role: _userRoleFilter,
        page: _userPage,
      );
      if (mounted) setState(() => _usersPage = result);
    } catch (error) {
      if (mounted) setState(() => _usersError = error);
    } finally {
      if (mounted) setState(() => _usersLoading = false);
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _txLoading = true;
      _txError = null;
    });
    try {
      final result = await widget.repository.getTransactions(
        query: _txSearchController.text,
        type: _txTypeFilter,
        status: _txStatusFilter,
        from: _txFromDate,
        to: _txToDate,
        page: _txPage,
      );
      if (mounted) setState(() => _transactionsPage = result);
    } catch (error) {
      if (mounted) setState(() => _txError = error);
    } finally {
      if (mounted) setState(() => _txLoading = false);
    }
  }

  Future<void> _loadWithdrawals() async {
    setState(() {
      _withdrawalsLoading = true;
      _withdrawalsError = null;
    });
    try {
      final result = await widget.repository.getWithdrawals(
        status: _withdrawalStatusFilter,
      );
      if (mounted) setState(() => _withdrawals = result);
    } catch (error) {
      if (mounted) setState(() => _withdrawalsError = error);
    } finally {
      if (mounted) setState(() => _withdrawalsLoading = false);
    }
  }

  Future<void> _loadGroups() async {
    setState(() {
      _groupsLoading = true;
      _groupsError = null;
    });
    try {
      final result = await widget.repository.getGroups(
        query: _groupSearchController.text,
        status: _groupStatusFilter,
      );
      if (mounted) setState(() => _groups = result);
    } catch (error) {
      if (mounted) setState(() => _groupsError = error);
    } finally {
      if (mounted) setState(() => _groupsLoading = false);
    }
  }

  Future<void> _loadCategories() async {
    setState(() {
      _categoriesLoading = true;
      _categoriesError = null;
    });
    try {
      final result = await widget.repository.getCategories();
      if (mounted) setState(() => _categories = result);
    } catch (error) {
      if (mounted) setState(() => _categoriesError = error);
    } finally {
      if (mounted) setState(() => _categoriesLoading = false);
    }
  }

  Future<void> _loadReport() async {
    setState(() {
      _reportLoading = true;
      _reportError = null;
    });
    try {
      final result = await widget.repository.getReports(
        from: _reportFrom,
        to: _reportTo,
      );
      if (mounted) setState(() => _report = result);
    } catch (error) {
      if (mounted) setState(() => _reportError = error);
    } finally {
      if (mounted) setState(() => _reportLoading = false);
    }
  }

  // --- User Actions ---

  Future<void> _openUserDetail(AdminUser user) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final detail = await widget.repository.getUserDetail(user.userId);
      if (!mounted) return;
      Navigator.of(context).pop();
      final currentAdminId = widget.authRepo.authSession.currentUser?.userId;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AdminUserDetailDialog(
          detail: detail,
          isSelf: currentAdminId == detail.userId,
          onChangeStatus: () {
            Navigator.of(dialogContext).pop();
            _changeUserStatus(user);
          },
          onChangeRole: () {
            Navigator.of(dialogContext).pop();
            _changeUserRole(user);
          },
          onRevokeSessions: () {
            Navigator.of(dialogContext).pop();
            _revokeSessions(user);
          },
        ),
      );
    } catch (error) {
      if (mounted) {
        Navigator.of(context).pop();
        _showMessage(_errorText(error), isError: true);
      }
    }
  }

  Future<void> _changeUserStatus(AdminUser user) async {
    const options = <String>['ACTIVE', 'LOCKED', 'DISABLED'];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Trạng thái tài khoản @${user.nickname}'),
        children: [
          for (final status in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, status),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AdminFmt.userStatusColor(status),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(AdminFmt.userStatusLabel(status)),
                  const Spacer(),
                  if (status == user.status)
                    const Icon(Icons.check_rounded, color: AppColors.success),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == user.status || !mounted) return;

    final confirmed = await showAppDialog(
      context,
      icon: Icons.manage_accounts_rounded,
      iconColor: AppColors.warningText,
      iconBackgroundColor: AppColors.travelSurface,
      title: 'Xác nhận đổi trạng thái',
      message:
          'Chuyển tài khoản @${user.nickname} sang trạng thái “${AdminFmt.userStatusLabel(selected)}”?${selected != 'ACTIVE' ? '\nCác phiên đăng nhập hiện tại sẽ bị thu hồi.' : ''}',
      confirmLabel: 'Xác nhận',
      confirmBackgroundColor: AppColors.navy,
      cancelLabel: 'Hủy',
    );
    if (!confirmed) return;

    setState(() => _usersUpdating = true);
    try {
      await widget.repository.updateStatus(user.userId, selected);
      await _loadUsers();
      _loadOverview();
      if (mounted) _showMessage('Đã cập nhật trạng thái tài khoản.');
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    } finally {
      if (mounted) setState(() => _usersUpdating = false);
    }
  }

  Future<void> _changeUserRole(AdminUser user) async {
    const roles = <String>['USER', 'ADMIN'];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Phân quyền @${user.nickname}'),
        children: [
          for (final role in roles)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, role),
              child: Row(
                children: [
                  Icon(
                    role == 'ADMIN'
                        ? Icons.admin_panel_settings_rounded
                        : Icons.person_outline_rounded,
                    size: 18,
                    color: AdminFmt.userRoleColor(role),
                  ),
                  const SizedBox(width: 10),
                  Text(AdminFmt.userRoleLabel(role)),
                  const Spacer(),
                  if (role == user.role)
                    const Icon(Icons.check_rounded, color: AppColors.success),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == user.role || !mounted) return;

    final confirmed = await showAppDialog(
      context,
      icon: Icons.shield_outlined,
      iconColor: const Color(0xFF28559A),
      iconBackgroundColor: AppColors.primarySurface,
      title: 'Xác nhận phân quyền',
      message:
          'Đổi vai trò của @${user.nickname} thành “${AdminFmt.userRoleLabel(selected)}”?',
      confirmLabel: 'Cập nhật vai trò',
      confirmBackgroundColor: AppColors.navy,
      cancelLabel: 'Hủy',
    );
    if (!confirmed) return;

    setState(() => _usersUpdating = true);
    try {
      await widget.repository.updateRole(user.userId, selected);
      await _loadUsers();
      _loadOverview();
      if (mounted) _showMessage('Đã cập nhật vai trò tài khoản.');
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    } finally {
      if (mounted) setState(() => _usersUpdating = false);
    }
  }

  Future<void> _revokeSessions(AdminUser user) async {
    final confirmed = await showAppDialog(
      context,
      icon: Icons.phonelink_erase_rounded,
      iconColor: AppColors.danger,
      iconBackgroundColor: AppColors.dangerSurface,
      title: 'Thu hồi phiên đăng nhập',
      message:
          'Đăng xuất toàn bộ thiết bị đang giữ refresh token của @${user.nickname}?',
      confirmLabel: 'Thu hồi tất cả',
      confirmBackgroundColor: AppColors.danger,
      cancelLabel: 'Hủy',
    );
    if (!confirmed) return;

    setState(() => _usersUpdating = true);
    try {
      final count = await widget.repository.revokeUserSessions(user.userId);
      if (mounted) {
        _showMessage('Đã thu hồi $count phiên đăng nhập đang hoạt động.');
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    } finally {
      if (mounted) setState(() => _usersUpdating = false);
    }
  }

  // --- Transaction Actions ---

  void _inspectTransaction(AdminTransactionItem item) {
    showDialog<void>(
      context: context,
      builder: (_) => AdminTransactionDetailDialog(item: item),
    );
  }

  // --- Withdrawal Actions ---

  Future<void> _decideWithdrawal(
    AdminWithdrawalItem item,
    bool approved,
  ) async {
    final result = await showDialog<({bool confirmed, String note})>(
      context: context,
      builder: (_) => _WithdrawalDecisionDialog(item: item, approved: approved),
    );
    if (result == null || !result.confirmed) return;
    final note = result.note.trim();

    try {
      await widget.repository.decideWithdrawal(
        item.withdrawalId,
        approved: approved,
        note: note.isEmpty ? null : note,
      );
      await _loadWithdrawals();
      _loadOverview();
      if (mounted) {
        _showMessage(
          approved
              ? 'Đã phê duyệt yêu cầu rút quỹ.'
              : 'Đã từ chối yêu cầu rút quỹ.',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  // --- Group Actions ---

  Future<void> _toggleGroupStatus(AdminGroupItem group) async {
    final nextStatus = group.status == 'ACTIVE' ? 'CLOSED' : 'ACTIVE';
    final isClosing = nextStatus == 'CLOSED';
    final confirmed = await showAppDialog(
      context,
      icon: isClosing ? Icons.lock_outline_rounded : Icons.lock_open_rounded,
      iconColor: isClosing ? AppColors.danger : AppColors.success,
      iconBackgroundColor:
          isClosing ? AppColors.dangerSurface : AppColors.primarySurface,
      title: isClosing ? 'Đóng quỹ nhóm?' : 'Mở lại quỹ nhóm?',
      message: isClosing
          ? 'Đóng quỹ “${group.groupName}”? Thành viên sẽ không thể tiếp tục giao dịch trên quỹ đã đóng.'
          : 'Kích hoạt lại quỹ “${group.groupName}”?',
      confirmLabel: isClosing ? 'Đóng quỹ' : 'Mở lại',
      confirmBackgroundColor: isClosing ? AppColors.danger : AppColors.success,
      cancelLabel: 'Hủy',
    );
    if (!confirmed) return;
    try {
      await widget.repository.updateGroupStatus(group.groupId, nextStatus);
      await _loadGroups();
      _loadOverview();
      if (mounted) _showMessage('Đã cập nhật trạng thái quỹ nhóm.');
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  // --- Category Actions ---

  Future<void> _openCategoryDialog([AdminCategoryItem? existing]) async {
    final result = await showDialog<({String name, String type})>(
      context: context,
      builder: (_) => _CategoryEditorDialog(existing: existing),
    );
    if (result == null || result.name.trim().isEmpty) return;
    final name = result.name.trim();
    final type = result.type;

    try {
      if (existing == null) {
        await widget.repository.createCategory(name, type);
        if (mounted) _showMessage('Đã tạo danh mục mặc định.');
      } else {
        await widget.repository.updateCategory(existing.id, name, type);
        if (mounted) _showMessage('Đã cập nhật danh mục.');
      }
      await _loadCategories();
      _loadOverview();
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  Future<void> _deleteCategory(AdminCategoryItem item) async {
    final confirmed = await showAppDialog(
      context,
      icon: Icons.delete_outline_rounded,
      iconColor: AppColors.danger,
      iconBackgroundColor: AppColors.dangerSurface,
      title: 'Xóa danh mục “${item.name}”?',
      message:
          'Các giao dịch đang gắn danh mục này sẽ chuyển về chưa phân loại.',
      confirmLabel: 'Xóa danh mục',
      confirmBackgroundColor: AppColors.danger,
      cancelLabel: 'Hủy',
    );
    if (!confirmed) return;
    try {
      await widget.repository.deleteCategory(item.id);
      await _loadCategories();
      _loadOverview();
      if (mounted) _showMessage('Đã xóa danh mục.');
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  // --- Shared Helpers ---

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.dangerDark : AppColors.success,
      ),
    );
  }

  String _errorText(Object error) =>
      error is ApiException ? error.message : error.toString();

  Future<void> _logout() async {
    await widget.authRepo.logout();
    if (!mounted) return;
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  void _openUserApp() {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 980;
        final isTablet = width >= 660 && width < 980;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          drawer: (!isDesktop && !isTablet) ? _buildDrawer() : null,
          body: Row(
            children: [
              if (isDesktop) _buildSidebar(),
              if (isTablet) _buildRail(),
              Expanded(
                child: Column(
                  children: [
                    _buildTopBar(showMenuButton: !isDesktop && !isTablet),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: _refreshCurrentSection,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                              children: [_buildActiveSection()],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar:
              (!isDesktop && !isTablet) ? _buildMobileBottomBar() : null,
        );
      },
    );
  }

  Widget _buildTopBar({required bool showMenuButton}) {
    final currentUser = widget.authRepo.authSession.currentUser;
    final pendingCount = _overview?.pendingWithdrawals ?? 0;

    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (showMenuButton) ...[
              IconButton(
                tooltip: 'Menu quản trị',
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                icon: const Icon(Icons.menu_rounded, color: AppColors.navy),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                _navItems[_selectedSection].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (pendingCount > 0 && _selectedSection != 3) ...[
              TextButton.icon(
                onPressed: () => _selectSection(3),
                icon: const Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                  color: AppColors.warningText,
                ),
                label: Text(
                  '$pendingCount rút quỹ',
                  style: const TextStyle(
                    color: AppColors.warningText,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
            IconButton(
              tooltip: 'Làm mới',
              onPressed: _refreshCurrentSection,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.slate),
            ),
            if (showMenuButton && currentUser != null)
              IconButton(
                tooltip: 'Đăng xuất',
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: AppColors.navy),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    final currentUser = widget.authRepo.authSession.currentUser;
    final pendingCount = _overview?.pendingWithdrawals ?? 0;

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Color(0xFF28559A),
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keepoo Admin',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                          ),
                        ),
                        Text(
                          'Operations Console',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                children: [
                  for (final item in _navItems)
                    _SidebarTile(
                      item: item,
                      selected: _selectedSection == item.index,
                      badgeCount: item.index == 3 ? pendingCount : 0,
                      onTap: () => _selectSection(item.index),
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  if (currentUser != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primarySurface,
                            foregroundColor: AppColors.navy,
                            child: Text(
                              currentUser.nickname.isEmpty
                                  ? 'A'
                                  : currentUser.nickname[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  currentUser.fullName.isEmpty
                                      ? currentUser.nickname
                                      : currentUser.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.navy,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  '@${currentUser.nickname}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openUserApp,
                      icon: const Icon(Icons.home_outlined, size: 17),
                      label: const Text('Về ứng dụng'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _logout,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: const Text('Đăng xuất'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRail() {
    final pendingCount = _overview?.pendingWithdrawals ?? 0;
    return NavigationRail(
      selectedIndex: _selectedSection,
      onDestinationSelected: _selectSection,
      backgroundColor: AppColors.white,
      labelType: NavigationRailLabelType.all,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.admin_panel_settings_rounded,
            color: Color(0xFF28559A),
          ),
        ),
      ),
      trailing: Expanded(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Về ứng dụng',
                  onPressed: _openUserApp,
                  icon: const Icon(Icons.home_outlined),
                ),
                IconButton(
                  tooltip: 'Đăng xuất',
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                ),
              ],
            ),
          ),
        ),
      ),
      destinations: [
        for (final item in _navItems)
          NavigationRailDestination(
            icon: item.index == 3 && pendingCount > 0
                ? Badge(
                    label: Text('$pendingCount'),
                    child: Icon(item.icon),
                  )
                : Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon),
            label: Text(item.label),
          ),
      ],
    );
  }

  Widget _buildDrawer() {
    final pendingCount = _overview?.pendingWithdrawals ?? 0;
    return Drawer(
      backgroundColor: AppColors.white,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: Color(0xFF28559A),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Keepoo Admin',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final item in _navItems)
                    _SidebarTile(
                      item: item,
                      selected: _selectedSection == item.index,
                      badgeCount: item.index == 3 ? pendingCount : 0,
                      onTap: () {
                        Navigator.of(context).pop();
                        _selectSection(item.index);
                      },
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Về ứng dụng'),
              onTap: _openUserApp,
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
              title: const Text(
                'Đăng xuất',
                style: TextStyle(color: AppColors.danger),
              ),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBottomBar() {
    final pendingCount = _overview?.pendingWithdrawals ?? 0;
    final bottomIndex = _selectedSection <= 3 ? _selectedSection : 4;

    return NavigationBar(
      selectedIndex: bottomIndex,
      onDestinationSelected: (index) {
        if (index < 4) {
          _selectSection(index);
        } else {
          _showMoreSectionsSheet();
        }
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Tổng quan',
        ),
        const NavigationDestination(
          icon: Icon(Icons.people_outline_rounded),
          selectedIcon: Icon(Icons.people_rounded),
          label: 'Người dùng',
        ),
        const NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'Giao dịch',
        ),
        NavigationDestination(
          icon: pendingCount > 0
              ? Badge(
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.account_balance_outlined),
                )
              : const Icon(Icons.account_balance_outlined),
          selectedIcon: const Icon(Icons.account_balance_rounded),
          label: 'Rút quỹ',
        ),
        const NavigationDestination(
          icon: Icon(Icons.apps_rounded),
          label: 'Khác',
        ),
      ],
    );
  }

  void _showMoreSectionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in _navItems.where((e) => e.index >= 4))
                ListTile(
                  leading: Icon(
                    _selectedSection == item.index
                        ? item.selectedIcon
                        : item.icon,
                    color: _selectedSection == item.index
                        ? const Color(0xFF28559A)
                        : AppColors.slate,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      fontWeight: _selectedSection == item.index
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: AppColors.navy,
                    ),
                  ),
                  trailing: _selectedSection == item.index
                      ? const Icon(Icons.check_rounded, color: AppColors.success)
                      : null,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _selectSection(item.index);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSection() {
    switch (_selectedSection) {
      case 0:
        if (_overviewLoading && _overview == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tải tổng quan...'),
          );
        }
        if (_overviewError != null && _overview == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được dữ liệu tổng quan',
              subtitle: _errorText(_overviewError!),
              onAction: _loadOverview,
            ),
          );
        }
        if (_overview == null) return const SizedBox.shrink();
        return AdminOverviewSection(
          overview: _overview!,
          onNavigateSection: _selectSection,
          onInspectTransaction: _inspectTransaction,
        );

      case 1:
        return AdminUsersSection(
          data: _usersPage,
          loading: _usersLoading,
          updating: _usersUpdating,
          errorText: _usersError == null ? null : _errorText(_usersError!),
          searchController: _userSearchController,
          statusFilter: _userStatusFilter,
          roleFilter: _userRoleFilter,
          currentAdminUserId: widget.authRepo.authSession.currentUser?.userId,
          onSearch: () {
            setState(() => _userPage = 0);
            _loadUsers();
          },
          onStatusFilterChanged: (status) {
            setState(() {
              _userStatusFilter = status;
              _userPage = 0;
            });
            _loadUsers();
          },
          onRoleFilterChanged: (role) {
            setState(() {
              _userRoleFilter = role;
              _userPage = 0;
            });
            _loadUsers();
          },
          onPageChanged: (page) {
            setState(() => _userPage = page);
            _loadUsers();
          },
          onOpenDetail: _openUserDetail,
          onChangeStatus: _changeUserStatus,
          onChangeRole: _changeUserRole,
          onRevokeSessions: _revokeSessions,
          onRetry: () => _loadUsers(initial: true),
        );

      case 2:
        if (_txLoading && _transactionsPage == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tải giao dịch...'),
          );
        }
        if (_txError != null && _transactionsPage == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được giao dịch',
              subtitle: _errorText(_txError!),
              onAction: _loadTransactions,
            ),
          );
        }
        if (_transactionsPage == null) return const SizedBox.shrink();
        return AdminTransactionsSection(
          data: _transactionsPage!,
          searchController: _txSearchController,
          typeFilter: _txTypeFilter,
          statusFilter: _txStatusFilter,
          fromDate: _txFromDate,
          toDate: _txToDate,
          onSearch: () {
            setState(() => _txPage = 0);
            _loadTransactions();
          },
          onTypeChanged: (v) {
            setState(() {
              _txTypeFilter = v;
              _txPage = 0;
            });
            _loadTransactions();
          },
          onStatusChanged: (v) {
            setState(() {
              _txStatusFilter = v;
              _txPage = 0;
            });
            _loadTransactions();
          },
          onPickFromDate: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _txFromDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (d != null) {
              setState(() {
                _txFromDate = d;
                _txPage = 0;
              });
              _loadTransactions();
            }
          },
          onPickToDate: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _txToDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (d != null) {
              setState(() {
                _txToDate = d;
                _txPage = 0;
              });
              _loadTransactions();
            }
          },
          onClearDates: () {
            setState(() {
              _txFromDate = null;
              _txToDate = null;
              _txPage = 0;
            });
            _loadTransactions();
          },
          onPageChanged: (page) {
            setState(() => _txPage = page);
            _loadTransactions();
          },
          onInspectTransaction: _inspectTransaction,
        );

      case 3:
        if (_withdrawalsLoading && _withdrawals == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tải yêu cầu rút quỹ...'),
          );
        }
        if (_withdrawalsError != null && _withdrawals == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được yêu cầu rút quỹ',
              subtitle: _errorText(_withdrawalsError!),
              onAction: _loadWithdrawals,
            ),
          );
        }
        return AdminWithdrawalsSection(
          items: _withdrawals ?? const [],
          statusFilter: _withdrawalStatusFilter,
          onStatusFilterChanged: (status) {
            setState(() => _withdrawalStatusFilter = status);
            _loadWithdrawals();
          },
          onDecide: _decideWithdrawal,
          onCopied: () => _showMessage('Đã sao chép số tài khoản.'),
        );

      case 4:
        if (_groupsLoading && _groups == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tải quỹ nhóm...'),
          );
        }
        if (_groupsError != null && _groups == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được danh sách quỹ nhóm',
              subtitle: _errorText(_groupsError!),
              onAction: _loadGroups,
            ),
          );
        }
        return AdminGroupsSection(
          groups: _groups ?? const [],
          searchController: _groupSearchController,
          statusFilter: _groupStatusFilter,
          onSearch: _loadGroups,
          onStatusFilterChanged: (status) {
            setState(() => _groupStatusFilter = status);
            _loadGroups();
          },
          onToggleStatus: _toggleGroupStatus,
        );

      case 5:
        if (_categoriesLoading && _categories == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tải danh mục...'),
          );
        }
        if (_categoriesError != null && _categories == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được danh mục',
              subtitle: _errorText(_categoriesError!),
              onAction: _loadCategories,
            ),
          );
        }
        return AdminCategoriesSection(
          categories: _categories ?? const [],
          onCreate: () => _openCategoryDialog(),
          onEdit: (item) => _openCategoryDialog(item),
          onDelete: _deleteCategory,
        );

      case 6:
      default:
        if (_reportLoading && _report == null) {
          return const SizedBox(
            height: 300,
            child: AppStateView.loading(title: 'Đang tổng hợp báo cáo...'),
          );
        }
        if (_reportError != null && _report == null) {
          return SizedBox(
            height: 320,
            child: AppStateView.error(
              title: 'Không tải được báo cáo',
              subtitle: _errorText(_reportError!),
              onAction: _loadReport,
            ),
          );
        }
        if (_report == null) return const SizedBox.shrink();
        return AdminReportsSection(
          report: _report!,
          fromDate: _reportFrom,
          toDate: _reportTo,
          onPickFrom: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _reportFrom ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (d != null) setState(() => _reportFrom = d);
          },
          onPickTo: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _reportTo ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (d != null) setState(() => _reportTo = d);
          },
          onApplyPreset: (from, to) {
            setState(() {
              _reportFrom = from;
              _reportTo = to;
            });
            _loadReport();
          },
          onRefresh: _loadReport,
        );
    }
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
  });

  final _AdminNavItem item;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.primarySurface : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected ? const Color(0xFF28559A) : AppColors.slate,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? AppColors.navy : AppColors.slate,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warningText,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WithdrawalDecisionDialog extends StatefulWidget {
  const _WithdrawalDecisionDialog({
    required this.item,
    required this.approved,
  });

  final AdminWithdrawalItem item;
  final bool approved;

  @override
  State<_WithdrawalDecisionDialog> createState() =>
      _WithdrawalDecisionDialogState();
}

class _WithdrawalDecisionDialogState extends State<_WithdrawalDecisionDialog> {
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final approved = widget.approved;
    return AlertDialog(
      title: Text(
        approved
            ? 'Duyệt rút quỹ #${item.withdrawalId}'
            : 'Từ chối rút quỹ #${item.withdrawalId}',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            approved
                ? 'Xác nhận đã chuyển ${AdminFmt.vnd(item.amount)} đến ${item.bankName} (${item.accountNumber}) và trừ số dư quỹ?'
                : 'Từ chối yêu cầu rút ${AdminFmt.vnd(item.amount)} của quỹ ${item.groupName}?',
            style: const TextStyle(color: AppColors.slate, fontSize: 13.5),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: approved
                  ? 'Mã giao dịch / ghi chú (tùy chọn)'
                  : 'Lý do từ chối (tùy chọn)',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (confirmed: true, note: _noteController.text),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: approved ? AppColors.success : AppColors.danger,
            foregroundColor: AppColors.white,
          ),
          child: Text(approved ? 'Đã chuyển & duyệt' : 'Từ chối'),
        ),
      ],
    );
  }
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({this.existing});

  final AdminCategoryItem? existing;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _controller;
  late String _type;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.existing?.name ?? '');
    _type = widget.existing?.type ?? 'EXPENSE';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? 'Thêm danh mục mặc định'
            : 'Chỉnh sửa danh mục',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Tên danh mục',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(
              labelText: 'Loại danh mục',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'EXPENSE', child: Text('Chi tiêu')),
              DropdownMenuItem(value: 'INCOME', child: Text('Thu nhập')),
            ],
            onChanged: (value) => setState(() => _type = value ?? _type),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (name: _controller.text, type: _type),
          ),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
