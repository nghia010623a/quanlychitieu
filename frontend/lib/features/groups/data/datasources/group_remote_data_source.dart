import '../../../../core/network/api_client.dart';
import '../../../../core/storage/auth_session.dart';
import '../models/group_models.dart';

class GroupRemoteDataSource {
  GroupRemoteDataSource([ApiClient? apiClient])
    : _client = apiClient ?? ApiClient(authSession: AuthSession.instance);

  final ApiClient _client;

  Future<List<FinanceGroupModel>> getMyGroups() async {
    final res = await _client.get('/api/groups');
    if (res is! List) return [];
    return res
        .map((e) => FinanceGroupModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<FinanceGroupModel> getGroupDetail(int groupId) async {
    final res = await _client.get('/api/groups/$groupId');
    return FinanceGroupModel.fromJson(res as Map<String, dynamic>);
  }

  Future<FinanceGroupModel> createGroup({
    required String name,
    String purpose = '',
  }) async {
    final res = await _client.post(
      '/api/groups',
      body: {'groupName': name, 'purpose': purpose},
    );
    return FinanceGroupModel.fromJson(res as Map<String, dynamic>);
  }

  Future<GroupMemberListModel> getGroupMembers(int groupId) async {
    final res = await _client.get('/api/groups/$groupId/members');
    return GroupMemberListModel.fromJson(res as Map<String, dynamic>);
  }

  Future<void> inviteMembers(int groupId, List<int> userIds) async {
    await _client.post(
      '/api/groups/$groupId/members',
      body: {'userIds': userIds},
    );
  }

  Future<void> revokeInvite(int groupId, int userId) async {
    await _client.delete('/api/groups/$groupId/invites/$userId');
  }

  Future<List<GroupInviteModel>> getMyGroupInvites() async {
    final res = await _client.get('/api/groups/invites');
    if (res is! List) return [];
    return res
        .map((e) => GroupInviteModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> respondGroupInvite(int groupId, bool accept) async {
    await _client.post(
      '/api/groups/$groupId/invites/respond',
      body: {'accept': accept},
    );
  }

  Future<void> updateMemberRole(int groupId, int userId, String role) async {
    await _client.put(
      '/api/groups/$groupId/members/$userId/role',
      body: {'role': role},
    );
  }

  Future<void> removeMember(int groupId, int userId) async {
    await _client.delete('/api/groups/$groupId/members/$userId');
  }

  Future<void> leaveGroup(int groupId) async {
    await _client.post('/api/groups/$groupId/leave');
  }

  Future<GroupContributionModel> contributeToGroup(
    int groupId, {
    int? sourceWalletId,
    required double amount,
    String note = '',
  }) async {
    final body = <String, dynamic>{'amount': amount, 'description': note};
    if (sourceWalletId != null) {
      body['sourceWalletId'] = sourceWalletId;
    }
    final res = await _client.post(
      '/api/groups/$groupId/contribute',
      body: body,
    );
    return GroupContributionModel.fromJson(res as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> createPayosContribution(
    int groupId, {
    required double amount,
    String note = '',
  }) async {
    final res = await _client.post(
      '/api/groups/$groupId/payments/payos',
      body: {'amount': amount, 'description': note},
    );
    return (res as Map).map((key, value) => MapEntry('$key', value));
  }

  Future<Map<String, dynamic>> getPayosPaymentStatus(
    int groupId,
    int paymentId,
  ) async {
    final res = await _client.get('/api/groups/$groupId/payments/$paymentId');
    return (res as Map).map((key, value) => MapEntry('$key', value));
  }

  Future<Map<String, dynamic>> requestWithdrawal(
    int groupId, {
    required double amount,
    required String bankName,
    required String accountNumber,
    required String accountName,
    String note = '',
  }) async {
    final res = await _client.post(
      '/api/groups/$groupId/withdrawals',
      body: {
        'amount': amount,
        'bankName': bankName,
        'accountNumber': accountNumber,
        'accountName': accountName,
        'note': note,
      },
    );
    return (res as Map).map((key, value) => MapEntry('$key', value));
  }

  Future<List<GroupContributionModel>> getContributionHistory(
    int groupId,
  ) async {
    final res = await _client.get('/api/groups/$groupId/contributions');
    if (res is! List) return [];
    return res
        .map((e) => GroupContributionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PersonalWalletOptionModel>> getPersonalWallets() async {
    final res = await _client.get('/api/wallets');
    if (res is Map<String, dynamic>) {
      final rawList =
          (res['wallets'] ?? res['personalWallets'] ?? res['items']) as List?;
      if (rawList != null) {
        return rawList
            .map(
              (e) =>
                  PersonalWalletOptionModel.fromJson(e as Map<String, dynamic>),
            )
            .where((w) => w.walletId > 0)
            .toList();
      }
    } else if (res is List) {
      return res
          .map(
            (e) =>
                PersonalWalletOptionModel.fromJson(e as Map<String, dynamic>),
          )
          .where((w) => w.walletId > 0)
          .toList();
    }
    return [];
  }

  Future<FinanceGroupModel> updateGroup({
    required int groupId,
    required String groupName,
    String purpose = '',
  }) async {
    final res = await _client.put(
      '/api/groups/$groupId',
      body: {'groupName': groupName, 'purpose': purpose},
    );
    return FinanceGroupModel.fromJson(res as Map<String, dynamic>);
  }
}
