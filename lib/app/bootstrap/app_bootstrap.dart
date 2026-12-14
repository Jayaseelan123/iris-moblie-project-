import 'dart:async';
import '../../core/services/api_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../../core/utilities/app_logger.dart';
import '../config/app_config.dart';

class AppBootstrap {
  AppBootstrap._();

  static Future<void>? _sessionRestoreFuture;
  static Future<void> get sessionRestoreFuture =>
      _sessionRestoreFuture ?? Future.value();

  static Future<AppConfig> initialize() async {
    final config = AppConfig.fromEnvironment();

    try {
      await SupabaseClientProvider.instance.initialize(config);
      AppLogger.info(
        'Bootstrap',
        'Supabase PostgreSQL connected successfully to ${config.supabaseUrl}',
      );
    } catch (e) {
      AppLogger.warn('Bootstrap', 'Supabase initialization deferred: $e');
    }

    // Do not block runApp() with network calls (prevents white screen on startup).
    _sessionRestoreFuture = ApiService().init().catchError((Object e) {
      AppLogger.warn('Bootstrap', 'Session restore skipped: $e');
    });
    unawaited(_sessionRestoreFuture);

    return config;
  }
}
