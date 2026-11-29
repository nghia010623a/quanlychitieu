import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_tokens.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/app_page_bar.dart';
import '../core/widgets/app_state_view.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/budgets/budgets.dart';
import '../features/groups/groups.dart';
import '../features/transactions/transactions.dart';
import '../features/wallets/wallets.dart';
import 'di/app_dependencies.dart';
import 'router/app_routes.dart';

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
        userGreetingName: greetingName,
        refreshListenable: _dashboardRefresh,
        onTransactionsChanged: () => _transactionRefresh.value++,
        onOpenTab: (index) => setState(() => _currentIndex = index),
      ),
      TransactionListPage(
        repository: widget.dependencies.transactionRepository,
        categoryRepository: widget.dependencies.categoryRepository,
        walletRepository: widget.dependencies.walletRepository,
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
          ? _AuthenticatedAccountView(dependencies: widget.dependencies)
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

class _ModulePlaceholderPage extends StatelessWidget {
  const _ModulePlaceholderPage({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppStateView.empty(
        title: title,
        subtitle: subtitle,
        icon: icon,
      ),
    );
  }
}

class _AuthenticatedAccountView extends StatelessWidget {
  const _AuthenticatedAccountView({required this.dependencies});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final user = dependencies.authSession.currentUser;
    return AppPageScaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageBar(title: 'Cá nhân', showBack: false),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.fullName.isNotEmpty == true
                        ? user!.fullName
                        : (user?.nickname ?? 'Người dùng Keepoo'),
                    style: AppTypography.title,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '@${user?.nickname ?? ''}',
                    style: AppTypography.caption,
                  ),
                  if (user?.email != null && user!.email!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(user.email!, style: AppTypography.body),
                  ],
                ],
              ),
            ),
            const Spacer(),
            AppButton(
              label: 'Đăng xuất',
              variant: AppButtonVariant.danger,
              onPressed: () async {
                await dependencies.authRepo.logout();
                if (!context.mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.login,
                      (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}