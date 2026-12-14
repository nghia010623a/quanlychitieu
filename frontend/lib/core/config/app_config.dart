import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Centralized API configuration for Keepoo across Web, emulators, and devices.
abstract final class AppConfig {
  static const String _defaultRenderUrl = 'https://quanlychitieu-104p.onrender.com';
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String? _runtimeBaseUrl;

  // Tăng lên 60s để tránh lỗi Timeout khi Render gói Free khởi động lại (Cold Start)
  static const Duration requestTimeout = Duration(seconds: 60);

  /// Allows overriding the backend base URL at runtime (e.g. physical device tests).
  static void setBaseUrlOverride(String? baseUrl) {
    final trimmed = baseUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      _runtimeBaseUrl = null;
      return;
    }
    _runtimeBaseUrl = _stripTrailingSlash(trimmed);
  }

  /// Resolves the Spring Boot server root URL without trailing slash.
  static String get baseUrl {
    if (_runtimeBaseUrl != null && _runtimeBaseUrl!.isNotEmpty) {
      return _runtimeBaseUrl!;
    }
    if (_envBaseUrl.isNotEmpty) {
      return _stripTrailingSlash(_envBaseUrl);
    }

    // Mặc định trỏ thẳng về server Render cho tất cả thiết bị (iOS thật, Android, Web)
    return _defaultRenderUrl;
  }

  static String get apiBaseUrl => '$baseUrl/api';

  static String _stripTrailingSlash(String value) {
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }
}