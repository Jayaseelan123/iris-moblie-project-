import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'app/bootstrap/app_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Flutter web engine / DWDS debug races that must not kill the app:
  // - negative viewInsets during keyboard dismiss / Chrome device emulation
  // - DWDS dart-app-ready double-fire → null.removeChild (see web/index.html)
  PlatformDispatcher.instance.onError = (error, stack) {
    final message = error.toString();
    if (message.contains('ViewInsets cannot be negative') ||
        message.contains('_viewInsets.isNonNegative') ||
        message.contains("reading 'removeChild'") ||
        (message.contains('removeChild') && message.contains('null'))) {
      debugPrint('[IRIS] Suppressed Flutter web race: $message');
      return true;
    }
    return false;
  };

  await AppBootstrap.initialize();
  runApp(
    const ProviderScope(
      child: IrisAiApp(),
    ),
  );
}
