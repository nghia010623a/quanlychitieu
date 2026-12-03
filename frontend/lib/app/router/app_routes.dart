import 'package:flutter/material.dart';

import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/registration_page.dart';
import '../../features/auth/presentation/pages/profile_page.dart';
import '../../features/auth/presentation/pages/password_reset_page.dart';
import '../../features/admin/presentation/admin_login.dart';
import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/automation/automation.dart';
import '../../features/budgets/budgets.dart';
import '../../features/transactions/transactions.dart';
import '../../features/wallets/wallets.dart';
import '../app_shell.dart';
import '../di/app_dependencies.dart';

/// Arguments for [AppRoutes.transactionForm] when pre-filling type or wallet.
class TransactionFormRouteArgs {
  const TransactionFormRouteArgs({
    this.existingTransaction,
    this.initialType = TransactionType.expense,
    this.initialWallet,
  });

  final TransactionEntity? existingTransaction;
  final TransactionType initialType;
  final WalletEntity? initialWallet;
}

/// Arguments for [AppRoutes.categoryPicker].
class CategoryPickerRouteArgs {
  const CategoryPickerRouteArgs({
    this.initialType = CategoryType.expense,
    this.initialSelectedCategoryId,
    this.transactionTitle,
    this.transactionAmount,
  });

  final CategoryType initialType;
  final int? initialSelectedCategoryId;
  final String? transactionTitle;
  final double? transactionAmount;
}

