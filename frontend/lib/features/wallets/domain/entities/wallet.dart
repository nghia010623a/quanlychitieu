import 'package:flutter/material.dart';

import '../../../../core/widgets/app_category_icon.dart';

/// Visual wallet category displayed in the UI (`UI-02.3` / `UI-02.4`).
enum WalletVisualKind {
  cash('Tiền mặt', 'Chi tiêu hằng ngày', Icons.account_balance_wallet_outlined),
  bank('Ngân hàng', 'Tài khoản ngân hàng', Icons.account_balance_outlined),
  savings('Tiết kiệm', 'Dành cho kế hoạch tương lai', Icons.savings_outlined);

  const WalletVisualKind(this.label, this.defaultSubtitle, this.icon);

  final String label;
  final String defaultSubtitle;
  final IconData icon;

  static WalletVisualKind inferFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('tiết kiệm') ||
        lower.contains('saving') ||
        lower.contains('tích lũy')) {
      return WalletVisualKind.savings;
    }
    if (lower.contains('ngân hàng') ||
        lower.contains('bank') ||
        lower.contains('vcb') ||
        lower.contains('vietcombank') ||
        lower.contains('techcombank') ||
        lower.contains('mbbank') ||
        lower.contains('bidv') ||
        lower.contains('acb') ||
        lower.contains('tpbank')) {
      return WalletVisualKind.bank;
    }
    return WalletVisualKind.cash;
  }
}

/// Filter tabs on `UI-02.2 Chi tiết Ví`.
enum WalletTransactionFilter {
  all('Tất cả', null),
  income('Thu nhập', 'INCOME'),
  expense('Chi tiêu', 'EXPENSE');

  const WalletTransactionFilter(this.label, this.apiType);

  final String label;
  final String? apiType;
}

/// Domain entity representing a personal wallet.
class WalletEntity {
  const WalletEntity({
    required this.id,
    required this.name,
    required this.balance,
    this.currency = 'VND',
    this.walletType = 'PERSONAL',
    this.status = 'ACTIVE',
    this.visualKind = WalletVisualKind.cash,
    this.description,
    this.createdAt,
  });

  final int id;
  final String name;
  final double balance;
  final String currency;
  final String walletType;
  final String status;
  final WalletVisualKind visualKind;
  final String? description;
  final DateTime? createdAt;

  String get subtitle {
    final clean = description?.trim();
    if (clean != null && clean.isNotEmpty) return clean;
    return visualKind.defaultSubtitle;
  }

  WalletEntity copyWith({
    int? id,
    String? name,
    double? balance,
    String? currency,
    String? walletType,
    String? status,
    WalletVisualKind? visualKind,
    String? description,
    DateTime? createdAt,
  }) {
    return WalletEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      walletType: walletType ?? this.walletType,
      status: status ?? this.status,
      visualKind: visualKind ?? this.visualKind,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Lightweight transaction item returned inside Dashboard and WalletDetail APIs.
class WalletTransactionItem {
  const WalletTransactionItem({
    required this.id,
    required this.title,
    required this.transactionType,
    required this.amount,
    required this.transactionTime,
    this.transactionCode,
    this.note,
    this.walletId,
    this.walletName,
    this.categoryId,
    this.categoryName,
    this.categoryType,
  });

  final int id;
  final String title;
  final String transactionType;
  final double amount;
  final DateTime transactionTime;
  final String? transactionCode;
  final String? note;
  final int? walletId;
  final String? walletName;
  final int? categoryId;
  final String? categoryName;
  final String? categoryType;

  bool get isIncome =>
      transactionType == 'INCOME' || transactionType == 'DEPOSIT';

  bool get isExpense =>
      transactionType == 'EXPENSE' ||
      transactionType == 'WITHDRAW' ||
      transactionType == 'GROUP_CONTRIBUTION';

  double get signedAmount => isIncome ? amount.abs() : -amount.abs();

  String get displayCategory =>
      (categoryName != null && categoryName!.trim().isNotEmpty)
          ? categoryName!.trim()
          : (isIncome ? 'Thu nhập' : 'Chi tiêu');

  IconData get icon {
    final lower = '${title.toLowerCase()} ${displayCategory.toLowerCase()}';
    if (lower.contains('ăn') ||
        lower.contains('cà phê') ||
        lower.contains('cafe') ||
        lower.contains('trưa') ||
        lower.contains('tối') ||
        lower.contains('chợ')) {
      return Icons.restaurant_rounded;
    }
    if (lower.contains('xăng') ||
        lower.contains('xe') ||
        lower.contains('grab') ||
        lower.contains('đi lại')) {
      return Icons.directions_car_outlined;
    }
    if (lower.contains('mua') || lower.contains('shopee')) {
      return Icons.shopping_bag_outlined;
    }
    if (isIncome) {
      return Icons.account_balance_wallet_outlined;
    }
    return Icons.receipt_long_outlined;
  }

  AppCategoryTone get tone {
    final lower = '${title.toLowerCase()} ${displayCategory.toLowerCase()}';
    if (lower.contains('ăn') ||
        lower.contains('cà phê') ||
        lower.contains('cafe')) {
      return AppCategoryTone.food;
    }
    if (lower.contains('xăng') ||
        lower.contains('xe') ||
        lower.contains('grab') ||
        lower.contains('đi lại')) {
      return AppCategoryTone.travel;
    }
    if (lower.contains('mua') || lower.contains('shopee')) {
      return AppCategoryTone.shopping;
    }
    return AppCategoryTone.neutral;
  }
}

/// Data payload returned by `GET /api/dashboard`.
class DashboardSummary {
  const DashboardSummary({
    required this.totalBalance,
    required this.currency,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.wallets,
    required this.recentTransactions,
  });

  final double totalBalance;
  final String currency;
  final double monthlyIncome;
  final double monthlyExpense;
  final List<WalletEntity> wallets;
  final List<WalletTransactionItem> recentTransactions;
}

/// Data payload returned by `GET /api/wallets`.
class WalletListSummary {
  const WalletListSummary({
    required this.totalBalance,
    required this.currency,
    required this.wallets,
  });

  final double totalBalance;
  final String currency;
  final List<WalletEntity> wallets;
}

/// Data payload returned by `GET /api/wallets/{walletId}`.
class WalletDetailSummary {
  const WalletDetailSummary({
    required this.wallet,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.transactions,
  });

  final WalletEntity wallet;
  final double monthlyIncome;
  final double monthlyExpense;
  final List<WalletTransactionItem> transactions;
}
