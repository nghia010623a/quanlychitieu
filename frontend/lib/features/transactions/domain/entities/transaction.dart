import 'package:flutter/material.dart';

import '../../../../core/widgets/app_category_icon.dart';
import 'category.dart';

/// Matches backend `quanlychitieu.enums.TransactionType`.
enum TransactionType {
  income('INCOME', 'Thu nhập'),
  expense('EXPENSE', 'Chi tiêu'),
  deposit('DEPOSIT', 'Nạp tiền'),
  withdraw('WITHDRAW', 'Rút tiền'),
  transfer('TRANSFER', 'Chuyển khoản'),
  groupContribution('GROUP_CONTRIBUTION', 'Đóng góp nhóm');

  const TransactionType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isIncomeLike =>
      this == TransactionType.income || this == TransactionType.deposit;

  bool get isExpenseLike =>
      this == TransactionType.expense ||
      this == TransactionType.withdraw ||
      this == TransactionType.groupContribution;

  bool get supportsCrudForm =>
      this == TransactionType.income || this == TransactionType.expense;

  CategoryType? get expectedCategoryType {
    if (this == TransactionType.income) return CategoryType.income;
    if (this == TransactionType.expense) return CategoryType.expense;
    return null;
  }

  static TransactionType fromApi(String? raw) {
    final upper = raw?.toUpperCase();
    for (final value in TransactionType.values) {
      if (value.apiValue == upper) return value;
    }
    return TransactionType.expense;
  }
}

/// Matches backend `quanlychitieu.enums.TransactionStatus`.
enum TransactionStatus {
  processing('PROCESSING', 'Đang xử lý'),
  success('SUCCESS', 'Thành công'),
  failed('FAILED', 'Thất bại'),
  cancelled('CANCELLED', 'Đã hủy'),
  reversed('REVERSED', 'Đã hoàn tác');

  const TransactionStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TransactionStatus fromApi(String? raw) {
    final upper = raw?.toUpperCase();
    for (final value in TransactionStatus.values) {
      if (value.apiValue == upper) return value;
    }
    return TransactionStatus.success;
  }
}

/// Matches backend `quanlychitieu.enums.TransactionSource`.
enum TransactionSource {
  manual('MANUAL', 'Thủ công'),
  nlp('NLP', 'AI Nhập nhanh'),
  ocr('OCR', 'AI Quét hóa đơn'),
  autoRule('AUTO_RULE', 'Phân bổ tự động');

  const TransactionSource(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TransactionSource fromApi(String? raw) {
    final upper = raw?.toUpperCase();
    for (final value in TransactionSource.values) {
      if (value.apiValue == upper) return value;
    }
    return TransactionSource.manual;
  }
}

/// Domain entity representing a transaction (`TransactionDtos.TransactionDto`).
class TransactionEntity {
  const TransactionEntity({
    required this.id,
    required this.transactionCode,
    required this.type,
    required this.status,
    required this.amount,
    required this.title,
    required this.transactionTime,
    this.note = '',
    this.description = '',
    this.createdAt,
    this.walletId,
    this.walletName,
    this.categoryId,
    this.categoryName,
    this.categoryType,
    this.receiptImageUrl,
    this.source = TransactionSource.manual,
    this.metadata,
  });

  final int id;
  final String transactionCode;
  final TransactionType type;
  final TransactionStatus status;
  final double amount;
  final String title;
  final String note;
  final String description;
  final DateTime transactionTime;
  final DateTime? createdAt;
  final int? walletId;
  final String? walletName;
  final int? categoryId;
  final String? categoryName;
  final CategoryType? categoryType;
  final String? receiptImageUrl;
  final TransactionSource source;
  final String? metadata;

  bool get isIncome => type.isIncomeLike;
  bool get isExpense => type.isExpenseLike;
  bool get isEditable =>
      status == TransactionStatus.success &&
      type.supportsCrudForm &&
      source != TransactionSource.autoRule;
  bool get isDeletable =>
      status != TransactionStatus.cancelled &&
      status != TransactionStatus.reversed &&
      source != TransactionSource.autoRule;

  double get signedAmount {
    if (type.isIncomeLike) return amount.abs();
    if (type.isExpenseLike) return -amount.abs();
    return amount;
  }

  String get displayCategory =>
      (categoryName != null && categoryName!.trim().isNotEmpty)
          ? categoryName!.trim()
          : type.label;

  CategoryVisualPreset get visual =>
      CategoryVisualPreset.inferFromName(
        '$title $displayCategory',
        categoryType ??
            (type.isIncomeLike ? CategoryType.income : CategoryType.expense),
      );

  IconData get icon => visual.icon;
  AppCategoryTone get tone => visual.tone;

  TransactionEntity copyWith({
    int? id,
    String? transactionCode,
    TransactionType? type,
    TransactionStatus? status,
    double? amount,
    String? title,
    String? note,
    String? description,
    DateTime? transactionTime,
    DateTime? createdAt,
    int? walletId,
    String? walletName,
    int? categoryId,
    String? categoryName,
    CategoryType? categoryType,
    String? receiptImageUrl,
    TransactionSource? source,
    String? metadata,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      transactionCode: transactionCode ?? this.transactionCode,
      type: type ?? this.type,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      note: note ?? this.note,
      description: description ?? this.description,
      transactionTime: transactionTime ?? this.transactionTime,
      createdAt: createdAt ?? this.createdAt,
      walletId: walletId ?? this.walletId,
      walletName: walletName ?? this.walletName,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryType: categoryType ?? this.categoryType,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
      source: source ?? this.source,
      metadata: metadata ?? this.metadata,
    );
  }
}

/// Filter parameters matching `GET /api/transactions` query parameters.
class TransactionFilterParams {
  const TransactionFilterParams({
    this.type,
    this.categoryId,
    this.walletId,
    this.startDate,
    this.endDate,
    this.minAmount,
    this.maxAmount,
    this.keyword,
  });

  final TransactionType? type;
  final int? categoryId;
  final int? walletId;
  final DateTime? startDate;
  final DateTime? endDate;
  final double? minAmount;
  final double? maxAmount;
  final String? keyword;

  bool get hasAdvancedFilters =>
      categoryId != null ||
      walletId != null ||
      startDate != null ||
      endDate != null ||
      minAmount != null ||
      maxAmount != null ||
      (type != null && !type!.supportsCrudForm);

  bool get hasAnyFilter =>
      type != null ||
      hasAdvancedFilters ||
      (keyword != null && keyword!.trim().isNotEmpty);

  TransactionFilterParams copyWith({
    TransactionType? type,
    bool clearType = false,
    int? categoryId,
    bool clearCategoryId = false,
    int? walletId,
    bool clearWalletId = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    double? minAmount,
    bool clearMinAmount = false,
    double? maxAmount,
    bool clearMaxAmount = false,
    String? keyword,
    bool clearKeyword = false,
  }) {
    return TransactionFilterParams(
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      keyword: clearKeyword ? null : (keyword ?? this.keyword),
    );
  }
}

/// Response payload matching `TransactionDtos.TransactionListResponse`.
class TransactionListSummary {
  const TransactionListSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.transactions,
  });

  final double totalIncome;
  final double totalExpense;
  final List<TransactionEntity> transactions;
}
