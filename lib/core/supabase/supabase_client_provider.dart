import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app/config/app_config.dart';
import '../utilities/app_logger.dart';

/// Centralized, thread-safe access point for the Supabase Client.
///
/// Ensures the Flutter application and Next.js Web application communicate with
/// the exact same Supabase Project instance (URL & Publishable Key) without exposing
/// privileged service-role credentials.
class SupabaseClientProvider {
  SupabaseClientProvider._();
  static final SupabaseClientProvider instance = SupabaseClientProvider._();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Returns the live SupabaseClient instance once initialized.
  SupabaseClient get client {
    if (!_isInitialized) {
      try {
        final c = Supabase.instance.client;
        _isInitialized = true;
        return c;
      } catch (e) {
        throw StateError(
          'SupabaseClientProvider has not been initialized. Call initialize() during AppBootstrap.',
        );
      }
    }
    return Supabase.instance.client;
  }

  /// Initialize Supabase with client-safe environment credentials.
  Future<void> initialize(AppConfig config) async {
    if (_isInitialized) return;

    if (config.supabaseUrl.isEmpty || !config.supabaseUrl.contains('.supabase.co')) {
      throw StateError('Invalid Supabase URL in AppConfig');
    }
    if (config.supabasePublishableKey.isEmpty) {
      throw StateError('Missing Supabase publishable key in AppConfig');
    }
    if (config.supabasePublishableKey.contains('service_role') ||
        config.supabasePublishableKey.contains('sb_secret_')) {
      throw StateError('Refusing to initialize with a secret/service-role key');
    }

    try {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabasePublishableKey,
      );
      _isInitialized = true;
      AppLogger.info(
        'SupabaseClientProvider',
        'Supabase initialized successfully for Project: ${config.supabaseUrl}',
      );
    } catch (e) {
      AppLogger.warn(
        'SupabaseClientProvider',
        'Supabase initialization encountered an issue: $e',
      );
      // Fallback check if already initialized by a background isolate
      try {
        final _ = Supabase.instance.client;
        _isInitialized = true;
      } catch (_) {
        _isInitialized = false;
        rethrow;
      }
    }
  }

  /// Convenience getters
  GoTrueClient get auth => client.auth;
  SupabaseStorageClient get storage => client.storage;
  RealtimeClient get realtime => client.realtime;

  /// Direct PostgREST query builder for any table in the public schema
  SupabaseQueryBuilder from(String table) => client.from(table);

  /// Current authenticated user
  User? get currentUser => isInitialized ? client.auth.currentUser : null;

  /// Current active JWT session
  Session? get currentSession => isInitialized ? client.auth.currentSession : null;

  /// Current access token for authorized REST calls
  String? get currentAccessToken => currentSession?.accessToken;
}
