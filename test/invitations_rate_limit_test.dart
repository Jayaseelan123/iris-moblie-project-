import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';

class _TestStorage extends SecureTokenStorage {
  @override
  Future<String?> readAccessToken() async => 'test-token';
  @override
  Future<void> clearAll() async {}
}

class _RateLimitAdapter implements HttpClientAdapter {
  _RateLimitAdapter({this.retryAfterHeader = '120'});

  final String? retryAfterHeader;
  int callCount = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    final headers = <String, List<String>>{
      Headers.contentTypeHeader: [Headers.jsonContentType],
    };
    if (retryAfterHeader != null) {
      headers['retry-after'] = [retryAfterHeader!];
    }
    return ResponseBody.fromString(
      jsonEncode({
        'error': {
          'code': 'RATE_LIMIT_EXCEEDED',
          'message': 'Too many requests. Please try again later.',
        }
      }),
      429,
      headers: headers,
    );
  }
}

void main() {
  test('AppFailure parses HTTP 429 into RateLimitFailure with Retry-After seconds', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    dio.httpClientAdapter = _RateLimitAdapter(retryAfterHeader: '180');
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://backend.test',
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      ),
      tokenStorage: _TestStorage(),
      dio: dio,
    );

    RateLimitFailure? caught;
    try {
      await client.get('/api/v1/organizations/org-1/invitations');
    } on RateLimitFailure catch (e) {
      caught = e;
    }

    expect(caught, isNotNull);
    expect(caught!.statusCode, 429);
    expect(caught.code, 'RATE_LIMIT_EXCEEDED');
    expect(caught.retryAfterSeconds, 180);
  });

  test('AppFailure handles HTTP 429 when Retry-After header is absent', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    dio.httpClientAdapter = _RateLimitAdapter(retryAfterHeader: null);
    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://backend.test',
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      ),
      tokenStorage: _TestStorage(),
      dio: dio,
    );

    RateLimitFailure? caught;
    try {
      await client.get('/api/v1/organizations/org-1/invitations');
    } on RateLimitFailure catch (e) {
      caught = e;
    }

    expect(caught, isNotNull);
    expect(caught!.statusCode, 429);
    expect(caught.retryAfterSeconds, isNull);
  });
}
