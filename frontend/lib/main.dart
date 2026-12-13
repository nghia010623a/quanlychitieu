import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/storage/auth_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthSession.instance.restore();
  // DevicePreview is intentionally disabled in the runnable app. Wrapping it
  // here and again inside KeepooApp creates nested MouseRegions on web/desktop
  // and can trigger Flutter's MouseTracker assertion while showing a QR canvas.
  runApp(const KeepooApp(useDevicePreview: false));
}
