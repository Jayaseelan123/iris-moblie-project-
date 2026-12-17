import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Headers;
import '../../app/config/app_config.dart';
import '../errors/app_failure.dart';
import '../storage/secure_token_storage.dart';
import '../utilities/app_logger.dart';

/// Centralized HTTP client built on Dio with token injection,
/// single-flight refresh on 401, revocation handling, and safe logging.
class ApiClient {
  ApiClient({
    required this.config,
    required this.tokenStorage,
    this.onSessionRevoked,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: config.effectiveApiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20),
                sendTimeout: const Duration(seconds: 20),
                contentType: Headers.jsonContentType,
              ),
            ) {
    _dio.interceptors.add(_AuthInterceptor(this));
  }

  final AppConfig config;
  final SecureTokenStorage tokenStorage;
  final void Function()? onSessionRevoked;
  final Dio _dio;

  Completer<String?>? _refreshCompleter;

  Dio get raw => _dio;

  Future<String?> _getValidToken() async {
    try {
      final sessionToken = Supabase.instance.client.auth.currentSession?.accessToken;
      if (sessionToken != null && sessionToken.isNotEmpty) {
        return sessionToken;
      }
    } catch (_) {}
    return tokenStorage.readAccessToken();
  }

  /// Refreshes (or restores) the session using a refresh token from the live
  /// Supabase session or from [tokenStorage]. Never calls bare
  /// `refreshSession()` with no token — that throws AuthSessionMissingException
  /// and is a common cause of cascading 401s after a local sign-out.
  Future<String?> _refreshTokenSingleFlight() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<String?>();
    try {
      String? refreshToken;
      try {
        refreshToken =
            Supabase.instance.client.auth.currentSession?.refreshToken;
      } catch (_) {}
      refreshToken ??= await tokenStorage.readRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        // No way to refresh. Keep a still-usable access token if we have one.
        final existing = await _getValidToken();
        _refreshCompleter!.complete(existing);
        return existing;
      }

      final res =
          await Supabase.instance.client.auth.refreshSession(refreshToken);
      final newToken = res.session?.accessToken;
      if (newToken != null && newToken.isNotEmpty) {
        await tokenStorage.saveTokens(
          accessToken: newToken,
          refreshToken: res.session?.refreshToken ?? refreshToken,
        );
        _refreshCompleter!.complete(newToken);
        return newToken;
      }
      _refreshCompleter!.complete(null);
      return null;
    } catch (e) {
      AppLogger.warn('ApiClient', 'Token refresh failed: $e');
      _refreshCompleter!.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw AppFailure.fromDioException(e);
    }
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? idempotencyKey,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final headers = <String, dynamic>{...?options?.headers};
      if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
        headers['Idempotency-Key'] = idempotencyKey;
      }
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: (options ?? Options()).copyWith(headers: headers),
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw AppFailure.fromDioException(e);
    }
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    String? idempotencyKey,
    Options? options,
  }) async {
    try {
      final headers = <String, dynamic>{...?options?.headers};
      if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
        headers['Idempotency-Key'] = idempotencyKey;
      }
      return await _dio.patch<T>(
        path,
        data: data,
        options: (options ?? Options()).copyWith(headers: headers),
      );
    } on DioException catch (e) {
      throw AppFailure.fromDioException(e);
    }
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this.client);

  final ApiClient client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await client._getValidToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    // Native mobile clients must identify themselves so Site Engineer
    // web-access blocking can allow the app while denying browsers.
    if (!kIsWeb) {
      options.headers['X-IRIS-Client'] = 'mobile';
    }
    if (options.data is FormData) {
      // Clear JSON Content-Type from BaseOptions so Dio/browser can attach
      // multipart/form-data; boundary=... from FormData. Do not assign
      // contentType = null — on Flutter web that can throw and surface as
      // "The request could not be completed."
      options.headers.remove(Headers.contentTypeHeader);
      options.headers.remove('content-type');
      options.headers.remove('Content-Type');
    }
    AppLogger.info('HTTP', '${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final reqOptions = err.requestOptions;

    if (status == 401 && reqOptions.extra['retried'] != true) {
      final failure = AppFailure.fromDioException(err);
      final path = reqOptions.uri.path;
      // Upstream OpenAI/provider 401 on /ai/* must not log the user out.
      if (path.contains('/ai/') && AppFailure.isUpstreamAiAuthFailure(failure)) {
        AppLogger.error(
          'HTTP',
          '${reqOptions.method} ${reqOptions.uri.toString().split('?').first} -> 401 (upstream AI auth)',
        );
        return handler.next(err);
      }

      var hadRefreshToken = false;
      try {
        final live =
            Supabase.instance.client.auth.currentSession?.refreshToken;
        hadRefreshToken = live != null && live.isNotEmpty;
      } catch (_) {}
      if (!hadRefreshToken) {
        final stored = await client.tokenStorage.readRefreshToken();
        hadRefreshToken = stored != null && stored.isNotEmpty;
      }

      final refreshed = await client._refreshTokenSingleFlight();
      if (refreshed != null && refreshed.isNotEmpty) {
        reqOptions.extra['retried'] = true;
        reqOptions.headers['Authorization'] = 'Bearer $refreshed';
        // FormData can only be finalized once; clone so the retry can resend.
        if (reqOptions.data is FormData) {
          reqOptions.data = (reqOptions.data as FormData).clone();
          reqOptions.headers.remove(Headers.contentTypeHeader);
          reqOptions.headers.remove('content-type');
          reqOptions.headers.remove('Content-Type');
        }
        try {
          final response = await client.raw.fetch(reqOptions);
          return handler.resolve(response);
        } on DioException catch (retryErr) {
          return handler.next(retryErr);
        }
      }
      // Only wipe stored credentials when a real refresh was attempted and
      // failed. Clearing on "no refresh token" destroys the backup needed to
      // recover from an unexpected local sign-out and amplifies 401 storms.
      if (hadRefreshToken) {
        await client.tokenStorage.clearAll();
        client.onSessionRevoked?.call();
      }
    }

    if (status == 403) {
      final failure = AppFailure.fromDioException(err);
      if (failure is MembershipRevokedFailure) {
        await client.tokenStorage.clearAll();
        client.onSessionRevoked?.call();
      } else if (failure.code == 'MODULE_DISABLED') {
        final address = reqOptions.uri.toString().split('?').first;
        AppLogger.info(
          'HTTP',
          '${reqOptions.method} $address -> 403 (MODULE_DISABLED)',
        );
        return handler.next(err);
      } else if (failure is ForbiddenFailure) {
        // Expected RBAC denial for restricted roles — not an app fault.
        final address = reqOptions.uri.toString().split('?').first;
        AppLogger.info(
          'HTTP',
          '${reqOptions.method} $address -> 403 (${failure.message})',
        );
        return handler.next(err);
      }
    }

    // Full address, so a wrong host is visible. Queries can carry tokens.
    final address = reqOptions.uri.toString().split('?').first;
    final detail = (status != null && status < 500)
        ? ' (${AppFailure.fromDioException(err).message})'
        : '';
    AppLogger.error('HTTP', '${reqOptions.method} $address -> $status$detail');
    handler.next(err);
  }
}

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return SecureTokenStorage();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    tokenStorage: ref.watch(secureTokenStorageProvider),
  );
});

