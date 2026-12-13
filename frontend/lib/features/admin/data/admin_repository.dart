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

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    userId: _asInt(json['userId']),
    nickname: (json['nickname'] ?? '').toString(),
    fullName: json['fullName']?.toString(),
    email: json['email']?.toString(),
    phone: json['phone']?.toString(),
    status: (json['status'] ?? 'ACTIVE').toString().toUpperCase(),
    role: (json['role'] ?? 'USER').toString().toUpperCase(),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
  );
}

class AdminUsersPage {
  const AdminUsersPage({
    required this.totalUsers,
    required this.activeUsers,
    required this.lockedUsers,
    required this.disabledUsers,
    required this.page,
    required this.size,
    required this.totalPages,
    required this.users,
  });

  final int totalUsers;
  final int activeUsers;
  final int lockedUsers;
  final int disabledUsers;
  final int page;
  final int size;
  final int totalPages;
  final List<AdminUser> users;

  factory AdminUsersPage.fromJson(Map<String, dynamic> json) => AdminUsersPage(
    totalUsers: _asInt(json['totalUsers']),
    activeUsers: _asInt(json['activeUsers']),
    lockedUsers: _asInt(json['lockedUsers']),
    disabledUsers: _asInt(json['disabledUsers']),
    page: _asInt(json['page']),
    size: _asInt(json['size']),
    totalPages: _asInt(json['totalPages']),
    users: (json['users'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AdminUser.fromJson)
        .toList(growable: false),
  );
}

class AdminRepository {
  const AdminRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<AdminUsersPage> getUsers({
    String? query,
    String? status,
    int page = 0,
    int size = 20,
  }) async {
    final response = await apiClient.get(
      '/api/admin/users',
      queryParameters: {
        'query': query?.trim().isEmpty == true ? null : query?.trim(),
        'status': status == null || status == 'ALL' ? null : status,
        'page': page,
        'size': size,
      },
    );
    return AdminUsersPage.fromJson(_asMap(response));
  }

  Future<AdminUser> updateStatus(int userId, String status) async {
    final response = await apiClient.patch(
      '/api/admin/users/$userId/status',
      body: {'status': status},
    );
    return AdminUser.fromJson(_asMap(response));
  }

  Future<Map<String, dynamic>> getOverview() async =>
      _asMap(await apiClient.get('/api/admin/overview'));
  Future<List<Map<String, dynamic>>> getCategories() async =>
      _asList(await apiClient.get('/api/admin/categories'));
  Future<Map<String, dynamic>> createCategory(String name, String type) async =>
      _asMap(
        await apiClient.post(
          '/api/admin/categories',
          body: {'name': name, 'type': type},
        ),
      );
  Future<Map<String, dynamic>> updateCategory(
    int id,
    String name,
    String type,
  ) async => _asMap(
    await apiClient.put(
      '/api/admin/categories/$id',
      body: {'name': name, 'type': type},
    ),
  );
  Future<void> deleteCategory(int id) async {
    await apiClient.delete('/api/admin/categories/$id');
  }

  Future<Map<String, dynamic>> getTransactions({
    String? query,
    String? type,
    String? status,
    int page = 0,
    int size = 20,
  }) async => _asMap(
    await apiClient.get(
      '/api/admin/transactions',
      queryParameters: {
        'query': query,
        'type': type == 'ALL' ? null : type,
        'status': status == 'ALL' ? null : status,
        'page': page,
        'size': size,
      },
    ),
  );
  Future<Map<String, dynamic>> getReports({
    DateTime? from,
    DateTime? to,
  }) async => _asMap(
    await apiClient.get(
      '/api/admin/reports',
      queryParameters: {
        'from': from?.toIso8601String().substring(0, 10),
        'to': to?.toIso8601String().substring(0, 10),
      },
    ),
  );
  Future<List<Map<String, dynamic>>> getPendingWithdrawals() async =>
      _asList(await apiClient.get('/api/admin/group-withdrawals'));
  Future<Map<String, dynamic>> decideWithdrawal(
    int id, {
    required bool approved,
    String? note,
  }) async => _asMap(
    await apiClient.patch(
      '/api/admin/group-withdrawals/$id',
      body: {'approved': approved, 'note': note},
    ),
  );
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  throw const FormatException('Phản hồi quản trị không đúng định dạng');
}

int _asInt(dynamic value) => value is int ? value : int.tryParse('$value') ?? 0;

List<Map<String, dynamic>> _asList(dynamic value) =>
    (value as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => item.map((key, value) => MapEntry('$key', value)))
        .toList(growable: false);
