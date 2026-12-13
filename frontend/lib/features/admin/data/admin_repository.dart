import '../../../core/network/api_client.dart';

class AdminUser {
  const AdminUser({
    required this.userId,
    required this.nickname,
    required this.status,
    required this.role,
    this.fullName,
    this.email,
    this.phone,
    this.createdAt,
  });

  final int userId;
  final String nickname;
  final String status;
  final String role;
  final String? fullName;
  final String? email;
  final String? phone;
  final DateTime? createdAt;

  String get displayName =>
      fullName != null && fullName!.trim().isNotEmpty ? fullName!.trim() : nickname;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    userId: _asInt(json['userId']),
    nickname: _asStr(json['nickname']),
    fullName: _asNullableStr(json['fullName']),
    email: _asNullableStr(json['email']),
    phone: _asNullableStr(json['phone']),
    status: _asStr(json['status'], fallback: 'ACTIVE').toUpperCase(),
    role: _asStr(json['role'], fallback: 'USER').toUpperCase(),
    createdAt: DateTime.tryParse(_asStr(json['createdAt'])),
  );
}

class AdminUsersPage {
  const AdminUsersPage({
    required this.totalUsers,
    required this.activeUsers,
    required this.lockedUsers,
    required this.disabledUsers,
    required this.adminUsers,
    required this.page,
    required this.size,
    required this.totalPages,
    required this.users,
  });

  final int totalUsers;
  final int activeUsers;
  final int lockedUsers;
  final int disabledUsers;
  final int adminUsers;
  final int page;
  final int size;
  final int totalPages;
  final List<AdminUser> users;

  factory AdminUsersPage.fromJson(Map<String, dynamic> json) => AdminUsersPage(
    totalUsers: _asInt(json['totalUsers']),
    activeUsers: _asInt(json['activeUsers']),
    lockedUsers: _asInt(json['lockedUsers']),
    disabledUsers: _asInt(json['disabledUsers']),
    adminUsers: _asInt(json['adminUsers']),
    page: _asInt(json['page']),
    size: _asInt(json['size']),
    totalPages: _asInt(json['totalPages']),
    users: (json['users'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminUser.fromJson(_asMap(e)))
        .toList(growable: false),
  );
}

class AdminUserWallet {
  const AdminUserWallet({
    required this.walletId,
    required this.walletName,
    required this.walletType,
    required this.balance,
    required this.currency,
    required this.status,
  });

  final int walletId;
  final String walletName;
  final String walletType;
  final double balance;
  final String currency;
  final String status;

  factory AdminUserWallet.fromJson(Map<String, dynamic> json) => AdminUserWallet(
    walletId: _asInt(json['walletId']),
    walletName: _asStr(json['walletName']),
    walletType: _asStr(json['walletType'], fallback: 'PERSONAL').toUpperCase(),
    balance: _asDouble(json['balance']),
    currency: _asStr(json['currency'], fallback: 'VND'),
    status: _asStr(json['status'], fallback: 'ACTIVE').toUpperCase(),
  );
}

class AdminUserTransactionSummary {
  const AdminUserTransactionSummary({
    required this.transactionId,
    required this.transactionCode,
    required this.transactionType,
    required this.status,
    required this.amount,
    required this.description,
    required this.categoryName,
    this.transactionTime,
  });

  final int transactionId;
  final String transactionCode;
  final String transactionType;
  final String status;
  final double amount;
  final String description;
  final String categoryName;
  final DateTime? transactionTime;

  factory AdminUserTransactionSummary.fromJson(Map<String, dynamic> json) =>
      AdminUserTransactionSummary(
        transactionId: _asInt(json['transactionId']),
        transactionCode: _asStr(json['transactionCode']),
        transactionType: _asStr(json['transactionType']).toUpperCase(),
        status: _asStr(json['status'], fallback: 'SUCCESS').toUpperCase(),
        amount: _asDouble(json['amount']),
        description: _asStr(json['description']),
        categoryName: _asStr(json['categoryName'], fallback: 'Chưa phân loại'),
        transactionTime: DateTime.tryParse(_asStr(json['transactionTime'])),
      );
}

class AdminUserDetail {
  const AdminUserDetail({
    required this.userId,
    required this.nickname,
    required this.status,
    required this.role,
    required this.activeSessions,
    required this.transactionCount,
    required this.totalBalance,
    required this.wallets,
    required this.recentTransactions,
    this.fullName,
    this.email,
    this.phone,
    this.createdAt,
    this.updatedAt,
  });

