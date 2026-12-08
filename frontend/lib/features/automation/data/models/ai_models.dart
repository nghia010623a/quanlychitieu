import '../../../transactions/domain/entities/transaction.dart';

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int? _toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

DateTime _toDateTime(dynamic value) {
  if (value is DateTime) return value;
  if (value != null) {
    final parsed = DateTime.tryParse(value.toString());
    if (parsed != null) return parsed;
  }
  return DateTime.now();
}

String _formatIsoLocalDateTime(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  final ss = dt.second.toString().padLeft(2, '0');
  return '$y-$m-${d}T$hh:$mm:$ss';
}

/// Editable draft parsed by AI (NLP or Receipt OCR) before user confirms saving.
class ParsedTransactionDraft {
  const ParsedTransactionDraft({
    required this.transactionType,
    required this.amount,
    required this.title,
    this.note = '',
    this.walletId,
    this.walletName,
    this.categoryId,
    this.categoryName,
    required this.transactionTime,
    required this.source,
    this.receiptImageUrl,
    this.metadata,
    this.confidence = 0.9,
  });

  final TransactionType transactionType;
  final double amount;
  final String title;
  final String note;
  final int? walletId;
  final String? walletName;
  final int? categoryId;
  final String? categoryName;
  final DateTime transactionTime;
  final TransactionSource source;
  final String? receiptImageUrl;
  final String? metadata;
  final double confidence;

  factory ParsedTransactionDraft.fromJson(Map<String, dynamic> json) {
    return ParsedTransactionDraft(
      transactionType: TransactionType.fromApi(
        json['transactionType']?.toString(),
      ),
      amount: _toDouble(json['amount']),
      title: (json['title'] ?? '').toString().trim(),
      note: (json['note'] ?? '').toString().trim(),
      walletId: _toNullableInt(json['walletId']),
      walletName: json['walletName']?.toString(),
      categoryId: _toNullableInt(json['categoryId']),
      categoryName: json['categoryName']?.toString(),
      transactionTime: _toDateTime(json['transactionTime']),
      source: TransactionSource.fromApi(json['source']?.toString()),
      receiptImageUrl: json['receiptImageUrl']?.toString(),
      metadata: json['metadata']?.toString(),
      confidence: json['confidence'] is num
          ? (json['confidence'] as num).toDouble()
          : 0.9,
    );
  }

  Map<String, dynamic> toCreateRequestJson() {
    return <String, dynamic>{
      'transactionType': transactionType.apiValue,
      'walletId': walletId,
      'categoryId': categoryId,
      'amount': amount,
      'title': title.trim(),
      'note': note.trim(),
      'transactionTime': _formatIsoLocalDateTime(transactionTime),
      if (receiptImageUrl != null && receiptImageUrl!.trim().isNotEmpty)
        'receiptImageUrl': receiptImageUrl!.trim(),
      'source': source.apiValue,
      if (metadata != null && metadata!.trim().isNotEmpty) 'metadata': metadata,
    };
  }

  ParsedTransactionDraft copyWith({
    TransactionType? transactionType,
    double? amount,
    String? title,
    String? note,
    int? walletId,
    bool clearWallet = false,
    String? walletName,
    int? categoryId,
    bool clearCategory = false,
    String? categoryName,
    DateTime? transactionTime,
    TransactionSource? source,
    String? receiptImageUrl,
    String? metadata,
    double? confidence,
  }) {
    return ParsedTransactionDraft(
      transactionType: transactionType ?? this.transactionType,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      note: note ?? this.note,
      walletId: clearWallet ? null : (walletId ?? this.walletId),
      walletName: clearWallet ? null : (walletName ?? this.walletName),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      categoryName: clearCategory ? null : (categoryName ?? this.categoryName),
      transactionTime: transactionTime ?? this.transactionTime,
      source: source ?? this.source,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
      metadata: metadata ?? this.metadata,
      confidence: confidence ?? this.confidence,
    );
  }
}

/// Response from `POST /api/ai/transactions/parse-text`.
class NlpParseResult {
  const NlpParseResult({
    required this.originalText,
    required this.drafts,
    this.warning,
  });

  final String originalText;
  final List<ParsedTransactionDraft> drafts;
  final String? warning;

  factory NlpParseResult.fromJson(Map<String, dynamic> json) {
    final rawDrafts = json['drafts'] as List<dynamic>? ?? const [];
    return NlpParseResult(
      originalText: (json['originalText'] ?? '').toString(),
      drafts: rawDrafts
          .whereType<Map<String, dynamic>>()
          .map(ParsedTransactionDraft.fromJson)
          .toList(),
      warning: json['warning']?.toString(),
    );
  }
}

class ReceiptLineItem {
  const ReceiptLineItem({
    required this.name,
    required this.quantity,
    required this.amount,
  });

  final String name;
  final int quantity;
  final double amount;

  factory ReceiptLineItem.fromJson(Map<String, dynamic> json) {
    return ReceiptLineItem(
      name: (json['name'] ?? '').toString(),
      quantity: _toNullableInt(json['quantity']) ?? 1,
      amount: _toDouble(json['amount']),
    );
  }
}

/// Response from `POST /api/ai/transactions/parse-receipt-base64`.
class ReceiptOcrResult {
  const ReceiptOcrResult({
    required this.merchantName,
    required this.totalAmount,
    required this.transactionDate,
    required this.receiptImageUrl,
    required this.items,
    required this.draft,
    this.warning,
  });

  final String merchantName;
  final double totalAmount;
  final DateTime transactionDate;
  final String receiptImageUrl;
  final List<ReceiptLineItem> items;
  final ParsedTransactionDraft draft;
  final String? warning;

  factory ReceiptOcrResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final rawDraft = json['draft'];
    return ReceiptOcrResult(
      merchantName: (json['merchantName'] ?? '').toString(),
      totalAmount: _toDouble(json['totalAmount']),
      transactionDate: _toDateTime(json['transactionDate']),
      receiptImageUrl: (json['receiptImageUrl'] ?? '').toString(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(ReceiptLineItem.fromJson)
          .toList(),
      draft: rawDraft is Map<String, dynamic>
          ? ParsedTransactionDraft.fromJson(rawDraft)
          : ParsedTransactionDraft(
              transactionType: TransactionType.expense,
              amount: _toDouble(json['totalAmount']),
              title: (json['merchantName'] ?? 'Hóa đơn').toString(),
              transactionTime: _toDateTime(json['transactionDate']),
              source: TransactionSource.ocr,
              receiptImageUrl: json['receiptImageUrl']?.toString(),
            ),
      warning: json['warning']?.toString(),
    );
  }
}
