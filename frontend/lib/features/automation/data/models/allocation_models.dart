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

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}

class AllocationRuleItemModel {
  const AllocationRuleItemModel({
    required this.itemId,
    required this.targetWalletId,
    required this.targetWalletName,
    required this.targetWalletType,
    required this.targetBalance,
    required this.percentage,
  });

  final int itemId;
  final int targetWalletId;
  final String targetWalletName;
  final String targetWalletType;
  final double targetBalance;
  final double percentage;

  bool get isGroupWallet => targetWalletType.toUpperCase() == 'GROUP';

  factory AllocationRuleItemModel.fromJson(Map<String, dynamic> json) {
    return AllocationRuleItemModel(
      itemId: _parseInt(json['itemId']),
      targetWalletId: _parseInt(json['targetWalletId']),
      targetWalletName: (json['targetWalletName'] ?? '').toString(),
      targetWalletType: (json['targetWalletType'] ?? 'PERSONAL').toString(),
      targetBalance: _parseDouble(json['targetBalance']),
      percentage: _parseDouble(json['percentage']),
    );
  }
}

class AllocationRuleModel {
  const AllocationRuleModel({
    required this.ruleId,
    required this.ruleName,
    this.sourceWalletId,
    required this.sourceWalletName,
    required this.isActive,
    required this.totalPercentage,
    required this.items,
    this.createdAt,
    this.updatedAt,
  });

  final int ruleId;
  final String ruleName;
  final int? sourceWalletId;
  final String sourceWalletName;
  final bool isActive;
  final double totalPercentage;
  final List<AllocationRuleItemModel> items;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isWildcardSource => sourceWalletId == null;

  factory AllocationRuleModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    return AllocationRuleModel(
      ruleId: _parseInt(json['ruleId']),
      ruleName: (json['ruleName'] ?? '').toString(),
      sourceWalletId: _parseNullableInt(json['sourceWalletId']),
      sourceWalletName:
          (json['sourceWalletName'] ?? 'Mọi ví nhận thu nhập').toString(),
      isActive: json['isActive'] == true,
      totalPercentage: _parseDouble(json['totalPercentage']),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(AllocationRuleItemModel.fromJson)
          .toList(),
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
    );
  }
}

class TargetFundOptionModel {
  const TargetFundOptionModel({
    required this.walletId,
    required this.walletName,
    required this.walletType,
    required this.balance,
    this.currency = 'VND',
  });

  final int walletId;
  final String walletName;
  final String walletType;
  final double balance;
  final String currency;

  bool get isGroupWallet => walletType.toUpperCase() == 'GROUP';

  factory TargetFundOptionModel.fromJson(Map<String, dynamic> json) {
    return TargetFundOptionModel(
      walletId: _parseInt(json['walletId']),
      walletName: (json['walletName'] ?? '').toString(),
      walletType: (json['walletType'] ?? 'PERSONAL').toString(),
      balance: _parseDouble(json['balance']),
      currency: (json['currency'] ?? 'VND').toString(),
    );
  }
}

class AllocationLogModel {
  const AllocationLogModel({
    required this.logId,
    this.ruleId,
    required this.ruleName,
    this.sourceTransactionId,
    this.generatedTransactionId,
    this.sourceWalletId,
    this.sourceWalletName,
    this.targetWalletId,
    this.targetWalletName,
    required this.percentage,
    required this.allocatedAmount,
    required this.status,
    this.createdAt,
    this.reversedAt,
  });

  final int logId;
  final int? ruleId;
  final String ruleName;
  final int? sourceTransactionId;
  final int? generatedTransactionId;
  final int? sourceWalletId;
  final String? sourceWalletName;
  final int? targetWalletId;
  final String? targetWalletName;
  final double percentage;
  final double allocatedAmount;
  final String status;
  final DateTime? createdAt;
  final DateTime? reversedAt;

  bool get isReversed => status.toUpperCase() == 'REVERSED';

  factory AllocationLogModel.fromJson(Map<String, dynamic> json) {
    return AllocationLogModel(
      logId: _parseInt(json['logId']),
      ruleId: _parseNullableInt(json['ruleId']),
      ruleName: (json['ruleName'] ?? 'Quy tắc phân bổ').toString(),
      sourceTransactionId: _parseNullableInt(json['sourceTransactionId']),
      generatedTransactionId: _parseNullableInt(json['generatedTransactionId']),
      sourceWalletId: _parseNullableInt(json['sourceWalletId']),
      sourceWalletName: json['sourceWalletName']?.toString(),
      targetWalletId: _parseNullableInt(json['targetWalletId']),
      targetWalletName: json['targetWalletName']?.toString(),
      percentage: _parseDouble(json['percentage']),
      allocatedAmount: _parseDouble(json['allocatedAmount']),
      status: (json['status'] ?? 'APPLIED').toString(),
      createdAt: _parseDateTime(json['createdAt']),
      reversedAt: _parseDateTime(json['reversedAt']),
    );
  }
}

class AllocationRuleItemInput {
  const AllocationRuleItemInput({
    required this.targetWalletId,
    required this.percentage,
  });

  final int targetWalletId;
  final double percentage;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'targetWalletId': targetWalletId,
        'percentage': double.parse(percentage.toStringAsFixed(2)),
      };
}

class UpsertAllocationRuleInput {
  const UpsertAllocationRuleInput({
    required this.ruleName,
    this.sourceWalletId,
    this.isActive = true,
    required this.items,
  });

  final String ruleName;
  final int? sourceWalletId;
  final bool isActive;
  final List<AllocationRuleItemInput> items;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'ruleName': ruleName.trim(),
        'sourceWalletId': sourceWalletId,
        'isActive': isActive,
        'items': items.map((e) => e.toJson()).toList(),
      };
}