/// Centralized named route definitions matching `project structure.md`.
abstract final class AppRoutes {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String changePassword = '/profile/change-password';
  static const String wallets = '/wallets';
  static const String walletDetail = '/wallets/detail';
  static const String walletForm = '/wallets/form';
  static const String transactions = '/transactions';
  static const String transactionDetail = '/transactions/detail';
  static const String transactionForm = '/transactions/form';
  static const String transactionFilter = '/transactions/filter';
  static const String categories = '/categories';
  static const String categoryForm = '/categories/form';
  static const String categoryPicker = '/categories/picker';
  static const String budgets = '/budgets';
  static const String budgetForm = '/budgets/form';
  static const String allocationRules = '/allocation-rules';
  static const String adminLogin = '/admin/login';
  static const String adminDashboard = '/admin';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings,
    AppDependencies dependencies,
  ) {
    final requiresAuth =
        !dependencies.isMock &&
        settings.name != login &&
        settings.name != register &&
        settings.name != adminLogin &&
        !dependencies.authSession.isAuthenticated;

    if (requiresAuth) {
      if (settings.name == adminDashboard) {
        return MaterialPageRoute<void>(
          builder: (_) => AdminLoginPage(authRepo: dependencies.authRepo),
          settings: const RouteSettings(name: adminLogin),
        );
      }
      return MaterialPageRoute<void>(
        builder: (_) => loginWidget(authRepo: dependencies.authRepo),
        settings: const RouteSettings(name: login),
      );
    }

    switch (settings.name) {
      case login:
        return MaterialPageRoute<void>(
          builder: (_) => loginWidget(authRepo: dependencies.authRepo),
          settings: settings,
        );
      case adminLogin:
        return MaterialPageRoute<void>(
          builder: (_) => AdminLoginPage(authRepo: dependencies.authRepo),
          settings: settings,
        );
      case adminDashboard:
        if (dependencies.authSession.currentUser?.role != 'ADMIN') {
          return MaterialPageRoute<void>(
            builder: (_) => AdminLoginPage(authRepo: dependencies.authRepo),
            settings: const RouteSettings(name: adminLogin),
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => AdminDashboardPage(
            repository: dependencies.adminRepository,
            authRepo: dependencies.authRepo,
          ),
          settings: settings,
        );
      case register:
        return MaterialPageRoute<void>(
          builder: (_) => RegisterWidget(authRepo: dependencies.authRepo),
          settings: settings,
        );
      case profile:
        return MaterialPageRoute<void>(
          builder: (_) => ProfileWidget(authRepo: dependencies.authRepo),
          settings: settings,
        );
      case changePassword:
        return MaterialPageRoute<void>(
          builder: (_) => ChangePasswordWidget(authRepo: dependencies.authRepo),
          settings: settings,
        );
      case wallets:
        return MaterialPageRoute<void>(
          builder: (_) => WalletListPage(
            repository: dependencies.walletRepository,
            transactionRepository: dependencies.transactionRepository,
            categoryRepository: dependencies.categoryRepository,
            showBackButton: true,
          ),
          settings: settings,
        );
      case walletDetail:
        final args = settings.arguments;
        if (args is WalletEntity) {
          return MaterialPageRoute<void>(
            builder: (_) => WalletDetailPage(
              repository: dependencies.walletRepository,
              walletId: args.id,
              initialWallet: args,
              transactionRepository: dependencies.transactionRepository,
              categoryRepository: dependencies.categoryRepository,
            ),
            settings: settings,
          );
        }
        if (args is int) {
          return MaterialPageRoute<void>(
            builder: (_) => WalletDetailPage(
              repository: dependencies.walletRepository,
              walletId: args,
              transactionRepository: dependencies.transactionRepository,
              categoryRepository: dependencies.categoryRepository,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => WalletListPage(
            repository: dependencies.walletRepository,
            transactionRepository: dependencies.transactionRepository,
            categoryRepository: dependencies.categoryRepository,
            showBackButton: true,
          ),
          settings: settings,
        );
      case walletForm:
        final existingWallet = settings.arguments as WalletEntity?;
        return MaterialPageRoute<void>(
          builder: (_) => WalletFormPage(
            repository: dependencies.walletRepository,
            existingWallet: existingWallet,
          ),
          settings: settings,
        );
      case transactions:
        return MaterialPageRoute<void>(
          builder: (_) => TransactionListPage(
            repository: dependencies.transactionRepository,
            categoryRepository: dependencies.categoryRepository,
            walletRepository: dependencies.walletRepository,
            aiTransactionDataSource: dependencies.aiTransactionDataSource,
            showBackButton: true,
          ),
          settings: settings,
        );
      case transactionDetail:
        final args = settings.arguments;
        if (args is TransactionEntity) {
          return MaterialPageRoute<bool>(
            builder: (_) => TransactionDetailPage(
              repository: dependencies.transactionRepository,
              categoryRepository: dependencies.categoryRepository,
              walletRepository: dependencies.walletRepository,
              transactionId: args.id,
              initialTransaction: args,
            ),
            settings: settings,
          );
        }
        if (args is int) {
          return MaterialPageRoute<bool>(
            builder: (_) => TransactionDetailPage(
              repository: dependencies.transactionRepository,
              categoryRepository: dependencies.categoryRepository,
              walletRepository: dependencies.walletRepository,
              transactionId: args,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute<void>(
          builder: (_) => TransactionListPage(
            repository: dependencies.transactionRepository,
            categoryRepository: dependencies.categoryRepository,
            walletRepository: dependencies.walletRepository,
            showBackButton: true,
          ),
          settings: settings,
        );
      case transactionForm:
        final args = settings.arguments;
        TransactionEntity? existingTransaction;
        TransactionType initialType = TransactionType.expense;
        WalletEntity? initialWallet;
        if (args is TransactionFormRouteArgs) {
          existingTransaction = args.existingTransaction;
          initialType = args.initialType;
          initialWallet = args.initialWallet;
        } else if (args is TransactionEntity) {
          existingTransaction = args;
        } else if (args is WalletEntity) {
          initialWallet = args;
        } else if (args is TransactionType) {
          initialType = args;
        }
        return MaterialPageRoute<TransactionEntity>(
          builder: (_) => TransactionFormPage(
            repository: dependencies.transactionRepository,
            categoryRepository: dependencies.categoryRepository,
            walletRepository: dependencies.walletRepository,
            existingTransaction: existingTransaction,
            initialType: initialType,
            initialWallet: initialWallet,
          ),
          settings: settings,
        );
      case transactionFilter:
        final initialFilter = settings.arguments is TransactionFilterParams
            ? settings.arguments as TransactionFilterParams
            : const TransactionFilterParams();
        return MaterialPageRoute<TransactionFilterParams>(
          builder: (_) => TransactionFilterPage(
            categoryRepository: dependencies.categoryRepository,
            walletRepository: dependencies.walletRepository,
            initialFilter: initialFilter,
          ),
          settings: settings,
        );
      case categories:
        final initialType = settings.arguments is CategoryType
            ? settings.arguments as CategoryType
            : CategoryType.expense;
        return MaterialPageRoute<void>(
          builder: (_) => CategoryManagePage(
            repository: dependencies.categoryRepository,
            initialType: initialType,
          ),
          settings: settings,
        );
      case categoryForm:
        final existingCategory = settings.arguments as CategoryEntity?;
        return MaterialPageRoute<void>(
          builder: (_) => CategoryFormPage(
            repository: dependencies.categoryRepository,
            existingCategory: existingCategory,
          ),
          settings: settings,
        );
      case categoryPicker:
        final args = settings.arguments;
        CategoryType initialType = CategoryType.expense;
        int? initialSelectedCategoryId;
        String? transactionTitle;
        double? transactionAmount;
        if (args is CategoryPickerRouteArgs) {
          initialType = args.initialType;
          initialSelectedCategoryId = args.initialSelectedCategoryId;
          transactionTitle = args.transactionTitle;
          transactionAmount = args.transactionAmount;
        } else if (args is CategoryType) {
          initialType = args;
        }
        return MaterialPageRoute<CategoryEntity>(
          builder: (_) => CategoryPickerPage(
            repository: dependencies.categoryRepository,
            initialType: initialType,
            initialSelectedCategoryId: initialSelectedCategoryId,
            transactionTitle: transactionTitle,
            transactionAmount: transactionAmount,
          ),
          settings: settings,
        );
      case budgets:
        return MaterialPageRoute<void>(
          builder: (_) => BudgetListPage(
            repository: dependencies.budgetRepository,
            showBackButton: true,
          ),
          settings: settings,
        );
      case budgetForm:
        final existing = settings.arguments as BudgetEntity?;
        return MaterialPageRoute<void>(
          builder: (_) => BudgetFormPage(
            repository: dependencies.budgetRepository,
            existingBudget: existing,
          ),
          settings: settings,
        );
      case allocationRules:
        return MaterialPageRoute<void>(
          builder: (_) => AllocationRulesPage(
            dataSource: dependencies.allocationRuleDataSource,
            walletRepository: dependencies.walletRepository,
            showBackButton: true,
          ),
          settings: settings,
        );
      case home:
      default:
        return MaterialPageRoute<void>(
          builder: (_) => AppShell(
            dependencies: dependencies,
            initialIndex: dependencies.isMock ? 2 : 0,
          ),
          settings: settings,
        );
    }
  }
}
