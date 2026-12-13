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
    final result = await api.login(identifier: nickname, password: password);
    authSession.saveFromAuthResponse(result);
    await authSession.persist();
    return result;
  }

  Future<Map<String, dynamic>> register({
    required String nickname,
    required String password,
    String? email,
    String? fullName,
  }) async {
    final result = await api.register(
      nickname: nickname,
      password: password,
      email: email,
      fullName: fullName,
    );
    authSession.saveFromAuthResponse(result);
    await authSession.persist();
    return result;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final result = await api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    authSession.saveFromAuthResponse(result);
    await authSession.persist();
  }

  Future<AuthUser> updateProfile({
    required String fullName,
    String? email,
    String? phone,
  }) async {
    final result = await api.updateProfile(
      fullName: fullName,
      email: email,
      phone: phone,
    );
    authSession.updateUser(result);
    return authSession.currentUser!;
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
      await authSession.clearPersisted();
    }
  }
}
