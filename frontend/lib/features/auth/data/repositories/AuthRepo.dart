import '../../../../core/storage/auth_session.dart';
import '../datasources/AuthAPI.dart';

class AuthRepo {
  AuthRepo({AuthAPI? api, AuthSession? authSession})
    : authSession = authSession ?? AuthSession.instance,
      api = api ?? AuthAPI();

  final AuthAPI api;
  final AuthSession authSession;

  Future<Map<String, dynamic>> login({
    required String nickname,
    required String password,
  }) async {
    final result = await api.login(
      identifier: nickname,
      password: password,
    );
    authSession.saveFromAuthResponse(result);
    return result;
  }

  Future<AuthUser?> fetchCurrentUser() async {
    final json = await api.getCurrentUser();
    authSession.updateUser(json);
    return authSession.currentUser;
  }

  Future<void> logout() async {
    final currentRefresh = authSession.refreshToken;
    try {
      await api.logout(currentRefresh);
    } catch (_) {
      // Clear local session even if server logout fails.
    } finally {
      authSession.clear();
    }
  }
}
