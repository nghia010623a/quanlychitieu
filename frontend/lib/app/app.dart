import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'di/app_dependencies.dart';
import 'router/app_routes.dart';

/// Root Keepoo application widget.
class KeepooApp extends StatefulWidget {
  const KeepooApp({
    this.dependencies,
    this.useDevicePreview = false,
    super.key,
  });

  final AppDependencies? dependencies;
  final bool useDevicePreview;

  @override
  State<KeepooApp> createState() => _KeepooAppState();
}

class _KeepooAppState extends State<KeepooApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AppDependencies _dependencies;

  @override
  void initState() {
    super.initState();
    _dependencies = widget.dependencies ?? AppDependencies.remote();
    _dependencies.apiClient.setAuthCallbacks(
      onUnauthorized: _handleUnauthorized,
    );
  }

  void _handleUnauthorized() {
    if (_dependencies.isMock) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final startRoute =
        (!_dependencies.isMock && !_dependencies.authSession.isAuthenticated)
        ? AppRoutes.login
        : AppRoutes.home;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Keepoo',
      locale: widget.useDevicePreview ? DevicePreview.locale(context) : null,
      builder: widget.useDevicePreview ? DevicePreview.appBuilder : null,
      theme: AppTheme.light,
      initialRoute: startRoute,
      onGenerateRoute: (settings) =>
          AppRoutes.onGenerateRoute(settings, _dependencies),
    );
  }
}
