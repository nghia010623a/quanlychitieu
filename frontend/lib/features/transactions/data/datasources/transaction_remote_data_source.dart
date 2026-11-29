import '../../../../core/network/api_client.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/transaction.dart';
import '../models/transaction_model.dart';

/// Remote/mock data source contract for Transactions.
abstract class TransactionRemoteDataSource {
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

/// Spring Boot API implementation calling `/api/transactions` via [ApiClient].
class ApiTransactionRemoteDataSource implements TransactionRemoteDataSource {
  ApiTransactionRemoteDataSource({required this.apiClient});

  final ApiClient apiClient;

  Map<String, dynamic> _requireJsonMap(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(statusCode: 500, message: fallback);
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatIsoDateTime(DateTime dateTime) {
    final y = dateTime.year.toString().padLeft(4, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    final ss = dateTime.second.toString().padLeft(2, '0');
    return '$y-$m-${d}T$hh:$mm:$ss';
  }

  String _formatAmountParam(double amount) {
    if (amount == amount.roundToDouble()) {
      return amount.round().toString();
    }
    return amount.toStringAsFixed(2);
  }

  @override
  Future<TransactionListSummary> fetchTransactions({
    TransactionFilterParams filter = const TransactionFilterParams(),
  }) async {
    final cleanKeyword = filter.keyword?.trim();
    final decoded = await apiClient.get(
      '/api/transactions',
      queryParameters: {
        if (filter.type != null) 'type': filter.type!.apiValue,
        if (filter.categoryId != null) 'categoryId': filter.categoryId,
        if (filter.walletId != null) 'walletId': filter.walletId,
        if (filter.startDate != null)
          'startDate': _formatIsoDate(filter.startDate!),
        if (filter.endDate != null) 'endDate': _formatIsoDate(filter.endDate!),
        if (filter.minAmount != null)
          'minAmount': _formatAmountParam(filter.minAmount!),
        if (filter.maxAmount != null)
          'maxAmount': _formatAmountParam(filter.maxAmount!),
        if (cleanKeyword != null && cleanKeyword.isNotEmpty)
          'keyword': cleanKeyword,
      },
    );

    final map = _requireJsonMap(
      decoded,
      'Dữ liệu danh sách giao dịch không đúng định dạng JSON Object',
    );
    return TransactionListSummaryModel.fromJson(map);
  }

  @override
  Future<TransactionEntity> fetchTransactionDetail(int transactionId) async {
    final decoded = await apiClient.get('/api/transactions/$transactionId');
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu chi tiết giao dịch không đúng định dạng JSON Object',
    );
    return TransactionModel.fromJson(map);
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
  }) async {
    final cleanTitle = title?.trim();
    final cleanNote = note?.trim();
    final cleanDescription = description?.trim();

    final decoded = await apiClient.post(
      '/api/transactions',
      body: {
        'transactionType': transactionType.apiValue,
        'walletId': walletId,
        if (categoryId != null) 'categoryId': categoryId,
        'amount': amount,
        if (cleanTitle != null && cleanTitle.isNotEmpty) 'title': cleanTitle,
        if (cleanNote != null && cleanNote.isNotEmpty) 'note': cleanNote,
        if (cleanDescription != null && cleanDescription.isNotEmpty)
          'description': cleanDescription,
        if (transactionTime != null)
          'transactionTime': _formatIsoDateTime(transactionTime),
      },
    );

    final map = _requireJsonMap(
      decoded,
      'Dữ liệu tạo giao dịch không đúng định dạng JSON Object',
    );
    return TransactionModel.fromJson(map);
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
  }) async {
    final decoded = await apiClient.put(
      '/api/transactions/$transactionId',
      body: {
        'transactionType': transactionType.apiValue,
        'walletId': walletId,
        if (categoryId != null) 'categoryId': categoryId,
        'amount': amount,
        if (title != null) 'title': title.trim(),
        if (note != null) 'note': note.trim(),
        if (description != null) 'description': description.trim(),
        if (transactionTime != null)
          'transactionTime': _formatIsoDateTime(transactionTime),
      },
    );

    final map = _requireJsonMap(
      decoded,
      'Dữ liệu cập nhật giao dịch không đúng định dạng JSON Object',
    );
    return TransactionModel.fromJson(map);
  }

