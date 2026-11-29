import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_ng/core/network/api_client.dart';
import 'package:flutter_ng/core/storage/auth_session.dart';
import 'package:flutter_ng/features/auth/data/datasources/AuthAPI.dart';
import 'package:flutter_ng/features/auth/data/repositories/AuthRepo.dart';

http.Response _jsonResponse(Map<String, dynamic> data, int statusCode) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    statusCode,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('AuthSession & ApiClient JWT integration', () {
    test('AuthRepo login saves accessToken, refreshToken and user, logout clears session', () async {
      final session = AuthSession.isolated();
      String? capturedAuthHeaderOnMe;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload['nickname'], 'duyen');
          expect(payload['password'], 'secret123');
          return _jsonResponse({
            'accessToken': 'jwt-access-1',
            'refreshToken': 'refresh-1',
            'tokenType': 'Bearer',
            'expiresIn': 3600,
            'userId': 12,
            'nickname': 'duyen',
            'fullName': 'Nguyễn Thị Duyên',
            'email': 'duyen@keepoo.vn',
            'status': 'ACTIVE',
            'user': {
              'userId': 12,
              'nickname': 'duyen',
              'fullName': 'Nguyễn Thị Duyên',
              'email': 'duyen@keepoo.vn',
              'status': 'ACTIVE',
            },
          }, 200);
        }

        if (request.url.path == '/api/auth/me') {
          capturedAuthHeaderOnMe = request.headers['Authorization'];
          return _jsonResponse({
            'userId': 12,
            'nickname': 'duyen',
            'fullName': 'Nguyễn Thị Duyên',
            'email': 'duyen@keepoo.vn',
            'status': 'ACTIVE',
          }, 200);
        }

        if (request.url.path == '/api/auth/logout') {
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload['refreshToken'], 'refresh-1');
          return _jsonResponse({'message': 'Đăng xuất thành công'}, 200);
        }

        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        authSession: session,
        httpClient: mockHttp,
        baseUrl: 'http://localhost:8080',
      );
      final authRepo = AuthRepo(
        api: AuthAPI(apiClient: apiClient),
        authSession: session,
      );

      await authRepo.login(nickname: 'duyen', password: 'secret123');
      expect(session.isAuthenticated, isTrue);
      expect(session.accessToken, 'jwt-access-1');
      expect(session.refreshToken, 'refresh-1');
      expect(session.userId, 12);
      expect(session.currentUser?.fullName, 'Nguyễn Thị Duyên');

      await authRepo.fetchCurrentUser();
      expect(capturedAuthHeaderOnMe, 'Bearer jwt-access-1');

      await authRepo.logout();
      expect(session.isAuthenticated, isFalse);
      expect(session.accessToken, isNull);
      expect(session.refreshToken, isNull);
      expect(session.currentUser, isNull);
    });

    test('Blocks authenticated request when JWT is missing and triggers onUnauthorized', () async {
      final session = AuthSession.isolated();
      var networkCalled = false;
      var unauthorizedTriggered = false;

      final mockHttp = MockClient((_) async {
        networkCalled = true;
        return http.Response('{}', 200);
      });

      final apiClient = ApiClient(
        authSession: session,
        httpClient: mockHttp,
        baseUrl: 'http://localhost:8080',
        onUnauthorized: () => unauthorizedTriggered = true,
      );

      await expectLater(
        () => apiClient.get('/api/wallets'),
        throwsA(isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue)),
      );
      expect(networkCalled, isFalse);
      expect(unauthorizedTriggered, isTrue);
    });

    test('Retries once with refreshed token on 401 and clears session if refresh fails', () async {
      final session = AuthSession.isolated();
      session.saveFromAuthResponse({
        'accessToken': 'expired-jwt',
        'refreshToken': 'valid-refresh',
        'tokenType': 'Bearer',
        'expiresIn': 3600,
        'userId': 5,
        'nickname': 'thao',
        'fullName': 'Thảo',
      });

      var walletAttempts = 0;
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/wallets') {
          walletAttempts++;
          if (request.headers['Authorization'] == 'Bearer expired-jwt') {
            return _jsonResponse(
              {'status': 401, 'error': 'INVALID_TOKEN', 'message': 'JWT đã hết hạn'},
              401,
            );
          }
          if (request.headers['Authorization'] == 'Bearer fresh-jwt') {
            return _jsonResponse(
              {'totalBalance': 500000, 'currency': 'VND', 'wallets': []},
              200,
            );
          }
        }

        if (request.url.path == '/api/auth/refresh') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['refreshToken'] == 'valid-refresh') {
            return _jsonResponse({
              'accessToken': 'fresh-jwt',
              'refreshToken': 'rotated-refresh',
              'tokenType': 'Bearer',
              'expiresIn': 3600,
              'userId': 5,
              'nickname': 'thao',
              'fullName': 'Thảo',
            }, 200);
          }
          return _jsonResponse({'message': 'Refresh expired'}, 401);
        }

        return http.Response('{}', 404);
      });

      var unauthorizedTriggered = false;
      final apiClient = ApiClient(
        authSession: session,
        httpClient: mockHttp,
        baseUrl: 'http://localhost:8080',
        onUnauthorized: () => unauthorizedTriggered = true,
      );

      final result = await apiClient.get('/api/wallets') as Map<String, dynamic>;
      expect(walletAttempts, 2);
      expect(result['totalBalance'], 500000);
      expect(session.accessToken, 'fresh-jwt');
      expect(session.refreshToken, 'rotated-refresh');
      expect(unauthorizedTriggered, isFalse);

      // Now simulate refresh failure -> clears session & calls onUnauthorized
      final failingHttp = MockClient((request) async {
        return _jsonResponse(
          {'status': 401, 'error': 'INVALID_TOKEN', 'message': 'Hết phiên'},
          401,
        );
      });
      final failingClient = ApiClient(
        authSession: session,
        httpClient: failingHttp,
        baseUrl: 'http://localhost:8080',
        onUnauthorized: () => unauthorizedTriggered = true,
      );

      await expectLater(
        () => failingClient.get('/api/wallets'),
        throwsA(isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue)),
      );
      expect(session.isAuthenticated, isFalse);
      expect(unauthorizedTriggered, isTrue);
    });

    test('Handles 403 Forbidden and Timeout errors cleanly', () async {
      final session = AuthSession.isolated();
      session.saveFromAuthResponse({
        'accessToken': 'jwt-token',
        'refreshToken': 'refresh-token',
        'userId': 1,
        'nickname': 'nghia',
        'fullName': 'Nghĩa',
      });

      String? forbiddenMsg;
      final forbiddenClient = ApiClient(
        authSession: session,
        httpClient: MockClient((_) async {
          return _jsonResponse(
            {'status': 403, 'error': 'FORBIDDEN', 'message': 'Không có quyền'},
            403,
          );
        }),
        baseUrl: 'http://localhost:8080',
        onForbidden: (msg) => forbiddenMsg = msg,
      );

      await expectLater(
        () => forbiddenClient.get('/api/wallets/999'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isForbidden, '403', isTrue)
              .having((e) => e.message, 'msg', 'Không có quyền'),
        ),
      );
      expect(forbiddenMsg, 'Không có quyền');

      final timeoutClient = ApiClient(
        authSession: session,
        timeout: const Duration(milliseconds: 20),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          return http.Response('{}', 200);
        }),
        baseUrl: 'http://localhost:8080',
      );

      await expectLater(
        () => timeoutClient.get('/api/wallets'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.errorCode, 'code', 'TIMEOUT')
              .having((e) => e.isNetworkError, 'network', isTrue),
        ),
      );
    });
  });
}
