import '../../../../core/network/api_client.dart';
import '../../../transactions/data/models/transaction_model.dart';
import '../../../transactions/domain/entities/transaction.dart';
import '../../../transactions/domain/repositories/category_repository.dart';
import '../../../transactions/domain/repositories/transaction_repository.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../models/ai_models.dart';

/// Contract for NLP transaction parsing, Receipt OCR extraction, and batch confirmation.
abstract class AiTransactionDataSource {
  Future<NlpParseResult> parseNaturalLanguage(String text);

  Future<ReceiptOcrResult> parseReceiptBase64({
    required String imageBase64,
    required String mimeType,
    String? fileName,
  });

  Future<List<TransactionEntity>> confirmBatch(
    List<ParsedTransactionDraft> drafts,
  );
}

/// Real REST implementation backed by Spring Boot `/api/ai/transactions/*`.
class ApiAiTransactionDataSource implements AiTransactionDataSource {
  ApiAiTransactionDataSource({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<NlpParseResult> parseNaturalLanguage(String text) async {
    final decoded = await apiClient.post(
      '/api/ai/transactions/parse-text',
      body: <String, dynamic>{'text': text.trim()},
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Phản hồi phân tích NLP không hợp lệ',
      );
    }
    return NlpParseResult.fromJson(decoded);
  }

  @override
  Future<ReceiptOcrResult> parseReceiptBase64({
    required String imageBase64,
    required String mimeType,
    String? fileName,
  }) async {
    final decoded = await apiClient.post(
      '/api/ai/transactions/parse-receipt-base64',
      body: <String, dynamic>{
        'imageBase64': imageBase64,
        'mimeType': mimeType,
        if (fileName != null && fileName.trim().isNotEmpty)
          'fileName': fileName.trim(),
      },
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Phản hồi quét hóa đơn không hợp lệ',
      );
    }
    return ReceiptOcrResult.fromJson(decoded);
  }

  @override
  Future<List<TransactionEntity>> confirmBatch(
    List<ParsedTransactionDraft> drafts,
  ) async {
    final decoded = await apiClient.post(
      '/api/ai/transactions/confirm-batch',
      body: <String, dynamic>{
        'transactions': drafts.map((d) => d.toCreateRequestJson()).toList(),
      },
    );
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        statusCode: 500,
        message: 'Phản hồi lưu hàng loạt không hợp lệ',
      );
    }
    final list = decoded['transactions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(TransactionModel.fromJson)
        .toList();
  }
}

/// Offline mock implementation for `AppDependencies.mock()` and widget tests.
class MockAiTransactionDataSource implements AiTransactionDataSource {
  MockAiTransactionDataSource({
    required this.walletRepository,
    required this.categoryRepository,
    required this.transactionRepository,
  });

  final WalletRepository walletRepository;
  final CategoryRepository categoryRepository;
  final TransactionRepository transactionRepository;

