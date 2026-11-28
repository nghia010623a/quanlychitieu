import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_remote_data_source.dart';

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl({required this.remoteDataSource});

  final WalletRemoteDataSource remoteDataSource;

  @override
  Future<DashboardSummary> fetchDashboard() {
    return remoteDataSource.fetchDashboard();
  }

  @override
  Future<WalletListSummary> fetchWallets() {
    return remoteDataSource.fetchWallets();
  }

  @override
  Future<WalletDetailSummary> fetchWalletDetail(
    int walletId, {
    WalletTransactionFilter filter = WalletTransactionFilter.all,
    int? month,
    int? year,
  }) {
    return remoteDataSource.fetchWalletDetail(
      walletId,
      filter: filter,
      month: month,
      year: year,
    );
  }

  @override
  Future<WalletEntity> createWallet({
    required String walletName,
    required double initialBalance,
    String currency = 'VND',
    WalletVisualKind visualKind = WalletVisualKind.cash,
    String? description,
  }) {
    return remoteDataSource.createWallet(
      walletName: walletName,
      initialBalance: initialBalance,
      currency: currency,
      visualKind: visualKind,
      description: description,
    );
  }

  @override
  Future<WalletEntity> updateWallet({
    required int walletId,
    required String walletName,
    WalletVisualKind? visualKind,
    String? description,
  }) {
    return remoteDataSource.updateWallet(
      walletId: walletId,
      walletName: walletName,
      visualKind: visualKind,
      description: description,
    );
  }

  @override
  Future<void> deleteWallet(int walletId) {
    return remoteDataSource.deleteWallet(walletId);
  }
}
