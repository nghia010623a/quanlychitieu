import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/profile_page.dart';
import '../features/budgets/budgets.dart';
import '../features/groups/groups.dart';
import '../features/transactions/transactions.dart';
import '../features/wallets/wallets.dart';
import 'di/app_dependencies.dart';

/// Main BottomNavigationBar shell matching `project structure.md`:
/// Tổng quan, Giao dịch, Ngân sách, Nhóm, Cá nhân.
class AppShell extends StatefulWidget {
  const AppShell({
    required this.dependencies,
    this.initialIndex = 2,
    super.key,
  });

  final AppDependencies dependencies;
  final int initialIndex;

  @override
  State<AppShell> createState() => _AppShellState();
}
class _AppShellState extends State<AppShell> {
  late int _currentIndex;
  final ValueNotifier<int> _dashboardRefresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _transactionRefresh = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  void dispose() {
    _dashboardRefresh.dispose();
    _transactionRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.dependencies.authSession.currentUser;
    final greetingName = (currentUser != null &&
        currentUser.fullName.trim().isNotEmpty)
        ? currentUser.fullName
        : currentUser?.nickname;

    final pages = <Widget>[
      DashboardPage(
        repository: widget.dependencies.walletRepository,
        transactionRepository: widget.dependencies.transactionRepository,
        categoryRepository: widget.dependencies.categoryRepository,
        aiTransactionDataSource: widget.dependencies.aiTransactionDataSource,
        allocationRuleDataSource: widget.dependencies.allocationRuleDataSource,
        userGreetingName: greetingName,
        refreshListenable: _dashboardRefresh,
        onTransactionsChanged: () => _transactionRefresh.value++,
        onOpenTab: (index) => setState(() => _currentIndex = index),
      ),
      TransactionListPage(
        repository: widget.dependencies.transactionRepository,
        categoryRepository: widget.dependencies.categoryRepository,
        walletRepository: widget.dependencies.walletRepository,
        aiTransactionDataSource: widget.dependencies.aiTransactionDataSource,
        showBackButton: false,
        refreshListenable: _transactionRefresh,
        onTransactionsChanged: () => _dashboardRefresh.value++,
      ),
      BudgetListPage(
        repository: widget.dependencies.budgetRepository,
        showBackButton: false,
      ),
      GroupListPage(
        groupDataSource: widget.dependencies.groupDataSource,
        friendDataSource: widget.dependencies.friendDataSource,
        showBackButton: false,
      ),
      widget.dependencies.authSession.isAuthenticated
          ? ProfileWidget(authRepo: widget.dependencies.authRepo)
          : loginWidget(authRepo: widget.dependencies.authRepo),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.white,
        selectedItemColor: const Color(0xFF3699ED),
        unselectedItemColor: AppColors.slate,
        selectedLabelStyle: AppTypography.captionSmall.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTypography.captionSmall,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Tổng quan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz_rounded),
            label: 'Giao dịch',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart_outline_rounded),
            activeIcon: Icon(Icons.pie_chart_rounded),
            label: 'Ngân sách',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.groups_outlined),
            activeIcon: Icon(Icons.groups_rounded),
            label: 'Nhóm',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}