  @override
  Future<void> deleteTransaction(int transactionId) async {
    await apiClient.delete('/api/transactions/$transactionId');
  }
}

/// Callback hooks allowing [MockTransactionRemoteDataSource] to stay synced
/// with mock wallets and categories while enforcing Backend business rules.
class MockTransactionSyncHooks {
  const MockTransactionSyncHooks({
    this.getWalletBalance,
    this.getWalletName,
    this.adjustWalletBalance,
    this.getCategory,
    this.onTransactionCreated,
    this.onTransactionUpdated,
    this.onTransactionDeleted,
  });

  final double? Function(int walletId)? getWalletBalance;
  final String? Function(int walletId)? getWalletName;
  final void Function(int walletId, double delta)? adjustWalletBalance;
  final CategoryEntity? Function(int categoryId)? getCategory;
  final void Function(TransactionEntity tx)? onTransactionCreated;
  final void Function(TransactionEntity tx)? onTransactionUpdated;
  final void Function(int transactionId)? onTransactionDeleted;
}

/// In-memory mock implementation matching Backend `TransactionService` rules
/// and `UI-04.*` / `01`–`03` mockups for offline preview & widget tests.
class MockTransactionRemoteDataSource implements TransactionRemoteDataSource {
  MockTransactionRemoteDataSource({
    bool seedInitialData = true,
    MockTransactionSyncHooks? syncHooks,
  }) : _syncHooks = syncHooks ?? const MockTransactionSyncHooks() {
    if (seedInitialData) {
      _seed();
    }
  }

  final MockTransactionSyncHooks _syncHooks;
  final List<TransactionEntity> _transactions = [];
  final Map<int, double> _fallbackWalletBalances = {
    1: 1200000,
    2: 4200000,
    3: 8500000,
  };
  final Map<int, String> _fallbackWalletNames = {
    1: 'Ví tiền mặt',
    2: 'Ví tiết kiệm',
    3: 'Ví Vietcombank',
  };
  int _nextId = 200;