  final int userId;
  final String nickname;
  final String? fullName;
  final String? email;
  final String? phone;
  final String status;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int activeSessions;
  final int transactionCount;
  final double totalBalance;
  final List<AdminUserWallet> wallets;
  final List<AdminUserTransactionSummary> recentTransactions;

  String get displayName =>
      fullName != null && fullName!.trim().isNotEmpty ? fullName!.trim() : nickname;

  factory AdminUserDetail.fromJson(Map<String, dynamic> json) => AdminUserDetail(
    userId: _asInt(json['userId']),
    nickname: _asStr(json['nickname']),
    fullName: _asNullableStr(json['fullName']),
    email: _asNullableStr(json['email']),
    phone: _asNullableStr(json['phone']),
    status: _asStr(json['status'], fallback: 'ACTIVE').toUpperCase(),
    role: _asStr(json['role'], fallback: 'USER').toUpperCase(),
    createdAt: DateTime.tryParse(_asStr(json['createdAt'])),
    updatedAt: DateTime.tryParse(_asStr(json['updatedAt'])),
    activeSessions: _asInt(json['activeSessions']),
    transactionCount: _asInt(json['transactionCount']),
    totalBalance: _asDouble(json['totalBalance']),
    wallets: (json['wallets'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminUserWallet.fromJson(_asMap(e)))
        .toList(growable: false),
    recentTransactions: (json['recentTransactions'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminUserTransactionSummary.fromJson(_asMap(e)))
        .toList(growable: false),
  );
}

class AdminMonthlyPoint {
  const AdminMonthlyPoint({
    required this.month,
    required this.income,
    required this.expense,
  });

  final String month;
  final double income;
  final double expense;

  factory AdminMonthlyPoint.fromJson(Map<String, dynamic> json) => AdminMonthlyPoint(
    month: _asStr(json['month']),
    income: _asDouble(json['income']),
    expense: _asDouble(json['expense']),
  );
}

class AdminTransactionItem {
  const AdminTransactionItem({
    required this.id,
    required this.code,
    required this.type,
    required this.amount,
    required this.description,
    required this.status,
    required this.owner,
    required this.ownerFullName,
    required this.source,
    required this.category,
    required this.sourceWallet,
    required this.destinationWallet,
    required this.receiptImageUrl,
    this.time,
  });

  final int id;
  final String code;
  final String type;
  final double amount;
  final String description;
  final String status;
  final DateTime? time;
  final String owner;
  final String ownerFullName;
  final String source;
  final String category;
  final String sourceWallet;
  final String destinationWallet;
  final String receiptImageUrl;

  factory AdminTransactionItem.fromJson(Map<String, dynamic> json) =>
      AdminTransactionItem(
        id: _asInt(json['id']),
        code: _asStr(json['code']),
        type: _asStr(json['type']).toUpperCase(),
        amount: _asDouble(json['amount']),
        description: _asStr(json['description']),
        status: _asStr(json['status'], fallback: 'SUCCESS').toUpperCase(),
        time: DateTime.tryParse(_asStr(json['time'])),
        owner: _asStr(json['owner']),
        ownerFullName: _asStr(json['ownerFullName']),
        source: _asStr(json['source'], fallback: 'MANUAL').toUpperCase(),
        category: _asStr(json['category'], fallback: 'Chưa phân loại'),
        sourceWallet: _asStr(json['sourceWallet']),
        destinationWallet: _asStr(json['destinationWallet']),
        receiptImageUrl: _asStr(json['receiptImageUrl']),
      );
}

class AdminTransactionsPage {
  const AdminTransactionsPage({
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.items,
  });

  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final List<AdminTransactionItem> items;

  factory AdminTransactionsPage.fromJson(Map<String, dynamic> json) =>
      AdminTransactionsPage(
        page: _asInt(json['page']),
        size: _asInt(json['size']),
        totalElements: _asInt(json['totalElements']),
        totalPages: _asInt(json['totalPages']),
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => AdminTransactionItem.fromJson(_asMap(e)))
            .toList(growable: false),
      );
}

class AdminOverview {
  const AdminOverview({
    required this.users,
    required this.activeUsers,
    required this.lockedUsers,
    required this.disabledUsers,
    required this.adminUsers,
    required this.categories,
    required this.transactions,
    required this.activeTransactions,
    required this.totalIncome,
    required this.totalExpense,
    required this.thisMonthIncome,
    required this.thisMonthExpense,
    required this.groups,
    required this.activeGroups,
    required this.pendingWithdrawals,
    required this.pendingWithdrawalAmount,
    required this.monthlySeries,
    required this.recentTransactions,
  });