  @override
  Future<NlpParseResult> parseNaturalLanguage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) {
      throw Exception('Vui lòng nhập nội dung giao dịch để AI phân tích');
    }

    final walletSummary = await walletRepository.fetchWallets();
    final wallets = walletSummary.wallets;
    final categories = await categoryRepository.fetchCategories();

    final segments = clean
        .split(RegExp(r'[,;\n]+|\bvà\b', caseSensitive: false))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final drafts = <ParsedTransactionDraft>[];
    final amountPattern = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(k|nghìn|ngàn|tr|triệu|m|đ|vnd)?',
      caseSensitive: false,
    );

    for (final segment in segments) {
      final match = amountPattern.firstMatch(segment);
      if (match == null) continue;
      final rawNum = double.tryParse(
        match.group(1)!.replaceAll(',', '.'),
      );
      if (rawNum == null || rawNum <= 0) continue;

      final unit = (match.group(2) ?? '').toLowerCase();
      double multiplier = 1;
      if (unit == 'k' || unit == 'nghìn' || unit == 'ngàn') {
        multiplier = 1000;
      } else if (unit == 'tr' || unit == 'triệu' || unit == 'm') {
        multiplier = 1000000;
      }
      final amount = rawNum * multiplier;

      final lower = segment.toLowerCase();
      final isIncome = lower.contains('lương') ||
          lower.contains('thưởng') ||
          lower.contains('nhận') ||
          lower.contains('thu ');
      final txType = isIncome ? TransactionType.income : TransactionType.expense;

      var matchedWallet = wallets.isNotEmpty ? wallets.first : null;
      for (final w in wallets) {
        if (lower.contains(w.name.toLowerCase()) ||
            (lower.contains('momo') &&
                w.name.toLowerCase().contains('momo')) ||
            (lower.contains('tiền mặt') &&
                w.name.toLowerCase().contains('tiền mặt'))) {
          matchedWallet = w;
          break;
        }
      }

      final matchingTypeCats = categories
          .where((c) => c.type == txType.expectedCategoryType)
          .toList();
      var matchedCategory =
          matchingTypeCats.isNotEmpty ? matchingTypeCats.first : null;
      for (final c in matchingTypeCats) {
        if (lower.contains(c.name.toLowerCase()) ||
            ((lower.contains('ăn') || lower.contains('cafe')) &&
                c.name.toLowerCase().contains('ăn')) ||
            ((lower.contains('xăng') || lower.contains('grab')) &&
                c.name.toLowerCase().contains('di chuyển'))) {
          matchedCategory = c;
          break;
        }
      }

      final title = segment.replaceFirst(match.group(0)!, '').trim();
      drafts.add(
        ParsedTransactionDraft(
          transactionType: txType,
          amount: amount,
          title: title.isNotEmpty ? title : (matchedCategory?.name ?? txType.label),
          walletId: matchedWallet?.id,
          walletName: matchedWallet?.name,
          categoryId: matchedCategory?.id,
          categoryName: matchedCategory?.name,
          transactionTime: DateTime.now(),
          source: TransactionSource.nlp,
          confidence: 0.92,
        ),
      );
    }

    if (drafts.isEmpty) {
      throw Exception(
        'Không tìm thấy thông tin thu chi hợp lệ trong câu nhập. Ví dụ: "Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo".',
      );
    }

    return NlpParseResult(originalText: clean, drafts: drafts);
  }

  @override
  Future<ReceiptOcrResult> parseReceiptBase64({
    required String imageBase64,
    required String mimeType,
    String? fileName,
  }) async {
    if (imageBase64.trim().isEmpty) {
      throw Exception('Vui lòng chọn hoặc chụp ảnh hóa đơn');
    }
    final walletSummary = await walletRepository.fetchWallets();
    final wallets = walletSummary.wallets;
    final categories = await categoryRepository.fetchCategories();
    final defaultWallet = wallets.isNotEmpty ? wallets.first : null;
    final defaultCat = categories.isNotEmpty ? categories.first : null;
    final now = DateTime.now();

    final draft = ParsedTransactionDraft(
      transactionType: TransactionType.expense,
      amount: 79000,
      title: 'Highlands Coffee',
      note: 'Quét từ hóa đơn ${fileName ?? 'receipt.jpg'}',
      walletId: defaultWallet?.id,
      walletName: defaultWallet?.name,
      categoryId: defaultCat?.id,
      categoryName: defaultCat?.name,
      transactionTime: now,
      source: TransactionSource.ocr,
      receiptImageUrl: '/api/receipts/mock-receipt.jpg',
      confidence: 0.93,
    );

    return ReceiptOcrResult(
      merchantName: 'Highlands Coffee',
      totalAmount: 79000,
      transactionDate: now,
      receiptImageUrl: '/api/receipts/mock-receipt.jpg',
      items: const [
        ReceiptLineItem(name: 'Phin Sữa Đá', quantity: 1, amount: 45000),
        ReceiptLineItem(name: 'Bánh mì que', quantity: 1, amount: 34000),
      ],
      draft: draft,
    );
  }

  @override
  Future<List<TransactionEntity>> confirmBatch(
    List<ParsedTransactionDraft> drafts,
  ) async {
    final created = <TransactionEntity>[];
    for (final draft in drafts) {
      if (draft.walletId == null) {
        throw Exception('Vui lòng chọn ví cho giao dịch "${draft.title}"');
      }
      final tx = await transactionRepository.createTransaction(
        transactionType: draft.transactionType,
        walletId: draft.walletId!,
        categoryId: draft.categoryId,
        amount: draft.amount,
        title: draft.title,
        note: draft.note,
        transactionTime: draft.transactionTime,
      );
      created.add(tx);
    }
    return created;
  }
}
