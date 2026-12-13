import 'package:flutter/material.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../auth/data/repositories/AuthRepo.dart';
import '../data/admin_repository.dart';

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
  final _searchController = TextEditingController();
  final _transactionSearch = TextEditingController();
  AdminUsersPage? _data;
  Object? _error;
  bool _loading = true;
  bool _updating = false;
  String _status = 'ALL';
  int _page = 0;
  int _selectedSection = 0;
  bool _sectionLoading = false;
  Object? _sectionError;
  dynamic _sectionData;
  int _transactionPage = 0;
  String _transactionType = 'ALL';
  String _transactionStatus = 'ALL';
  DateTime? _reportFrom;
  DateTime? _reportTo;

  @override
  void initState() {
    super.initState();
    _load();
    _loadSection(0);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _transactionSearch.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    setState(() {
      _loading = initial || _data == null;
      _error = null;
    });
    try {
      final result = await widget.repository.getUsers(
        query: _searchController.text,
        status: _status,
        page: _page,
      );
      if (mounted) setState(() => _data = result);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSection(int index) async {
    if (index == 1) return _load();
    setState(() {
      _sectionLoading = true;
      _sectionError = null;
    });
    try {
      final dynamic value = switch (index) {
        0 => await widget.repository.getOverview(),
        2 => await widget.repository.getCategories(),
        3 => await widget.repository.getTransactions(
          query: _transactionSearch.text,
          type: _transactionType,
          status: _transactionStatus,
          page: _transactionPage,
        ),
        4 => await widget.repository.getReports(
          from: _reportFrom,
          to: _reportTo,
        ),
        _ => await widget.repository.getPendingWithdrawals(),
      };
      if (mounted) setState(() => _sectionData = value);
    } catch (error) {
      if (mounted) setState(() => _sectionError = error);
    } finally {
      if (mounted) setState(() => _sectionLoading = false);
    }
  }

  Future<void> _changeStatus(AdminUser user) async {
    final options = <String>['ACTIVE', 'LOCKED', 'DISABLED'];
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Trạng thái tài khoản ${user.nickname}'),
        children: [
          for (final status in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, status),
              child: Row(
                children: [
                  _statusDot(status),
                  const SizedBox(width: 10),
                  Text(_statusLabel(status)),
                  const Spacer(),
                  if (status == user.status)
                    const Icon(Icons.check_rounded, color: AppColors.success),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || selected == user.status) return;
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận thay đổi'),
        content: Text(
          'Chuyển ${user.nickname} sang trạng thái “${_statusLabel(selected)}”?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _updating = true);
    try {
      await widget.repository.updateStatus(user.userId, selected);
      await _load();
      if (mounted) _message('Đã cập nhật trạng thái tài khoản.');
    } catch (error) {
      if (mounted) _message(_errorText(error), isError: true);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  void _message(String message, {bool isError = false}) {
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

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _selectedSection == 1
          ? SafeArea(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                      sliver: SliverList.list(
                        children: [
                          AppPageBar(
                            title: 'Quản trị hệ thống',
                            showBack: false,
                            trailing: IconButton(
                              tooltip: 'Đăng xuất quản trị',
                              onPressed: _logout,
                              icon: const Icon(
                                Icons.logout_rounded,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Quản lý tài khoản người dùng',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Tìm kiếm tài khoản và kiểm soát trạng thái truy cập.',
                            style: TextStyle(color: AppColors.slate),
                          ),
                          const SizedBox(height: 20),
                          if (data != null) _stats(data),
                          const SizedBox(height: 18),
                          _searchAndFilter(),
                          const SizedBox(height: 16),
                          if (_updating)
                            const LinearProgressIndicator(minHeight: 2),
                          if (_loading && data == null)
                            const SizedBox(
                              height: 280,
                              child: AppStateView.loading(
                                title: 'Đang tải tài khoản...',
                              ),
                            )
                          else if (_error != null && data == null)
                            SizedBox(
                              height: 340,
                              child: AppStateView.error(
                                title: 'Không tải được dữ liệu quản trị',
                                subtitle: _errorText(_error!),
                                onAction: _load,
                              ),
                            )
                          else if (data != null) ...[
                            if (data.users.isEmpty)
                              const SizedBox(
                                height: 240,
                                child: AppStateView.empty(
                                  title: 'Không tìm thấy tài khoản',
                                  subtitle: 'Thử đổi từ khóa hoặc bộ lọc.',
                                  icon: Icons.manage_search_rounded,
                                ),
                              )
                            else ...[
                              for (final user in data.users)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _userCard(user),
                                ),
                              _pagination(data),
                            ],
                          ],
                          const SizedBox(height: 10),
                          const Text(
                            'Thay đổi trạng thái sẽ ảnh hưởng đến quyền đăng nhập của tài khoản.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _buildSectionPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedSection,
        onDestinationSelected: (index) {
          setState(() {
            _selectedSection = index;
          });
          _loadSection(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Người dùng',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            label: 'Danh mục',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Giao dịch',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Báo cáo',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            label: 'Rút quỹ',
          ),
        ],
      ),
    );
  }

  Widget _buildSectionPage() {
    final titles = [
      'Tổng quan',
      '',
      'Danh mục',
      'Giao dịch',
      'Báo cáo',
      'Rút quỹ',
    ];
    final title = titles[_selectedSection];
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _loadSection(_selectedSection),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            AppPageBar(
              title: title,
              showBack: false,
              trailing: IconButton(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: AppColors.navy),
              ),
            ),
            const SizedBox(height: 12),
            if (_sectionLoading)
              const SizedBox(height: 260, child: AppStateView.loading()),
            if (_sectionError != null)
              AppStateView.error(
                title: 'Không tải được dữ liệu',
                subtitle: _errorText(_sectionError!),
                onAction: () => _loadSection(_selectedSection),
              ),
            if (!_sectionLoading && _sectionError == null) ...[
              if (_selectedSection == 0) _overviewCards(_sectionData),
              if (_selectedSection == 2) _categoryPanel(_sectionData),
              if (_selectedSection == 3) _transactionPanel(_sectionData),
              if (_selectedSection == 4) _reportPanel(_sectionData),
              if (_selectedSection == 5) _withdrawalPanel(_sectionData),
            ],
          ],
        ),
      ),
    );
  }

  Widget _overviewCards(dynamic data) {
    if (data is! Map) return const SizedBox.shrink();
    final map = data.map((key, value) => MapEntry('$key', value));
    const labels = {
      'users': 'Tài khoản',
      'categories': 'Danh mục',
      'transactions': 'Tổng giao dịch',
      'activeTransactions': 'Giao dịch thành công',
      'totalIncome': 'Tổng thu thành công',
      'totalExpense': 'Tổng chi thành công',
    };
    const icons = {
      'users': Icons.people_alt_outlined,
      'categories': Icons.category_outlined,
      'transactions': Icons.receipt_long_outlined,
      'activeTransactions': Icons.verified_outlined,
      'totalIncome': Icons.south_west_rounded,
      'totalExpense': Icons.north_east_rounded,
    };
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: map.entries
          .map(
            (e) => SizedBox(
              width: 165,
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      icons[e.key] ?? Icons.analytics_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      labels[e.key] ?? e.key,
                      style: const TextStyle(color: AppColors.slate),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.key == 'totalIncome' || e.key == 'totalExpense'
                          ? '${e.value} ₫'
                          : '${e.value}',
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _categoryPanel(dynamic data) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton.icon(
          onPressed: _addCategory,
          icon: const Icon(Icons.add),
          label: const Text('Thêm danh mục'),
        ),
      ),
      const SizedBox(height: 12),
      for (final item in (data as List? ?? const []))
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: ListTile(
            title: Text(
              '${item['name']}',
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text('${item['type']} · ${item['owner']}'),
            trailing: Wrap(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primary,
                  ),
                  onPressed: () => _addCategory(item),
                ),
                if (item['isDefault'] != true)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.danger,
                    ),
                    onPressed: () => _removeCategory(item),
                  ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _transactionPanel(dynamic data) {
    if (data is! Map) return const SizedBox.shrink();
    final items = data['items'] as List? ?? const [];
    return Column(
      children: [
        AppCard(
          child: Column(
            children: [
              TextField(
                controller: _transactionSearch,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Tìm mô tả, mã GD hoặc người dùng',
                ),
                onSubmitted: (_) {
                  _transactionPage = 0;
                  _loadSection(3);
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _transactionType,
                      decoration: const InputDecoration(labelText: 'Loại'),
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                        DropdownMenuItem(value: 'INCOME', child: Text('Thu')),
                        DropdownMenuItem(value: 'EXPENSE', child: Text('Chi')),
                        DropdownMenuItem(
                          value: 'WITHDRAW',
                          child: Text('Rút quỹ'),
                        ),
                        DropdownMenuItem(
                          value: 'GROUP_CONTRIBUTION',
                          child: Text('Đóng góp quỹ'),
                        ),
                      ],
                      onChanged: (v) {
                        _transactionType = v ?? 'ALL';
                        _transactionPage = 0;
                        _loadSection(3);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _transactionStatus,
                      decoration: const InputDecoration(
                        labelText: 'Trạng thái',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                        DropdownMenuItem(
                          value: 'SUCCESS',
                          child: Text('Thành công'),
                        ),
                        DropdownMenuItem(
                          value: 'CANCELLED',
                          child: Text('Đã hủy'),
                        ),
                        DropdownMenuItem(
                          value: 'FAILED',
                          child: Text('Thất bại'),
                        ),
                      ],
                      onChanged: (v) {
                        _transactionStatus = v ?? 'ALL';
                        _transactionPage = 0;
                        _loadSection(3);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final item in items)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              title: Text(
                '${item['description']}'.isEmpty
                    ? '${item['code']}'
                    : '${item['description']}',
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${item['type']} · ${item['source']} · ${item['owner']} · ${item['category']} · ${item['time']}',
              ),
              trailing: Text(
                '${item['amount']}',
                style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _transactionPage > 0
                  ? () {
                      _transactionPage--;
                      _loadSection(3);
                    }
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('Trang ${_transactionPage + 1} / ${data['totalPages']}'),
            IconButton(
              onPressed:
                  _transactionPage + 1 < (data['totalPages'] as int? ?? 0)
                  ? () {
                      _transactionPage++;
                      _loadSection(3);
                    }
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  Widget _reportPanel(dynamic data) {
    if (data is! Map) return const SizedBox.shrink();
    final report = data.map((key, value) => MapEntry('$key', value));
    return Column(
      children: [
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _reportFrom ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setState(() => _reportFrom = d);
                  },
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    _reportFrom == null
                        ? 'Từ ngày'
                        : '${_reportFrom!.day}/${_reportFrom!.month}/${_reportFrom!.year}',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _reportTo ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) setState(() => _reportTo = d);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(
                    _reportTo == null
                        ? 'Đến ngày'
                        : '${_reportTo!.day}/${_reportTo!.month}/${_reportTo!.year}',
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _loadSection(4),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final key in ['transactions', 'income', 'expense', 'net'])
          AppCard(
            child: ListTile(
              title: Text(
                key == 'income'
                    ? 'Tổng thu'
                    : key == 'expense'
                    ? 'Tổng chi'
                    : key == 'net'
                    ? 'Chênh lệch thu chi'
                    : 'Giao dịch thành công',
              ),
              trailing: Text(
                '${report[key]}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),
        if (report['series'] is List) _reportChart(report['series'] as List),
      ],
    );
  }

  Widget _withdrawalPanel(dynamic data) {
    final items = data is List ? data : const [];
    return Column(
      children: [
        if (items.isEmpty)
          const AppCard(
            child: ListTile(
              leading: Icon(
                Icons.check_circle_outline,
                color: AppColors.success,
              ),
              title: Text('Không có yêu cầu rút quỹ chờ xử lý'),
            ),
          ),
        for (final item in items)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yêu cầu #${item['withdrawalId']} · Quỹ #${item['groupId']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Số tiền: ${item['amount']} ₫',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${item['bankName']} · ${item['accountNumber']} · ${item['accountName']}',
                  style: const TextStyle(color: AppColors.slate),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _decideWithdrawal(item, false),
                      child: const Text('Từ chối'),
                    ),
                    FilledButton(
                      onPressed: () => _decideWithdrawal(item, true),
                      child: const Text('Đã chuyển & duyệt'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _decideWithdrawal(dynamic item, bool approved) async {
    try {
      await widget.repository.decideWithdrawal(
        int.parse('${item['withdrawalId']}'),
        approved: approved,
      );
      await _loadSection(5);
      if (mounted) {
        _message(
          approved
              ? 'Đã duyệt yêu cầu rút quỹ.'
              : 'Đã từ chối yêu cầu rút quỹ.',
        );
      }
    } catch (error) {
      if (mounted) _message(_errorText(error), isError: true);
    }
  }

  Widget _reportChart(List series) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Thu và chi theo tháng',
          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 190,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final row in series)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _monthBars(row),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.circle, size: 10, color: AppColors.success),
            SizedBox(width: 5),
            Text('Thu'),
            SizedBox(width: 16),
            Icon(Icons.circle, size: 10, color: AppColors.danger),
            SizedBox(width: 5),
            Text('Chi'),
          ],
        ),
      ],
    ),
  );

  Widget _monthBars(dynamic row) {
    final income = double.tryParse('${row['income']}') ?? 0;
    final expense = double.tryParse('${row['expense']}') ?? 0;
    final maxValue = [income, expense, 1.0].reduce((a, b) => a > b ? a : b);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  height: 130 * income / maxValue,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Container(
                  height: 130 * expense / maxValue,
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${row['month']}'.substring(5),
          style: const TextStyle(fontSize: 10, color: AppColors.slate),
        ),
      ],
    );
  }

  Future<void> _addCategory([dynamic existing]) async {
    final controller = TextEditingController(
      text: existing == null ? '' : '${existing['name']}',
    );
    String type = existing == null ? 'EXPENSE' : '${existing['type']}';
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(
            existing == null
                ? 'Thêm danh mục dùng chung'
                : 'Chỉnh sửa danh mục',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(labelText: 'Tên danh mục'),
              ),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(value: 'EXPENSE', child: Text('Chi tiêu')),
                  DropdownMenuItem(value: 'INCOME', child: Text('Thu nhập')),
                ],
                onChanged: (value) => setDialog(() => type = value ?? type),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (result == true && controller.text.trim().isNotEmpty) {
      try {
        if (existing == null) {
          await widget.repository.createCategory(controller.text.trim(), type);
        } else {
          await widget.repository.updateCategory(
            int.parse('${existing['id']}'),
            controller.text.trim(),
            type,
          );
        }
        await _loadSection(2);
      } catch (error) {
        if (mounted) _message(_errorText(error), isError: true);
      }
    }
    controller.dispose();
  }

  Future<void> _removeCategory(dynamic item) async {
    try {
      await widget.repository.deleteCategory(int.parse('${item['id']}'));
      await _loadSection(2);
    } catch (error) {
      if (mounted) _message(_errorText(error), isError: true);
    }
  }

  Widget _stats(AdminUsersPage data) {
    final values = [
      (
        'Tổng tài khoản',
        data.totalUsers,
        Icons.people_alt_outlined,
        AppColors.navy,
      ),
      (
        'Đang hoạt động',
        data.activeUsers,
        Icons.verified_user_outlined,
        AppColors.success,
      ),
      (
        'Bị khóa',
        data.lockedUsers + data.disabledUsers,
        Icons.lock_outline_rounded,
        AppColors.warningText,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: values
              .map(
                (item) => SizedBox(
                  width: compact
                      ? (constraints.maxWidth - 10) / 2
                      : (constraints.maxWidth - 20) / 3,
                  child: AppCard(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppColors.primarySoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.$3, size: 20, color: item.$4),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item.$2}',
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text(
                                item.$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.slate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _searchAndFilter() => AppCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) {
            setState(() => _page = 0);
            _load();
          },
          decoration: InputDecoration(
            hintText: 'Tìm theo tên, email hoặc tài khoản',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward_rounded),
              tooltip: 'Tìm kiếm',
              onPressed: () {
                setState(() => _page = 0);
                _load();
              },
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
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            children: [
              for (final status in const [
                'ALL',
                'ACTIVE',
                'LOCKED',
                'DISABLED',
              ])
                ChoiceChip(
                  label: Text(_statusLabel(status)),
                  selected: _status == status,
                  onSelected: (_) {
                    setState(() {
                      _status = status;
                      _page = 0;
                    });
                    _load();
                  },
                  selectedColor: AppColors.primarySurface,
                  labelStyle: TextStyle(
                    color: _status == status ? AppColors.navy : AppColors.slate,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: _status == status
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _userCard(AdminUser user) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          backgroundColor: AppColors.primarySurface,
          foregroundColor: AppColors.navy,
          child: Text(
            (user.nickname.isEmpty ? '?' : user.nickname[0]).toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName?.trim().isNotEmpty == true
                    ? user.fullName!
                    : user.nickname,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '@${user.nickname}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              if (user.email?.isNotEmpty == true) ...[
                const SizedBox(height: 5),
                Text(
                  user.email!,
                  style: const TextStyle(color: AppColors.slate, fontSize: 12),
                ),
              ],
              const SizedBox(height: 9),
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [_statusBadge(user.status), _roleBadge(user.role)],
              ),
            ],
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'Quản lý tài khoản',
          onSelected: (_) => _changeStatus(user),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'status', child: Text('Thay đổi trạng thái')),
          ],
        ),
      ],
    ),
  );

  Widget _pagination(AdminUsersPage data) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        onPressed: _page > 0
            ? () {
                setState(() => _page--);
                _load();
              }
            : null,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Text(
        'Trang ${data.totalPages == 0 ? 0 : data.page + 1} / ${data.totalPages}',
        style: const TextStyle(
          color: AppColors.slate,
          fontWeight: FontWeight.w600,
        ),
      ),
      IconButton(
        onPressed: _page + 1 < data.totalPages
            ? () {
                setState(() => _page++);
                _load();
              }
            : null,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );

  Widget _statusBadge(String status) {
    final color = status == 'ACTIVE'
        ? AppColors.success
        : status == 'LOCKED'
        ? AppColors.warningText
        : AppColors.danger;
    return _badge(_statusLabel(status), color);
  }

  Widget _roleBadge(String role) => _badge(
    role == 'ADMIN' ? 'QUẢN TRỊ' : 'NGƯỜI DÙNG',
    role == 'ADMIN' ? const Color(0xFF28559A) : AppColors.slate,
  );

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );

  Widget _statusDot(String status) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: status == 'ACTIVE'
          ? AppColors.success
          : status == 'LOCKED'
          ? AppColors.warning
          : AppColors.danger,
    ),
  );

  String _statusLabel(String status) => switch (status) {
    'ACTIVE' => 'Hoạt động',
    'LOCKED' => 'Đã khóa',
    'DISABLED' => 'Đã vô hiệu hóa',
    _ => 'Tất cả',
  };
}
