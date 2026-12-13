import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../storage/auth_session.dart';

/// Unified exception raised by [ApiClient] for network, timeout, and HTTP errors.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.errorCode,
  });

  final int statusCode;
  final String message;
  final String? errorCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNetworkError => statusCode == 0;

  @override
  String toString() => message;
}

/// Shared HTTP client that automatically attaches JWT Bearer tokens,
/// handles 401 refresh-token flow, and normalizes 403 / timeout / network errors.
class ApiClient {
  ApiClient({
    required this.authSession,
    http.Client? httpClient,
    String? baseUrl,
    Duration? timeout,
    VoidCallback? onUnauthorized,
    void Function(String message)? onForbidden,
  }) : _httpClient = httpClient ?? http.Client(),
       _baseUrlOverride = baseUrl,
       _timeout = timeout ?? AppConfig.requestTimeout {
    _onUnauthorized = onUnauthorized;
    _onForbidden = onForbidden;
  }

  final AuthSession authSession;
  final http.Client _httpClient;
  final String? _baseUrlOverride;
  final Duration _timeout;
  VoidCallback? _onUnauthorized;
  void Function(String message)? _onForbidden;

  Future<bool>? _refreshFuture;

  void setAuthCallbacks({
    VoidCallback? onUnauthorized,
    void Function(String message)? onForbidden,
  }) {
    _onUnauthorized = onUnauthorized;
    _onForbidden = onForbidden;
  }

  String get _baseUrl => _baseUrlOverride ?? AppConfig.baseUrl;

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'POST',
      path: path,
      body: body,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'PUT',
      path: path,
      body: body,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'PATCH',
      path: path,
      body: body,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) {
    return _send(
      method: 'DELETE',
      path: path,
      body: body,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    Object? body,
    Map<String, dynamic>? queryParameters,
    required bool requiresAuth,
    bool isRetryAfterRefresh = false,
  }) async {
    if (requiresAuth && !authSession.isAuthenticated) {
      _onUnauthorized?.call();
      throw const ApiException(
        statusCode: 401,
        errorCode: 'UNAUTHORIZED',
        message: 'Vui lòng đăng nhập để tiếp tục',
      );
    }

    final uri = _buildUri(path, queryParameters);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requiresAuth) {
      headers['Authorization'] =
          '${authSession.tokenType} ${authSession.accessToken}';
    }

    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      response = await _executeHttp(
        method: method,
        uri: uri,
        headers: headers,
        encodedBody: encodedBody,
      ).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        errorCode: 'TIMEOUT',
        message: 'Kết nối máy chủ quá thời gian chờ, vui lòng thử lại',
      );
    } on Exception {
      throw const ApiException(
        statusCode: 0,
        errorCode: 'NETWORK_ERROR',
        message: 'Không thể kết nối đến máy chủ, vui lòng kiểm tra mạng',
      );
    }

    final decoded = _decodeBody(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401 && requiresAuth) {
      if (!isRetryAfterRefresh &&
          authSession.refreshToken != null &&
          authSession.refreshToken!.isNotEmpty) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          return _send(
            method: method,
            path: path,
            body: body,
            queryParameters: queryParameters,
            requiresAuth: true,
            isRetryAfterRefresh: true,
          );
        }
      }

      authSession.clear();
      await authSession.clearPersisted();
      _onUnauthorized?.call();
      throw ApiException(
        statusCode: 401,
        errorCode: _extractField(decoded, 'error') ?? 'UNAUTHORIZED',
        message: _extractErrorMessage(
          decoded,
          'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại',
        ),
      );
    }

    if (response.statusCode == 403) {
      final message = _extractErrorMessage(
        decoded,
        'Bạn không có quyền truy cập tài nguyên này',
      );
      _onForbidden?.call(message);
      throw ApiException(
        statusCode: 403,
        errorCode: _extractField(decoded, 'error') ?? 'FORBIDDEN',
        message: message,
      );
    }

    throw ApiException(
      statusCode: response.statusCode,
      errorCode: _extractField(decoded, 'error'),
      message: _extractErrorMessage(
        decoded,
        'Yêu cầu thất bại (${response.statusCode})',
      ),
    );
  }

  Future<http.Response> _executeHttp({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? encodedBody,
  }) {
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers, body: encodedBody);
      default:
        throw UnsupportedError('Unsupported HTTP method: $method');
    }
  }

  Future<bool> _tryRefreshToken() {
    final existing = _refreshFuture;
    if (existing != null) {
      return existing;
    }

    final future = _performRefresh();
    _refreshFuture = future;
    return future.whenComplete(() {
      if (identical(_refreshFuture, future)) {
        _refreshFuture = null;
      }
    });
  }

  Future<bool> _performRefresh() async {
    final currentRefreshToken = authSession.refreshToken;
    if (currentRefreshToken == null || currentRefreshToken.isEmpty) {
      return false;
    }

    try {
      final uri = _buildUri('/api/auth/refresh', null);
      final response = await _httpClient
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': currentRefreshToken}),
          )
          .timeout(_timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = _decodeBody(response);
        if (decoded is Map<String, dynamic>) {
          authSession.saveFromAuthResponse(decoded);
          await authSession.persist();
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Uri _buildUri(String path, Map<String, dynamic>? queryParameters) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final rawUri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return rawUri;
    }

    final filtered = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null) {
        final str = value.toString();
        if (str.isNotEmpty) {
          filtered[key] = str;
        }
      }
    });

    if (filtered.isEmpty) return rawUri;
    return rawUri.replace(
      queryParameters: {...rawUri.queryParameters, ...filtered},
    );
  }

  dynamic _decodeBody(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  String? _extractField(dynamic decoded, String field) {
    if (decoded is Map<String, dynamic>) {
      return decoded[field]?.toString();
    }
    return null;
  }

  String _extractErrorMessage(dynamic decoded, String fallback) {
    if (decoded is Map<String, dynamic>) {
      final message = decoded['message'] ?? decoded['error'];
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
    }
    return fallback;
  }
}
