import '../entities/wallet.dart';

/// Repository contract for Dashboard & Wallet management.
abstract class WalletRepository {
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