  void _seed() {
    _transactions
      ..clear()
      ..addAll([
        TransactionEntity(
          id: 101,
          transactionCode: 'GD20261115-001',
          type: TransactionType.expense,
          status: TransactionStatus.success,
          amount: 65000,
          title: 'Ăn trưa văn phòng',
          note: 'Cơm gà và trà đá tại quán gần công ty.',
          description: 'Ăn trưa văn phòng | Cơm gà và trà đá tại quán gần công ty.',
          transactionTime: DateTime(2026, 11, 15, 12, 15),
          createdAt: DateTime(2026, 11, 15, 12, 15),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryId: 1,
          categoryName: 'Ăn uống',
          categoryType: CategoryType.expense,
        ),
        TransactionEntity(
          id: 102,
          transactionCode: 'GD20261115-002',
          type: TransactionType.expense,
          status: TransactionStatus.success,
          amount: 35000,
          title: 'Cà phê sáng',
          note: 'Bạc xỉu đá',
          description: 'Cà phê sáng | Bạc xỉu đá',
          transactionTime: DateTime(2026, 11, 15, 8, 10),
          createdAt: DateTime(2026, 11, 15, 8, 10),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryId: 1,
          categoryName: 'Ăn uống',
          categoryType: CategoryType.expense,
        ),
        TransactionEntity(
          id: 103,
          transactionCode: 'GD20261114-003',
          type: TransactionType.expense,
          status: TransactionStatus.success,
          amount: 48000,
          title: 'Đi Grab về nhà',
          description: 'Đi Grab về nhà',
          transactionTime: DateTime(2026, 11, 14, 18, 30),
          createdAt: DateTime(2026, 11, 14, 18, 30),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryId: 3,
          categoryName: 'Đi lại',
          categoryType: CategoryType.expense,
        ),
        TransactionEntity(
          id: 104,
          transactionCode: 'GD20261114-004',
          type: TransactionType.expense,
          status: TransactionStatus.success,
          amount: 420000,
          title: 'Mua đồ siêu thị',
          description: 'Mua đồ siêu thị',
          transactionTime: DateTime(2026, 11, 14, 17, 20),
          createdAt: DateTime(2026, 11, 14, 17, 20),
          walletId: 3,
          walletName: 'Ví Vietcombank',
          categoryId: 2,
          categoryName: 'Mua sắm',
          categoryType: CategoryType.expense,
        ),
        TransactionEntity(
          id: 105,
          transactionCode: 'GD20261112-005',
          type: TransactionType.groupContribution,
          status: TransactionStatus.success,
          amount: 500000,
          title: 'Đóng quỹ nhóm du lịch',
          note: 'Quỹ nhóm Đà Lạt',
          description: 'Đóng quỹ nhóm du lịch | Quỹ nhóm Đà Lạt',
          transactionTime: DateTime(2026, 11, 12, 19, 0),
          createdAt: DateTime(2026, 11, 12, 19, 0),
          walletId: 3,
          walletName: 'Ví Vietcombank',
          categoryId: 9,
          categoryName: 'Khác',
          categoryType: CategoryType.expense,
        ),
        TransactionEntity(
          id: 106,
          transactionCode: 'GD20261111-006',
          type: TransactionType.transfer,
          status: TransactionStatus.success,
          amount: 1000000,
          title: 'Chuyển vào ví tiết kiệm',
          description: 'Chuyển vào ví tiết kiệm',
          transactionTime: DateTime(2026, 11, 11, 10, 15),
          createdAt: DateTime(2026, 11, 11, 10, 15),
          walletId: 3,
          walletName: 'Ví Vietcombank',
        ),
        TransactionEntity(
          id: 107,
          transactionCode: 'GD20261110-007',
          type: TransactionType.income,
          status: TransactionStatus.success,
          amount: 18000000,
          title: 'Lương tháng 11',
          description: 'Lương tháng 11',
          transactionTime: DateTime(2026, 11, 10, 9, 0),
          createdAt: DateTime(2026, 11, 10, 9, 0),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryId: 11,
          categoryName: 'Lương',
          categoryType: CategoryType.income,
        ),
      ]);
  }

  double? _walletBalance(int walletId) {
    return _syncHooks.getWalletBalance?.call(walletId) ??
        _fallbackWalletBalances[walletId];
  }

  String _walletName(int walletId) {
    return _syncHooks.getWalletName?.call(walletId) ??
        _fallbackWalletNames[walletId] ??
        'Ví #$walletId';
  }

  void _adjustBalance(int walletId, double delta) {
    if (_syncHooks.adjustWalletBalance != null) {
      _syncHooks.adjustWalletBalance!(walletId, delta);
    } else {
      final current = _fallbackWalletBalances[walletId];
      if (current != null) {
        _fallbackWalletBalances[walletId] = current + delta;
      }
    }
  }

