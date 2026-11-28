import '../../../../core/network/api_client.dart';
import '../../domain/entities/wallet.dart';
import '../models/wallet_model.dart';

/// Remote/mock data source contract for Dashboard and Wallets.
abstract class WalletRemoteDataSource {
  Future<DashboardSummary> fetchDashboard();

  Future<WalletListSummary> fetchWallets();

  Future<WalletDetailSummary> fetchWalletDetail(
    int walletId, {
    WalletTransactionFilter filter = WalletTransactionFilter.all,
    int? month,
    int? year,
  });

  Future<WalletEntity> createWallet({
    required String walletName,
    required double initialBalance,
    String currency = 'VND',
    WalletVisualKind visualKind = WalletVisualKind.cash,
    String? description,
  });

  Future<WalletEntity> updateWallet({
    required int walletId,
    required String walletName,
    WalletVisualKind? visualKind,
    String? description,
  });

  Future<void> deleteWallet(int walletId);
}

class _WalletLocalMeta {
  const _WalletLocalMeta({this.visualKind, this.description});

  final WalletVisualKind? visualKind;
  final String? description;
}

/// Spring Boot API implementation backed by the shared [ApiClient].
class ApiWalletRemoteDataSource implements WalletRemoteDataSource {
  ApiWalletRemoteDataSource({required this.apiClient});

  final ApiClient apiClient;
  final Map<int, _WalletLocalMeta> _localMetadata = {};

  WalletEntity _mapWallet(Map<String, dynamic> json) {
    final id = json['walletId'] is int
        ? json['walletId'] as int
        : int.tryParse(json['walletId']?.toString() ?? '') ?? 0;
    final meta = _localMetadata[id];
    return WalletModel.fromJson(
      json,
      kindOverride: meta?.visualKind,
      descriptionOverride: meta?.description,
    );
  }

  Map<String, dynamic> _requireJsonMap(dynamic decoded, String fallbackMessage) {
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(statusCode: 500, message: fallbackMessage);
  }

  @override
  Future<DashboardSummary> fetchDashboard() async {
    final decoded = await apiClient.get('/api/dashboard');
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu tổng quan không đúng định dạng JSON Object',
    );
    return DashboardSummaryModel.fromJson(map, walletMapper: _mapWallet);
  }

  @override
  Future<WalletListSummary> fetchWallets() async {
    final decoded = await apiClient.get('/api/wallets');
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu danh sách ví không đúng định dạng JSON Object',
    );
    return WalletListSummaryModel.fromJson(map, walletMapper: _mapWallet);
  }

  @override
  Future<WalletDetailSummary> fetchWalletDetail(
    int walletId, {
    WalletTransactionFilter filter = WalletTransactionFilter.all,
    int? month,
    int? year,
  }) async {
    final decoded = await apiClient.get(
      '/api/wallets/$walletId',
      queryParameters: {
        if (filter.apiType != null) 'type': filter.apiType,
        'month': ?month,
        'year': ?year,
      },
    );
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu chi tiết ví không đúng định dạng JSON Object',
    );
    return WalletDetailSummaryModel.fromJson(map, walletMapper: _mapWallet);
  }

  @override
  Future<WalletEntity> createWallet({
    required String walletName,
    required double initialBalance,
    String currency = 'VND',
    WalletVisualKind visualKind = WalletVisualKind.cash,
    String? description,
  }) async {
    final decoded = await apiClient.post(
      '/api/wallets',
      body: {
        'walletName': walletName.trim(),
        'initialBalance': initialBalance,
        'currency': currency,
      },
    );
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu tạo ví không đúng định dạng JSON Object',
    );
    final created = WalletModel.fromJson(
      map,
      kindOverride: visualKind,
      descriptionOverride: description?.trim(),
    );
    _localMetadata[created.id] = _WalletLocalMeta(
      visualKind: visualKind,
      description: description?.trim(),
    );
    return created;
  }

  @override
  Future<WalletEntity> updateWallet({
    required int walletId,
    required String walletName,
    WalletVisualKind? visualKind,
    String? description,
  }) async {
    final decoded = await apiClient.put(
      '/api/wallets/$walletId',
      body: {
        'walletName': walletName.trim(),
      },
    );
    final map = _requireJsonMap(
      decoded,
      'Dữ liệu cập nhật ví không đúng định dạng JSON Object',
    );
    final prev = _localMetadata[walletId];
    final nextMeta = _WalletLocalMeta(
      visualKind: visualKind ?? prev?.visualKind,
      description: description != null ? description.trim() : prev?.description,
    );
    _localMetadata[walletId] = nextMeta;
    return WalletModel.fromJson(
      map,
      kindOverride: nextMeta.visualKind,
      descriptionOverride: nextMeta.description,
    );
  }

  @override
  Future<void> deleteWallet(int walletId) async {
    await apiClient.delete('/api/wallets/$walletId');
    _localMetadata.remove(walletId);
  }
}

