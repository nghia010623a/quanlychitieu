import '../../core/network/api_client.dart';
import '../../core/storage/auth_session.dart';
import '../../features/auth/data/datasources/AuthAPI.dart';
import '../../features/auth/data/repositories/AuthRepo.dart';
import '../../features/admin/data/admin_repository.dart';
import '../../features/automation/automation.dart';
import '../../features/budgets/budgets.dart';
import '../../features/groups/groups.dart';
import '../../features/transactions/transactions.dart';
import '../../features/wallets/wallets.dart';

/// Shared application dependency container.
class AppDependencies {
  AppDependencies._({
    required this.authSession,
    required this.apiClient,
    required this.authRepo,
    required this.adminRepository,
    required this.budgetRepository,
    required this.walletRepository,
    required this.categoryRepository,
    required this.transactionRepository,
    required this.groupDataSource,
    required this.friendDataSource,
    required this.aiTransactionDataSource,
    required this.allocationRuleDataSource,
    required this.isMock,
  });

  factory AppDependencies.mock() {
    final authSession = AuthSession.isolated();
    final apiClient = ApiClient(authSession: authSession);
    final authApi = AuthAPI(apiClient: apiClient);
    final authRepo = AuthRepo(api: authApi, authSession: authSession);
    final budgetDataSource = MockBudgetRemoteDataSource();
    final walletDataSource = MockWalletRemoteDataSource();
    final categoryDataSource = MockCategoryRemoteDataSource();
    final transactionDataSource = MockTransactionRemoteDataSource(
      syncHooks: MockTransactionSyncHooks(
        getWalletBalance: walletDataSource.balanceOf,
        getWalletName: walletDataSource.nameOf,
        adjustWalletBalance: walletDataSource.adjustBalance,
        getCategory: categoryDataSource.findByIdSync,
        onTransactionCreated: (tx) =>
            walletDataSource.upsertTransactionItem(_toWalletTxItem(tx)),
        onTransactionUpdated: (tx) =>
            walletDataSource.upsertTransactionItem(_toWalletTxItem(tx)),
        onTransactionDeleted: walletDataSource.removeTransactionItem,
      ),
    );
    final walletRepo = WalletRepositoryImpl(remoteDataSource: walletDataSource);
    final categoryRepo = CategoryRepositoryImpl(
      remoteDataSource: categoryDataSource,
    );
    final transactionRepo = TransactionRepositoryImpl(
      remoteDataSource: transactionDataSource,
    );
    return AppDependencies._(
      authSession: authSession,
      apiClient: apiClient,
      authRepo: authRepo,
      adminRepository: AdminRepository(apiClient: apiClient),
      budgetRepository: BudgetRepositoryImpl(
        remoteDataSource: budgetDataSource,
      ),
      walletRepository: walletRepo,
      categoryRepository: categoryRepo,
      transactionRepository: transactionRepo,
      groupDataSource: GroupRemoteDataSource(apiClient),
      friendDataSource: FriendRemoteDataSource(apiClient),
      aiTransactionDataSource: MockAiTransactionDataSource(
        walletRepository: walletRepo,
        categoryRepository: categoryRepo,
        transactionRepository: transactionRepo,
      ),
      allocationRuleDataSource: MockAllocationRuleDataSource(),
      isMock: true,
    );
  }

  factory AppDependencies.remote({AuthSession? authSession}) {
    final session = authSession ?? AuthSession.instance;
    final apiClient = ApiClient(authSession: session);
    final authApi = AuthAPI(apiClient: apiClient);
    final authRepo = AuthRepo(api: authApi, authSession: session);
    final budgetDataSource = HttpBudgetRemoteDataSource(apiClient: apiClient);
    final walletDataSource = ApiWalletRemoteDataSource(apiClient: apiClient);
    final categoryDataSource = ApiCategoryRemoteDataSource(
      apiClient: apiClient,
    );
    final transactionDataSource = ApiTransactionRemoteDataSource(
      apiClient: apiClient,
    );
    return AppDependencies._(
      authSession: session,
      apiClient: apiClient,
      authRepo: authRepo,
      adminRepository: AdminRepository(apiClient: apiClient),
      budgetRepository: BudgetRepositoryImpl(
        remoteDataSource: budgetDataSource,
      ),
      walletRepository: WalletRepositoryImpl(
        remoteDataSource: walletDataSource,
      ),
      categoryRepository: CategoryRepositoryImpl(
        remoteDataSource: categoryDataSource,
      ),
      transactionRepository: TransactionRepositoryImpl(
        remoteDataSource: transactionDataSource,
      ),
      groupDataSource: GroupRemoteDataSource(apiClient),
      friendDataSource: FriendRemoteDataSource(apiClient),
      aiTransactionDataSource: ApiAiTransactionDataSource(apiClient: apiClient),
      allocationRuleDataSource: ApiAllocationRuleDataSource(
        apiClient: apiClient,
      ),
      isMock: false,
    );
  }

  final AuthSession authSession;
  final ApiClient apiClient;
  final AuthRepo authRepo;
  final AdminRepository adminRepository;
  final BudgetRepository budgetRepository;
  final WalletRepository walletRepository;
  final CategoryRepository categoryRepository;
  final TransactionRepository transactionRepository;
  final GroupRemoteDataSource groupDataSource;
  final FriendRemoteDataSource friendDataSource;
  final AiTransactionDataSource aiTransactionDataSource;
  final AllocationRuleDataSource allocationRuleDataSource;
  final bool isMock;

  static WalletTransactionItem _toWalletTxItem(TransactionEntity tx) {
    return WalletTransactionItem(
      id: tx.id,
      title: tx.title,
      transactionType: tx.type.apiValue,
      amount: tx.amount,
      transactionTime: tx.transactionTime,
      transactionCode: tx.transactionCode,
      note: tx.note,
      walletId: tx.walletId,
      walletName: tx.walletName,
      categoryId: tx.categoryId,
      categoryName: tx.categoryName,
      categoryType: tx.categoryType?.apiValue,
    );
  }
}
