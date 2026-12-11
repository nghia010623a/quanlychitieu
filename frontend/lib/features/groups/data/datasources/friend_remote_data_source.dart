// import '../../../../core/network/api_client.dart';
// import '../../../../core/storage/auth_session.dart';
// import '../models/friend_models.dart';
//
// class FriendRemoteDataSource {
//   FriendRemoteDataSource([ApiClient? apiClient])
//       : _client = apiClient ?? ApiClient(authSession: AuthSession.instance);
//
//   final ApiClient _client;
//
//   Future<List<FriendUserModel>> searchByPhone(String phone) async {
//     final trimmed = phone.trim();
//     if (trimmed.isEmpty) return [];
//     final res = await _client.get(
//       '/api/friends/search',
//       queryParameters: {'phone': trimmed},
//     );
//     if (res is! List) return [];
//     return res
//         .map((e) => FriendUserModel.fromJson(e as Map<String, dynamic>))
//         .toList();
//   }
//
//   Future<void> sendRequest(int receiverId) async {
//     await _client.post(
//       '/api/friends/requests',
//       body: {'receiverId': receiverId},
//     );
//   }
//
//   Future<List<FriendUserModel>> getFriends() async {
//     final res = await _client.get('/api/friends');
//     if (res is! List) return [];
//     return res
//         .map((e) => FriendUserModel.fromJson(e as Map<String, dynamic>))
//         .toList();
//   }
//
//   Future<List<FriendRequestModel>> getIncomingRequests() async {
//     final res = await _client.get('/api/friends/requests/incoming');
//     if (res is! List) return [];
//     return res
//         .map((e) => FriendRequestModel.fromJson(e as Map<String, dynamic>))
//         .toList();
//   }
//
//   Future<List<FriendRequestModel>> getOutgoingRequests() async {
//     final res = await _client.get('/api/friends/requests/outgoing');
//     if (res is! List) return [];
//     return res
//         .map((e) => FriendRequestModel.fromJson(e as Map<String, dynamic>))
//         .toList();
//   }
//
//   Future<void> respondIncoming(int requestId, bool accept) async {
//     final action = accept ? 'accept' : 'decline';
//     await _client.post('/api/friends/requests/$requestId/$action');
//   }
//
//   Future<void> cancelOutgoing(int requestId) async {
//     await _client.delete('/api/friends/requests/$requestId');
//   }
//
//   Future<void> unfriend(int friendUserId) async {
//     await _client.delete('/api/friends/$friendUserId');
//   }
// }



import '../../../../core/network/api_client.dart';
import '../../../../core/storage/auth_session.dart';
import '../models/friend_models.dart';

class FriendRemoteDataSource {
  FriendRemoteDataSource([ApiClient? apiClient])
      : _client = apiClient ?? ApiClient(authSession: AuthSession.instance);

  final ApiClient _client;

  Future<List<FriendUserModel>> searchUsers(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return [];
    final res = await _client.get(
      '/api/friends/search',
      queryParameters: {'keyword': trimmed},
    );
    if (res is! List) return [];
    return res
        .map((e) => FriendUserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FriendUserModel>> searchByPhone(String phone) {
    return searchUsers(phone);
  }

  Future<void> sendRequest(int receiverId) async {
    await _client.post(
      '/api/friends/requests',
      body: {'receiverId': receiverId},
    );
  }

  Future<List<FriendUserModel>> getFriends() async {
    final res = await _client.get('/api/friends');
    if (res is! List) return [];
    return res
        .map((e) => FriendUserModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FriendRequestModel>> getIncomingRequests() async {
    final res = await _client.get('/api/friends/requests/incoming');
    if (res is! List) return [];
    return res
        .map((e) => FriendRequestModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FriendRequestModel>> getOutgoingRequests() async {
    final res = await _client.get('/api/friends/requests/outgoing');
    if (res is! List) return [];
    return res
        .map((e) => FriendRequestModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> respondIncoming(int requestId, bool accept) async {
    final action = accept ? 'accept' : 'decline';
    await _client.post('/api/friends/requests/$requestId/$action');
  }

  Future<void> cancelOutgoing(int requestId) async {
    await _client.delete('/api/friends/requests/$requestId');
  }

  Future<void> unfriend(int friendUserId) async {
    await _client.delete('/api/friends/$friendUserId');
  }
}