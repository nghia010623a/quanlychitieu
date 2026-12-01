import '../../../../core/network/api_client.dart';
import '../../../../core/storage/auth_session.dart';

class AuthAPI {
  AuthAPI({ApiClient? apiClient})
    : apiClient = apiClient ?? ApiClient(authSession: AuthSession.instance);

  final ApiClient apiClient;

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    String deviceName = 'Keepoo Flutter',
  }) async {
    final decoded = await apiClient.post(
      '/api/auth/login',
      requiresAuth: false,
      body: {
        'identifier': identifier,
        'email': identifier,
        'nickname': identifier,
        'password': password,
        'passwordHash': password,
        'deviceName': deviceName,
      },
    );

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu đăng nhập trả về không đúng định dạng JSON Object',
    );
  }

  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    final decoded = await apiClient.post(
      '/api/auth/refresh',
      requiresAuth: false,
      body: {'refreshToken': refreshToken},
    );

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const ApiException(
      statusCode: 401,
      message: 'Phản hồi làm mới token không hợp lệ',
    );
  }

  Future<void> logout(String? refreshToken) async {
    await apiClient.post(
      '/api/auth/logout',
      requiresAuth: false,
      body: {
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refreshToken': refreshToken,
      },
    );
  }

  Future<Map<String, dynamic>> getCurrentUser() async {
    final decoded = await apiClient.get(
      '/api/auth/me',
      requiresAuth: true,
    );

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu người dùng không đúng định dạng JSON Object',
    );
  }

  Future<Map<String, dynamic>> register({
    required String nickname,
    required String password,
    String? email,
    String? fullName,
  }) async {
    final decoded = await apiClient.post(
      '/api/auth/register',
      requiresAuth: false,
      body: {
        'nickname': nickname,
        'email': email,
        'fullName': fullName ?? nickname,
        'password': password,
        'deviceName': 'Keepoo Flutter',
      },
    );
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiException(statusCode: 500, message: 'Phản hồi đăng ký không hợp lệ');
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final decoded = await apiClient.post(
      '/api/auth/change-password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiException(statusCode: 500, message: 'Phản hồi đổi mật khẩu không hợp lệ');
  }

  Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    String? email,
    String? phone,
  }) async {
    final decoded = await apiClient.put(
      '/api/auth/me',
      body: {'fullName': fullName, 'email': email, 'phone': phone},
    );
    if (decoded is Map<String, dynamic>) return decoded;
    throw const ApiException(statusCode: 500, message: 'Phản hồi hồ sơ không hợp lệ');
  }
}