/// In-memory mock implementation matching UI-01.1 & UI-02.* mockups for tests/offline preview.
class MockWalletRemoteDataSource implements WalletRemoteDataSource {
  MockWalletRemoteDataSource({bool seedInitialData = true}) {
    if (seedInitialData) {
      _seed();
    }
  }

  final List<WalletEntity> _wallets = [];
  final List<WalletTransactionItem> _transactions = [];
  int _nextWalletId = 10;

  void _seed() {
    _wallets
      ..clear()
      ..addAll([
        WalletEntity(
          id: 1,
          name: 'Ví tiền mặt',
          balance: 1200000,
          visualKind: WalletVisualKind.cash,
          description: 'Chi tiêu hằng ngày',
          createdAt: DateTime(2026, 11, 1),
        ),
        WalletEntity(
          id: 2,
          name: 'Ví tiết kiệm',
          balance: 4200000,
          visualKind: WalletVisualKind.savings,
          description: 'Dành cho kế hoạch tương lai',
          createdAt: DateTime(2026, 11, 2),
        ),
        WalletEntity(
          id: 3,
          name: 'Ví Vietcombank',
          balance: 8500000,
          visualKind: WalletVisualKind.bank,
          description: 'Tài khoản ngân hàng',
          createdAt: DateTime(2026, 11, 3),
        ),
      ]);

    _transactions
      ..clear()
      ..addAll([
        WalletTransactionItem(
          id: 101,
          title: 'Ăn trưa văn phòng',
          transactionType: 'EXPENSE',
          amount: 65000,
          transactionTime: DateTime(2026, 11, 15, 12, 15),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryName: 'Ăn uống',
          categoryType: 'EXPENSE',
        ),
        WalletTransactionItem(
          id: 102,
          title: 'Cà phê sáng',
          transactionType: 'EXPENSE',
          amount: 35000,
          transactionTime: DateTime(2026, 11, 15, 8, 10),
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryName: 'Ăn uống',
          categoryType: 'EXPENSE',
        ),
        WalletTransactionItem(
          id: 107,
          title: 'Lương tháng 11',
          transactionType: 'INCOME',
          amount: 18000000,
          transactionTime: DateTime(2026, 11, 10, 9, 0),
          transactionCode: 'GD20261110-007',
          walletId: 1,
          walletName: 'Ví tiền mặt',
          categoryId: 11,
          categoryName: 'Lương',
          categoryType: 'INCOME',
        ),
      ]);
  }

  double get _totalBalance =>
      _wallets.fold(0, (sum, wallet) => sum + wallet.balance);

  @override
  Future<DashboardSummary> fetchDashboard() async {
    double income = 0;
    double expense = 0;
    for (final tx in _transactions) {
      if (tx.isIncome) {
        income += tx.amount;
      } else if (tx.isExpense) {
        expense += tx.amount;
      }
    }
    return DashboardSummary(
      totalBalance: _totalBalance,
      currency: 'VND',
      monthlyIncome: income,
      monthlyExpense: expense,
      wallets: List<WalletEntity>.from(_wallets),
      recentTransactions: _transactions.take(5).toList(),
    );
  }

