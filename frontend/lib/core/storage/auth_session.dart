import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Authenticated user profile returned by `AuthDtos.UserSummaryDto` / `AuthResponse`.
class AuthUser {
  const AuthUser({
    required this.userId,
    required this.nickname,
    required this.fullName,
    this.email,
    this.phone,
    this.status,
    this.role = 'USER',
    this.createdAt,
  });

  final int userId;
  final String nickname;
  final String fullName;
  final String? email;
  final String? phone;
  final String? status;
  final String role;
  final DateTime? createdAt;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['userId'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return AuthUser(
      userId: parsedId,
      nickname: (json['nickname'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      status: json['status']?.toString(),
      role: (json['role'] ?? 'USER').toString().toUpperCase(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

/// Single shared session holder for JWT `accessToken`, `refreshToken`, and `AuthUser`.
class AuthSession extends ChangeNotifier {
  AuthSession._();

  /// Shared global instance so screens constructed without explicit DI still share the same JWT session.
  static final AuthSession instance = AuthSession._();

  /// Creates an isolated session instance (useful for tests).
  factory AuthSession.isolated() => AuthSession._();

  String? _accessToken;
  String? _refreshToken;
  String _tokenType = 'Bearer';
  DateTime? _expiresAt;
  AuthUser? _currentUser;
  static const _accessKey = 'keepoo.auth.access_token';
  static const _refreshKey = 'keepoo.auth.refresh_token';
  static const _typeKey = 'keepoo.auth.token_type';
  static const _expiresKey = 'keepoo.auth.expires_at';
  static const _userKey = 'keepoo.auth.user';

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  String get tokenType => _tokenType;
  DateTime? get expiresAt => _expiresAt;
  AuthUser? get currentUser => _currentUser;
  int? get userId => _currentUser?.userId;

  bool get isAuthenticated =>
      _accessToken != null && _accessToken!.trim().isNotEmpty;

  bool get isAccessTokenExpired {
    final expiry = _expiresAt;
    if (expiry == null) return false;
    return DateTime.now().isAfter(expiry);
  }

  Future<bool> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final access = prefs.getString(_accessKey);
    final userJson = prefs.getString(_userKey);
    if (access == null || access.isEmpty || userJson == null) return false;
    try {
      _accessToken = access;
      _refreshToken = prefs.getString(_refreshKey);
      _tokenType = prefs.getString(_typeKey) ?? 'Bearer';
      final expiry = prefs.getInt(_expiresKey);
      _expiresAt = expiry == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(expiry);
      _currentUser = AuthUser.fromJson(
        jsonDecode(userJson) as Map<String, dynamic>,
      );
      if (isAccessTokenExpired &&
          (_refreshToken == null || _refreshToken!.isEmpty)) {
        await clearPersisted();
        return false;
      }
      notifyListeners();
      return true;
    } catch (_) {
      await clearPersisted();
      return false;
    }
  }

  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, _accessToken ?? '');
    if (_refreshToken == null) {
      await prefs.remove(_refreshKey);
    } else {
      await prefs.setString(_refreshKey, _refreshToken!);
    }
    await prefs.setString(_typeKey, _tokenType);
    if (_expiresAt != null) {
      await prefs.setInt(_expiresKey, _expiresAt!.millisecondsSinceEpoch);
    }
    if (_currentUser != null) {
      await prefs.setString(
        _userKey,
        jsonEncode({
          'userId': _currentUser!.userId,
          'nickname': _currentUser!.nickname,
          'fullName': _currentUser!.fullName,
          'email': _currentUser!.email,
          'phone': _currentUser!.phone,
          'status': _currentUser!.status,
          'role': _currentUser!.role,
          'createdAt': _currentUser!.createdAt?.toIso8601String(),
        }),
      );
    }
  }

  Future<void> clearPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_accessKey),
      prefs.remove(_refreshKey),
      prefs.remove(_typeKey),
      prefs.remove(_expiresKey),
      prefs.remove(_userKey),
    ]);
  }

  /// Stores tokens and user info from backend `AuthDtos.AuthResponse`.
  void saveFromAuthResponse(Map<String, dynamic> json) {
    final token = json['accessToken']?.toString().trim();
    if (token == null || token.isEmpty) {
      throw const FormatException('Phản hồi đăng nhập thiếu accessToken');
    }

    _accessToken = token;
    final nextRefresh = json['refreshToken']?.toString().trim();
    if (nextRefresh != null && nextRefresh.isNotEmpty) {
      _refreshToken = nextRefresh;
    }

    final rawType = json['tokenType']?.toString().trim();
    _tokenType = (rawType != null && rawType.isNotEmpty) ? rawType : 'Bearer';

    final expiresInRaw = json['expiresIn'];
    final expiresInSeconds = expiresInRaw is int
        ? expiresInRaw
        : int.tryParse(expiresInRaw?.toString() ?? '');
    if (expiresInSeconds != null && expiresInSeconds > 0) {
      _expiresAt = DateTime.now().add(Duration(seconds: expiresInSeconds));
    } else {
      _expiresAt = null;
    }

    final nestedUser = json['user'];
    if (nestedUser is Map<String, dynamic>) {
      _currentUser = AuthUser.fromJson(nestedUser);
    } else if (json['userId'] != null) {
      _currentUser = AuthUser.fromJson(json);
    }

    notifyListeners();
  }

  /// Updates the current user profile from `GET /api/auth/me`.
  void updateUser(Map<String, dynamic> json) {
    _currentUser = AuthUser.fromJson(json);
    notifyListeners();
  }

  /// Clears all JWT tokens and user data on logout or expired session.
  void clear() {
    _accessToken = null;
    _refreshToken = null;
    _tokenType = 'Bearer';
    _expiresAt = null;
    _currentUser = null;
    notifyListeners();
  }
}
