import '../../domain/entities/category.dart';
import '../../domain/entities/transaction.dart';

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

/// JSON deserializer matching backend `TransactionDtos.TransactionDto`.
class TransactionModel extends TransactionEntity {
  const TransactionModel({
    required super.id,
    required super.transactionCode,
    required super.type,
    required super.status,
    required super.amount,
    required super.title,
    required super.transactionTime,
    super.note,
    super.description,
    super.createdAt,
    super.walletId,
    super.walletName,
    super.categoryId,
    super.categoryName,
    super.categoryType,
    super.receiptImageUrl,
    super.source,
    super.metadata,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final type = TransactionType.fromApi(json['transactionType']?.toString());
    final status = TransactionStatus.fromApi(json['status']?.toString());
    final categoryName = json['categoryName']?.toString();
    final rawTitle = (json['title'] ?? '').toString().trim();
    final rawDesc = (json['description'] ?? '').toString().trim();
    final title = rawTitle.isNotEmpty
        ? rawTitle
        : (rawDesc.isNotEmpty ? rawDesc : (categoryName ?? type.label));

    final rawCatType = json['categoryType']?.toString();
    final categoryType =
        rawCatType != null ? CategoryType.fromApi(rawCatType) : null;

    return TransactionModel(
      id: _parseInt(json['transactionId']),
      transactionCode: (json['transactionCode'] ?? '').toString(),
      type: type,
      status: status,
      amount: _parseDouble(json['amount']),
      title: title,
      note: (json['note'] ?? '').toString(),
      description: rawDesc,
      transactionTime:
          _parseDateTime(json['transactionTime']) ?? DateTime.now(),
      createdAt: _parseDateTime(json['createdAt']),
      walletId: json['walletId'] != null ? _parseInt(json['walletId']) : null,
      walletName: json['walletName']?.toString(),
      categoryId:
          json['categoryId'] != null ? _parseInt(json['categoryId']) : null,
      categoryName: categoryName,
      categoryType: categoryType,
      receiptImageUrl: json['receiptImageUrl']?.toString(),
      source: TransactionSource.fromApi(json['source']?.toString()),
      metadata: json['metadata']?.toString(),
    );
  }
}

class TransactionListSummaryModel extends TransactionListSummary {
  const TransactionListSummaryModel({
    required super.totalIncome,
    required super.totalExpense,
    required super.transactions,
  });

  factory TransactionListSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['transactions'] as List<dynamic>? ?? const [];
    return TransactionListSummaryModel(
      totalIncome: _parseDouble(json['totalIncome']),
      totalExpense: _parseDouble(json['totalExpense']),
      transactions: rawList
          .whereType<Map<String, dynamic>>()
          .map(TransactionModel.fromJson)
          .toList(),
    );
  }
}