  @override
  Future<WalletListSummary> fetchWallets() async {
    return WalletListSummary(
      totalBalance: _totalBalance,
      currency: 'VND',
      wallets: List<WalletEntity>.from(_wallets),
    );
  }

  @override
  Future<WalletDetailSummary> fetchWalletDetail(
    int walletId, {
    WalletTransactionFilter filter = WalletTransactionFilter.all,
    int? month,
    int? year,
  }) async {
    final wallet = _wallets.firstWhere(
      (w) => w.id == walletId,
      orElse: () => throw const ApiException(
        statusCode: 404,
        message: 'Không tìm thấy ví',
      ),
    );

    final matching = _transactions.where((tx) {
      if (tx.walletId != walletId) return false;
      if (month != null &&
          year != null &&
          (tx.transactionTime.month != month ||
              tx.transactionTime.year != year)) {
        return false;
      }
      return true;
    }).toList();

    double income = 0;
    double expense = 0;
    for (final tx in matching) {
      if (tx.isIncome) {
        income += tx.amount;
      } else if (tx.isExpense) {
        expense += tx.amount;
      }
    }

    final filtered = matching.where((tx) {
      if (filter == WalletTransactionFilter.income) return tx.isIncome;
      if (filter == WalletTransactionFilter.expense) return tx.isExpense;
      return true;
    }).toList();

    return WalletDetailSummary(
      wallet: wallet,
      monthlyIncome: income,
      monthlyExpense: expense,
      transactions: filtered,
    );
  }

  @override
  Future<WalletEntity> createWallet({
    required String walletName,
    required double initialBalance,
    String currency = 'VND',
    WalletVisualKind visualKind = WalletVisualKind.cash,
    String? description,
  }) async {
    _nextWalletId++;
    final cleanDesc = description?.trim();
    final created = WalletEntity(
      id: _nextWalletId,
      name: walletName.trim(),
      balance: initialBalance,
      currency: currency,
      visualKind: visualKind,
      description:
          (cleanDesc != null && cleanDesc.isNotEmpty) ? cleanDesc : 'Ví mới tạo',
      createdAt: DateTime.now(),
    );
    _wallets.add(created);
    return created;
  }

  @override
  Future<WalletEntity> updateWallet({
    required int walletId,
    required String walletName,
    WalletVisualKind? visualKind,
    String? description,
  }) async {
    final index = _wallets.indexWhere((w) => w.id == walletId);
    if (index == -1) {
      throw const ApiException(statusCode: 404, message: 'Không tìm thấy ví');
    }
    final current = _wallets[index];
    final updated = current.copyWith(
      name: walletName.trim(),
      visualKind: visualKind,
      description: description?.trim(),
    );
    _wallets[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteWallet(int walletId) async {
    _wallets.removeWhere((w) => w.id == walletId);
  }

  double? balanceOf(int walletId) {
    for (final wallet in _wallets) {
      if (wallet.id == walletId) return wallet.balance;
    }
    return null;
  }

  String? nameOf(int walletId) {
    for (final wallet in _wallets) {
      if (wallet.id == walletId) return wallet.name;
    }
    return null;
  }

  void adjustBalance(int walletId, double delta) {
    final index = _wallets.indexWhere((w) => w.id == walletId);
    if (index == -1) return;
    final current = _wallets[index];
    _wallets[index] = current.copyWith(balance: current.balance + delta);
  }

  void upsertTransactionItem(WalletTransactionItem item) {
    final index = _transactions.indexWhere((t) => t.id == item.id);
    if (index == -1) {
      _transactions.insert(0, item);
    } else {
      _transactions[index] = item;
    }
    _transactions.sort((a, b) {
      final timeCmp = b.transactionTime.compareTo(a.transactionTime);
      return timeCmp != 0 ? timeCmp : b.id.compareTo(a.id);
    });
  }

  void removeTransactionItem(int transactionId) {
    _transactions.removeWhere((t) => t.id == transactionId);
  }
}