  CategoryEntity? _resolveCategory(int? categoryId, TransactionType type) {
    if (categoryId == null) return null;
    final category = _syncHooks.getCategory?.call(categoryId) ??
        _fallbackCategory(categoryId);
    if (category == null) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy danh mục',
      );
    }
    final expected = type.expectedCategoryType;
    if (expected != null && category.type != expected) {
      throw const ApiException(
        statusCode: 400,
        message: 'Danh mục không khớp với loại giao dịch',
      );
    }
    return category;
  }

  CategoryEntity? _fallbackCategory(int categoryId) {
    const defaults = <int, (String, CategoryType)>{
      1: ('Ăn uống', CategoryType.expense),
      2: ('Mua sắm', CategoryType.expense),
      3: ('Đi lại', CategoryType.expense),
      4: ('Học tập', CategoryType.expense),
      5: ('Giải trí', CategoryType.expense),
      6: ('Tiền nhà', CategoryType.expense),
      7: ('Hóa đơn', CategoryType.expense),
      8: ('Sức khỏe', CategoryType.expense),
      9: ('Khác', CategoryType.expense),
      10: ('Cà phê', CategoryType.expense),
      11: ('Lương', CategoryType.income),
      12: ('Thưởng', CategoryType.income),
      13: ('Thu nhập khác', CategoryType.income),
    };
    final entry = defaults[categoryId];
    if (entry == null) return null;
    return CategoryEntity(
      id: categoryId,
      name: entry.$1,
      type: entry.$2,
      isDefault: categoryId != 10,
      editable: categoryId == 10,
    );
  }

  String _encodeDescription(String? title, String? note, String? raw) {
    final cleanTitle = title?.trim() ?? '';
    final cleanNote = note?.trim() ?? '';
    if (cleanTitle.isNotEmpty && cleanNote.isNotEmpty) {
      return '$cleanTitle | $cleanNote';
    }
    if (cleanTitle.isNotEmpty) return cleanTitle;
    if (cleanNote.isNotEmpty) return cleanNote;
    return raw?.trim() ?? '';
  }

  String _generateCode(DateTime time, int id) {
    final y = time.year.toString().padLeft(4, '0');
    final m = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    return 'GD$y$m$d-${id.toString().padLeft(3, '0')}';
  }

  @override
  Future<TransactionListSummary> fetchTransactions({
    TransactionFilterParams filter = const TransactionFilterParams(),
  }) async {
    final startTime = filter.startDate != null
        ? DateTime(
            filter.startDate!.year,
            filter.startDate!.month,
            filter.startDate!.day,
          )
        : null;
    final endTime = filter.endDate != null
        ? DateTime(
            filter.endDate!.year,
            filter.endDate!.month,
            filter.endDate!.day,
            23,
            59,
            59,
            999,
          )
        : null;
    final cleanKeyword = (filter.keyword ?? '').trim().toLowerCase();

    final filtered = _transactions.where((tx) {
      if (tx.status != TransactionStatus.success) return false;
      if (filter.type != null && tx.type != filter.type) return false;
      if (filter.categoryId != null && tx.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.walletId != null && tx.walletId != filter.walletId) {
        return false;
      }
      if (startTime != null && tx.transactionTime.isBefore(startTime)) {
        return false;
      }
      if (endTime != null && tx.transactionTime.isAfter(endTime)) {
        return false;
      }
      if (filter.minAmount != null && tx.amount < filter.minAmount!) {
        return false;
      }
      if (filter.maxAmount != null && tx.amount > filter.maxAmount!) {
        return false;
      }
      if (cleanKeyword.isNotEmpty) {
        final haystack = [
          tx.description,
          tx.title,
          tx.note,
          tx.transactionCode,
          tx.categoryName ?? '',
          tx.walletName ?? '',
        ].join(' ').toLowerCase();
        if (!haystack.contains(cleanKeyword)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final timeCmp = b.transactionTime.compareTo(a.transactionTime);
        return timeCmp != 0 ? timeCmp : b.id.compareTo(a.id);
      });

    double totalIncome = 0;
    double totalExpense = 0;
    for (final tx in filtered) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else if (tx.isExpense) {
        totalExpense += tx.amount;
      }
    }

    return TransactionListSummary(
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      transactions: filtered,
    );
  }

  @override
  Future<TransactionEntity> fetchTransactionDetail(int transactionId) async {
    return _transactions.firstWhere(
      (tx) => tx.id == transactionId,
      orElse: () => throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy giao dịch',
      ),
    );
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
  }) async {
    if (!transactionType.supportsCrudForm) {
      throw const ApiException(
        statusCode: 400,
        message: 'Loại giao dịch chỉ hỗ trợ INCOME hoặc EXPENSE',
      );
    }
    if (amount <= 0) {
      throw const ApiException(
        statusCode: 400,
        message: 'Số tiền giao dịch phải lớn hơn 0',
      );
    }

    final balance = _walletBalance(walletId);
    if (balance == null) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy ví',
      );
    }
    if (transactionType == TransactionType.expense && balance < amount) {
      throw const ApiException(
        statusCode: 400,
        message: 'Số dư ví không đủ để thực hiện chi tiêu',
      );
    }

    final category = _resolveCategory(categoryId, transactionType);
    final delta = transactionType == TransactionType.expense ? -amount : amount;
    _adjustBalance(walletId, delta);

    _nextId++;
    final txTime = transactionTime ?? DateTime.now();
    final encodedDesc = _encodeDescription(title, note, description);
    final resolvedTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : (category?.name ?? transactionType.label);

    final created = TransactionEntity(
      id: _nextId,
      transactionCode: _generateCode(txTime, _nextId),
      type: transactionType,
      status: TransactionStatus.success,
      amount: amount,
      title: resolvedTitle,
      note: note?.trim() ?? '',
      description: encodedDesc,
      transactionTime: txTime,
      createdAt: DateTime.now(),
      walletId: walletId,
      walletName: _walletName(walletId),
      categoryId: category?.id,
      categoryName: category?.name,
      categoryType: category?.type,
    );
    _transactions.insert(0, created);
    _syncHooks.onTransactionCreated?.call(created);
    return created;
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
  }) async {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy giao dịch',
      );
    }

    final existing = _transactions[index];
    if (existing.status != TransactionStatus.success) {
      throw const ApiException(
        statusCode: 400,
        message: 'Chỉ có thể chỉnh sửa giao dịch đang ở trạng thái thành công',
      );
    }
    if (!existing.type.supportsCrudForm || !transactionType.supportsCrudForm) {
      throw const ApiException(
        statusCode: 400,
        message: 'Không hỗ trợ chỉnh sửa loại giao dịch này',
      );
    }
    if (amount <= 0) {
      throw const ApiException(
        statusCode: 400,
        message: 'Số tiền giao dịch phải lớn hơn 0',
      );
    }

    final targetBalance = _walletBalance(walletId);
    if (targetBalance == null) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy ví',
      );
    }

    // Reverse old wallet balance before checking/applying new balance.
    final oldWalletId = existing.walletId;
    final oldReverseDelta = existing.type == TransactionType.expense
        ? existing.amount
        : -existing.amount;
    final projectedTargetBalance = (oldWalletId == walletId)
        ? targetBalance + oldReverseDelta
        : targetBalance;

    if (transactionType == TransactionType.expense &&
        projectedTargetBalance < amount) {
      throw const ApiException(
        statusCode: 400,
        message: 'Số dư ví không đủ để thực hiện chi tiêu',
      );
    }

    final resolvedCategoryId = categoryId ?? existing.categoryId;
    final category = _resolveCategory(resolvedCategoryId, transactionType);

    if (oldWalletId != null) {
      _adjustBalance(oldWalletId, oldReverseDelta);
    }
    final newDelta =
        transactionType == TransactionType.expense ? -amount : amount;
    _adjustBalance(walletId, newDelta);

    final nextTitle = title != null
        ? (title.trim().isNotEmpty
            ? title.trim()
            : (category?.name ?? transactionType.label))
        : existing.title;
    final nextNote = note != null ? note.trim() : existing.note;
    final nextDesc = (title != null || note != null || description != null)
        ? _encodeDescription(title, note, description)
        : existing.description;

    final updated = existing.copyWith(
      type: transactionType,
      amount: amount,
      title: nextTitle,
      note: nextNote,
      description: nextDesc,
      transactionTime: transactionTime ?? existing.transactionTime,
      walletId: walletId,
      walletName: _walletName(walletId),
      categoryId: category?.id,
      categoryName: category?.name,
      categoryType: category?.type,
    );
    _transactions[index] = updated;
    _syncHooks.onTransactionUpdated?.call(updated);
    return updated;
  }

  @override
  Future<void> deleteTransaction(int transactionId) async {
    final index = _transactions.indexWhere((t) => t.id == transactionId);
    if (index == -1) {
      throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy giao dịch',
      );
    }

    final existing = _transactions[index];
    if (existing.status == TransactionStatus.cancelled) {
      return;
    }

    if (existing.status == TransactionStatus.success && existing.walletId != null) {
      if (existing.isExpense) {
        _adjustBalance(existing.walletId!, existing.amount);
      } else if (existing.isIncome) {
        _adjustBalance(existing.walletId!, -existing.amount);
      }
    }

    _transactions[index] = existing.copyWith(
      status: TransactionStatus.cancelled,
    );
    _syncHooks.onTransactionDeleted?.call(transactionId);
  }
}
