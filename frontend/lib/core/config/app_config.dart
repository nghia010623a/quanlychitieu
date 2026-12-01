import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Centralized API configuration for Keepoo across Web, emulators, and devices.
abstract final class AppConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String? _runtimeBaseUrl;

  static const Duration requestTimeout = Duration(seconds: 15);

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

    if (kIsWeb) {
      final uri = Uri.base;
      if ((uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty) {
        return '${uri.scheme}://${uri.host}:8080';
      }
      return 'http://localhost:8080';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android emulator maps 10.0.2.2 to host machine localhost.
      // For physical Android devices, pass --dart-define=API_BASE_URL=http://<LAN_IP>:8080.
      return 'http://10.0.2.2:8080';
    }

    return 'http://localhost:8080';
  }

  static String get apiBaseUrl => '$baseUrl/api';

  static String _stripTrailingSlash(String value) {
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }
}
