import '../entities/transaction.dart';

/// Repository contract for Transaction CRUD and filtering.
abstract class TransactionRepository {
  Future<TransactionListSummary> fetchTransactions({
    TransactionFilterParams filter = const TransactionFilterParams(),
  });

  Future<TransactionEntity> fetchTransactionDetail(int transactionId);

  Future<TransactionEntity> createTransaction({
    required TransactionType transactionType,
    required int walletId,
    int? categoryId,
    required double amount,
    String? title,
    String? note,
    String? description,
    DateTime? transactionTime,
  });

  Future<TransactionEntity> updateTransaction({
    required int transactionId,
    required TransactionType transactionType,
    required int walletId,
    int? categoryId,
    required double amount,
    String? title,
    String? note,
    String? description,
    DateTime? transactionTime,
  });

  Future<void> deleteTransaction(int transactionId);
}
