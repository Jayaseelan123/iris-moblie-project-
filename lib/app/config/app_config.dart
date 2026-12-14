import 'package:flutter/foundation.dart' show kIsWeb;
import '../../config/api_config.dart';

class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    this.environment = 'production',
  });

  final String apiBaseUrl;
  final String supabaseUrl;
  final String supabasePublishableKey;
  final String environment;

  factory AppConfig.fromEnvironment() {
    const base = String.fromEnvironment(
      'IRIS_API_BASE_URL',
      defaultValue: ApiConfig.baseUrl,
    );
    const sbUrl = String.fromEnvironment(
      'IRIS_SUPABASE_URL',
      defaultValue: ApiConfig.supabaseUrl,
    );
    const sbKey = String.fromEnvironment(
      'IRIS_SUPABASE_PUBLISHABLE_KEY',
      defaultValue: ApiConfig.supabaseAnonKey,
    );
    const env = String.fromEnvironment(
      'IRIS_ENV',
      defaultValue: 'production',
    );

    return const AppConfig(
      apiBaseUrl: base,
      supabaseUrl: sbUrl,
      supabasePublishableKey: sbKey,
      environment: env,
    );
  }

  /// Resolves API base URL for browser localhost development proxy without CORS errors.
  /// The proxy is configured in `web_dev_config.yaml` and exists only for
  /// debug-mode `flutter run`.
  String get effectiveApiBaseUrl {
    if (kIsWeb &&
        (Uri.base.host == 'localhost' || Uri.base.host == '127.0.0.1')) {
      return Uri.base.origin;
    }
    return apiBaseUrl;
  }
}

