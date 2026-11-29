import '../../domain/entities/wallet.dart';

double _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}

/// JSON serializer/deserializer matching backend `WalletDtos.WalletDto`.
class WalletModel extends WalletEntity {
  const WalletModel({
    required super.id,
    required super.name,
    required super.balance,
    super.currency,
    super.walletType,
    super.status,
    super.visualKind,
    super.description,
    super.createdAt,
  });

  factory WalletModel.fromJson(
    Map<String, dynamic> json, {
    WalletVisualKind? kindOverride,
    String? descriptionOverride,
  }) {
    final name = (json['walletName'] ?? '').toString();
    return WalletModel(
      id: _parseInt(json['walletId']),
      name: name,
      balance: _parseDouble(json['balance']),
      currency: (json['currency'] ?? 'VND').toString(),
      walletType: (json['walletType'] ?? 'PERSONAL').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      visualKind: kindOverride ?? WalletVisualKind.inferFromName(name),
      description: descriptionOverride,
      createdAt: _parseDateTime(json['createdAt']),
    );
  }
}

/// JSON deserializer matching backend `TransactionDtos.TransactionDto`.
class WalletTransactionModel extends WalletTransactionItem {
  const WalletTransactionModel({
    required super.id,
    required super.title,
    required super.transactionType,
    required super.amount,
    required super.transactionTime,
    super.transactionCode,
    super.note,
    super.walletId,
    super.walletName,
    super.categoryId,
    super.categoryName,
    super.categoryType,
  });

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawDesc = (json['description'] ?? '').toString().trim();
    final categoryName = json['categoryName']?.toString();
    final title = rawTitle.isNotEmpty
        ? rawTitle
        : (rawDesc.isNotEmpty ? rawDesc : (categoryName ?? 'Giao dịch'));

    return WalletTransactionModel(
      id: _parseInt(json['transactionId']),
      title: title,
      transactionType: (json['transactionType'] ?? 'EXPENSE').toString(),
      amount: _parseDouble(json['amount']),
      transactionTime:
          _parseDateTime(json['transactionTime']) ?? DateTime.now(),
      transactionCode: json['transactionCode']?.toString(),
      note: json['note']?.toString(),
      walletId: json['walletId'] != null ? _parseInt(json['walletId']) : null,
      walletName: json['walletName']?.toString(),
      categoryId:
          json['categoryId'] != null ? _parseInt(json['categoryId']) : null,
      categoryName: categoryName,
      categoryType: json['categoryType']?.toString(),
    );
  }
}

class DashboardSummaryModel extends DashboardSummary {
  const DashboardSummaryModel({
    required super.totalBalance,
    required super.currency,
    required super.monthlyIncome,
    required super.monthlyExpense,
    required super.wallets,
    required super.recentTransactions,
  });

  factory DashboardSummaryModel.fromJson(
    Map<String, dynamic> json, {
    WalletEntity Function(Map<String, dynamic>)? walletMapper,
  }) {
    final rawWallets = json['wallets'] as List<dynamic>? ?? const [];
    final rawTransactions =
        json['recentTransactions'] as List<dynamic>? ?? const [];

    return DashboardSummaryModel(
      totalBalance: _parseDouble(json['totalBalance']),
      currency: (json['currency'] ?? 'VND').toString(),
      monthlyIncome: _parseDouble(json['monthlyIncome']),
      monthlyExpense: _parseDouble(json['monthlyExpense']),
      wallets: rawWallets
          .whereType<Map<String, dynamic>>()
          .map(walletMapper ?? WalletModel.fromJson)
          .toList(),
      recentTransactions: rawTransactions
          .whereType<Map<String, dynamic>>()
          .map(WalletTransactionModel.fromJson)
          .toList(),
    );
  }
}

class WalletListSummaryModel extends WalletListSummary {
  const WalletListSummaryModel({
    required super.totalBalance,
    required super.currency,
    required super.wallets,
  });

  factory WalletListSummaryModel.fromJson(
    Map<String, dynamic> json, {
    WalletEntity Function(Map<String, dynamic>)? walletMapper,
  }) {
    final rawWallets = json['wallets'] as List<dynamic>? ?? const [];
    return WalletListSummaryModel(
      totalBalance: _parseDouble(json['totalBalance']),
      currency: (json['currency'] ?? 'VND').toString(),
      wallets: rawWallets
          .whereType<Map<String, dynamic>>()
          .map(walletMapper ?? WalletModel.fromJson)
          .toList(),
    );
  }
}

class WalletDetailSummaryModel extends WalletDetailSummary {
  const WalletDetailSummaryModel({
    required super.wallet,
    required super.monthlyIncome,
    required super.monthlyExpense,
    required super.transactions,
  });

  factory WalletDetailSummaryModel.fromJson(
    Map<String, dynamic> json, {
    WalletEntity Function(Map<String, dynamic>)? walletMapper,
  }) {
    final walletJson = json['wallet'] as Map<String, dynamic>? ?? const {};
    final rawTransactions = json['transactions'] as List<dynamic>? ?? const [];
    return WalletDetailSummaryModel(
      wallet: (walletMapper ?? WalletModel.fromJson)(walletJson),
      monthlyIncome: _parseDouble(json['monthlyIncome']),
      monthlyExpense: _parseDouble(json['monthlyExpense']),
      transactions: rawTransactions
          .whereType<Map<String, dynamic>>()
          .map(WalletTransactionModel.fromJson)
          .toList(),
    );
  }
}