  final int users;
  final int activeUsers;
  final int lockedUsers;
  final int disabledUsers;
  final int adminUsers;
  final int categories;
  final int transactions;
  final int activeTransactions;
  final double totalIncome;
  final double totalExpense;
  final double thisMonthIncome;
  final double thisMonthExpense;
  final int groups;
  final int activeGroups;
  final int pendingWithdrawals;
  final double pendingWithdrawalAmount;
  final List<AdminMonthlyPoint> monthlySeries;
  final List<AdminTransactionItem> recentTransactions;

  factory AdminOverview.fromJson(Map<String, dynamic> json) => AdminOverview(
    users: _asInt(json['users']),
    activeUsers: _asInt(json['activeUsers']),
    lockedUsers: _asInt(json['lockedUsers']),
    disabledUsers: _asInt(json['disabledUsers']),
    adminUsers: _asInt(json['adminUsers']),
    categories: _asInt(json['categories']),
    transactions: _asInt(json['transactions']),
    activeTransactions: _asInt(json['activeTransactions']),
    totalIncome: _asDouble(json['totalIncome']),
    totalExpense: _asDouble(json['totalExpense']),
    thisMonthIncome: _asDouble(json['thisMonthIncome']),
    thisMonthExpense: _asDouble(json['thisMonthExpense']),
    groups: _asInt(json['groups']),
    activeGroups: _asInt(json['activeGroups']),
    pendingWithdrawals: _asInt(json['pendingWithdrawals']),
    pendingWithdrawalAmount: _asDouble(json['pendingWithdrawalAmount']),
    monthlySeries: (json['monthlySeries'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminMonthlyPoint.fromJson(_asMap(e)))
        .toList(growable: false),
    recentTransactions: (json['recentTransactions'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminTransactionItem.fromJson(_asMap(e)))
        .toList(growable: false),
  );
}

class AdminCategoryItem {
  const AdminCategoryItem({
    required this.id,
    required this.name,
    required this.type,
    required this.isDefault,
    required this.owner,
    required this.usageCount,
    this.createdAt,
  });

  final int id;
  final String name;
  final String type;
  final bool isDefault;
  final String owner;
  final int usageCount;
  final DateTime? createdAt;

  factory AdminCategoryItem.fromJson(Map<String, dynamic> json) =>
      AdminCategoryItem(
        id: _asInt(json['id']),
        name: _asStr(json['name']),
        type: _asStr(json['type'], fallback: 'EXPENSE').toUpperCase(),
        isDefault: json['isDefault'] == true,
        owner: _asStr(json['owner'], fallback: 'Hệ thống'),
        usageCount: _asInt(json['usageCount']),
        createdAt: DateTime.tryParse(_asStr(json['createdAt'])),
      );
}

class AdminCategoryBreakdown {
  const AdminCategoryBreakdown({
    required this.categoryName,
    required this.amount,
    required this.count,
  });

  final String categoryName;
  final double amount;
  final int count;

  factory AdminCategoryBreakdown.fromJson(Map<String, dynamic> json) =>
      AdminCategoryBreakdown(
        categoryName: _asStr(json['categoryName'], fallback: 'Chưa phân loại'),
        amount: _asDouble(json['amount']),
        count: _asInt(json['count']),
      );
}

class AdminSourceBreakdown {
  const AdminSourceBreakdown({
    required this.source,
    required this.amount,
    required this.count,
  });

  final String source;
  final double amount;
  final int count;

  factory AdminSourceBreakdown.fromJson(Map<String, dynamic> json) =>
      AdminSourceBreakdown(
        source: _asStr(json['source'], fallback: 'MANUAL').toUpperCase(),
        amount: _asDouble(json['amount']),
        count: _asInt(json['count']),
      );
}

class AdminReportData {
  const AdminReportData({
    required this.from,
    required this.to,
    required this.transactions,
    required this.income,
    required this.expense,
    required this.net,
    required this.incomeCount,
    required this.expenseCount,
    required this.series,
    required this.topExpenseCategories,
    required this.topIncomeCategories,
    required this.sourceBreakdown,
  });

  final String from;
  final String to;
  final int transactions;
  final double income;
  final double expense;
  final double net;
  final int incomeCount;
  final int expenseCount;
  final List<AdminMonthlyPoint> series;
  final List<AdminCategoryBreakdown> topExpenseCategories;
  final List<AdminCategoryBreakdown> topIncomeCategories;
  final List<AdminSourceBreakdown> sourceBreakdown;

  factory AdminReportData.fromJson(Map<String, dynamic> json) => AdminReportData(
    from: _asStr(json['from']),
    to: _asStr(json['to']),
    transactions: _asInt(json['transactions']),
    income: _asDouble(json['income']),
    expense: _asDouble(json['expense']),
    net: _asDouble(json['net']),
    incomeCount: _asInt(json['incomeCount']),
    expenseCount: _asInt(json['expenseCount']),
    series: (json['series'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminMonthlyPoint.fromJson(_asMap(e)))
        .toList(growable: false),
    topExpenseCategories:
        (json['topExpenseCategories'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => AdminCategoryBreakdown.fromJson(_asMap(e)))
            .toList(growable: false),
    topIncomeCategories:
        (json['topIncomeCategories'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => AdminCategoryBreakdown.fromJson(_asMap(e)))
            .toList(growable: false),
    sourceBreakdown: (json['sourceBreakdown'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((e) => AdminSourceBreakdown.fromJson(_asMap(e)))
        .toList(growable: false),
  );
}

class AdminGroupItem {
  const AdminGroupItem({
    required this.groupId,
    required this.groupName,
    required this.purpose,
    required this.status,
    required this.ownerNickname,
    required this.ownerFullName,
    required this.memberCount,
    required this.balance,
    required this.currency,
    this.createdAt,
  });

  final int groupId;
  final String groupName;
  final String purpose;
  final String status;
  final String ownerNickname;
  final String ownerFullName;
  final int memberCount;
  final double balance;
  final String currency;
  final DateTime? createdAt;

  factory AdminGroupItem.fromJson(Map<String, dynamic> json) => AdminGroupItem(
    groupId: _asInt(json['groupId']),
    groupName: _asStr(json['groupName']),
    purpose: _asStr(json['purpose']),
    status: _asStr(json['status'], fallback: 'ACTIVE').toUpperCase(),
    ownerNickname: _asStr(json['ownerNickname']),
    ownerFullName: _asStr(json['ownerFullName']),
    memberCount: _asInt(json['memberCount']),
    balance: _asDouble(json['balance']),
    currency: _asStr(json['currency'], fallback: 'VND'),
    createdAt: DateTime.tryParse(_asStr(json['createdAt'])),
  );
}

class AdminWithdrawalItem {
  const AdminWithdrawalItem({
    required this.withdrawalId,
    required this.groupId,
    required this.groupName,
    required this.groupBalance,
    required this.requestedByNickname,
    required this.requestedByFullName,
    required this.processedByNickname,
    required this.amount,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    required this.status,
    required this.note,
    required this.adminNote,
    this.createdAt,
    this.processedAt,
  });

  final int withdrawalId;
  final int groupId;
  final String groupName;
  final double groupBalance;
  final String requestedByNickname;
  final String requestedByFullName;
  final String processedByNickname;
  final double amount;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final String status;
  final String note;
  final String adminNote;
  final DateTime? createdAt;
  final DateTime? processedAt;

  factory AdminWithdrawalItem.fromJson(Map<String, dynamic> json) =>
      AdminWithdrawalItem(
        withdrawalId: _asInt(json['withdrawalId']),
        groupId: _asInt(json['groupId']),
        groupName: _asStr(json['groupName']),
        groupBalance: _asDouble(json['groupBalance']),
        requestedByNickname: _asStr(json['requestedByNickname']),
        requestedByFullName: _asStr(json['requestedByFullName']),
        processedByNickname: _asStr(json['processedByNickname']),
        amount: _asDouble(json['amount']),
        bankName: _asStr(json['bankName']),
        accountNumber: _asStr(json['accountNumber']),
        accountName: _asStr(json['accountName']),
        status: _asStr(json['status'], fallback: 'PENDING').toUpperCase(),
        note: _asStr(json['note']),
        adminNote: _asStr(json['adminNote']),
        createdAt: DateTime.tryParse(_asStr(json['createdAt'])),
        processedAt: DateTime.tryParse(_asStr(json['processedAt'])),
      );
}

class AdminRepository {
  const AdminRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<AdminUsersPage> getUsers({
    String? query,
    String? status,
    String? role,
    int page = 0,
    int size = 20,
  }) async {
    final response = await apiClient.get(
      '/api/admin/users',
      queryParameters: {
        'query': query?.trim().isEmpty == true ? null : query?.trim(),
        'status': status == null || status == 'ALL' ? null : status,
        'role': role == null || role == 'ALL' ? null : role,
        'page': page,
        'size': size,
      },
    );
    return AdminUsersPage.fromJson(_asMap(response));
  }

  Future<AdminUserDetail> getUserDetail(int userId) async {
    final response = await apiClient.get('/api/admin/users/$userId');
    return AdminUserDetail.fromJson(_asMap(response));
  }

  Future<AdminUser> updateStatus(int userId, String status) async {
    final response = await apiClient.patch(
      '/api/admin/users/$userId/status',
      body: {'status': status},
    );
    return AdminUser.fromJson(_asMap(response));
  }

  Future<AdminUser> updateRole(int userId, String role) async {
    final response = await apiClient.patch(
      '/api/admin/users/$userId/role',
      body: {'role': role},
    );
    return AdminUser.fromJson(_asMap(response));
  }

  Future<int> revokeUserSessions(int userId) async {
    final response = _asMap(
      await apiClient.post('/api/admin/users/$userId/revoke-sessions'),
    );
    return _asInt(response['revokedSessions']);
  }

  Future<AdminOverview> getOverview() async =>
      AdminOverview.fromJson(_asMap(await apiClient.get('/api/admin/overview')));

  Future<List<AdminCategoryItem>> getCategories() async =>
      _asList(await apiClient.get('/api/admin/categories'))
          .map(AdminCategoryItem.fromJson)
          .toList(growable: false);

  Future<AdminCategoryItem> createCategory(String name, String type) async =>
      AdminCategoryItem.fromJson(
        _asMap(
          await apiClient.post(
            '/api/admin/categories',
            body: {'name': name, 'type': type},
          ),
        ),
      );

  Future<AdminCategoryItem> updateCategory(
    int id,
    String name,
    String type,
  ) async => AdminCategoryItem.fromJson(
    _asMap(
      await apiClient.put(
        '/api/admin/categories/$id',
        body: {'name': name, 'type': type},
      ),
    ),
  );

  Future<void> deleteCategory(int id) async {
    await apiClient.delete('/api/admin/categories/$id');
  }

  Future<AdminTransactionsPage> getTransactions({
    String? query,
    String? type,
    String? status,
    DateTime? from,
    DateTime? to,
    int page = 0,
    int size = 20,
  }) async => AdminTransactionsPage.fromJson(
    _asMap(
      await apiClient.get(
        '/api/admin/transactions',
        queryParameters: {
          'query': query?.trim().isEmpty == true ? null : query?.trim(),
          'type': type == null || type == 'ALL' ? null : type,
          'status': status == null || status == 'ALL' ? null : status,
          'from': from?.toIso8601String().substring(0, 10),
          'to': to?.toIso8601String().substring(0, 10),
          'page': page,
          'size': size,
        },
      ),
    ),
  );

  Future<AdminReportData> getReports({DateTime? from, DateTime? to}) async =>
      AdminReportData.fromJson(
        _asMap(
          await apiClient.get(
            '/api/admin/reports',
            queryParameters: {
              'from': from?.toIso8601String().substring(0, 10),
              'to': to?.toIso8601String().substring(0, 10),
            },
          ),
        ),
      );

  Future<List<AdminGroupItem>> getGroups({
    String? query,
    String? status,
  }) async =>
      _asList(
        await apiClient.get(
          '/api/admin/groups',
          queryParameters: {
            'query': query?.trim().isEmpty == true ? null : query?.trim(),
            'status': status == null || status == 'ALL' ? null : status,
          },
        ),
      ).map(AdminGroupItem.fromJson).toList(growable: false);

  Future<AdminGroupItem> updateGroupStatus(int groupId, String status) async =>
      AdminGroupItem.fromJson(
        _asMap(
          await apiClient.patch(
            '/api/admin/groups/$groupId/status',
            body: {'status': status},
          ),
        ),
      );

  Future<List<AdminWithdrawalItem>> getWithdrawals({
    String status = 'ALL',
  }) async =>
      _asList(
        await apiClient.get(
          '/api/admin/group-withdrawals',
          queryParameters: {'status': status},
        ),
      ).map(AdminWithdrawalItem.fromJson).toList(growable: false);

  Future<AdminWithdrawalItem> decideWithdrawal(
    int id, {
    required bool approved,
    String? note,
  }) async => AdminWithdrawalItem.fromJson(
    _asMap(
      await apiClient.patch(
        '/api/admin/group-withdrawals/$id',
        body: {'approved': approved, 'note': note},
      ),
    ),
  );
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  throw const FormatException('Phản hồi quản trị không đúng định dạng');
}

int _asInt(dynamic value) => value is int ? value : int.tryParse('$value') ?? 0;

double _asDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0.0;

String _asStr(dynamic value, {String fallback = ''}) =>
    value == null ? fallback : value.toString();

String? _asNullableStr(dynamic value) {
  final str = value?.toString();
  return str == null || str.isEmpty ? null : str;
}

List<Map<String, dynamic>> _asList(dynamic value) =>
    (value as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map(_asMap)
        .toList(growable: false);
