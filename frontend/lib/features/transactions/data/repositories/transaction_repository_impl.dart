import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transaction_remote_data_source.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl({required this.remoteDataSource});

  final TransactionRemoteDataSource remoteDataSource;

  @override
  Future<TransactionListSummary> fetchTransactions({
    TransactionFilterParams filter = const TransactionFilterParams(),
  }) {
    return remoteDataSource.fetchTransactions(filter: filter);
  }

  @override
  Future<TransactionEntity> fetchTransactionDetail(int transactionId) {
    return remoteDataSource.fetchTransactionDetail(transactionId);
  }

  @override
  Future<TransactionEntity> createTransaction({
    required TransactionType transactionType,
    required int walletId,
    int? categoryId,
    required double amount,
    String? title,
    String? note,
    String? description,
    DateTime? transactionTime,
  }) {
    return remoteDataSource.createTransaction(
      transactionType: transactionType,
      walletId: walletId,
      categoryId: categoryId,
      amount: amount,
      title: title,
      note: note,
      description: description,
      transactionTime: transactionTime,
    );
  }

  @override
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
  }) {
    return remoteDataSource.updateTransaction(
      transactionId: transactionId,
      transactionType: transactionType,
      walletId: walletId,
      categoryId: categoryId,
      amount: amount,
      title: title,
      note: note,
      description: description,
      transactionTime: transactionTime,
    );
  }

  @override
  Future<void> deleteTransaction(int transactionId) {
    return remoteDataSource.deleteTransaction(transactionId);
  }
}
