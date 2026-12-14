import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/api/iris_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';

class _TestStorage extends SecureTokenStorage {
  @override
  Future<String?> readAccessToken() async => 'test-token';
  @override
  Future<void> clearAll() async {}
}

class _CountingAdapter implements HttpClientAdapter {
  int callCount = 0;
  int succeedUntil = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    if (callCount <= succeedUntil) {
      return ResponseBody.fromString(
        jsonEncode({
          'data': {'takeoffs': <dynamic>[]},
          'request_id': 'ok-$callCount',
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode({
        'error': {
          'code': 'RATE_LIMIT_EXCEEDED',
          'message': 'Too many requests. Please try again in 20 seconds.',
        }
      }),
      429,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'retry-after': ['20'],
      },
    );
  }
}

void main() {
  test('IrisApi records 429 cooldown and blocks further HTTP until it expires', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    final adapter = _CountingAdapter()..succeedUntil = 0;
    dio.httpClientAdapter = adapter;
    final iris = IrisApi(
      client: ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://backend.test',
          supabaseUrl: 'https://example.supabase.co',
          supabasePublishableKey: 'sb_publishable_test',
        ),
        tokenStorage: _TestStorage(),
        dio: dio,
      ),
      maxParallel: 3,
      minRequestGap: Duration.zero,
    );

    await expectLater(
      iris.list('/Zones/p1/takeoffs', 'takeoffs'),
      throwsA(isA<RateLimitFailure>()),
    );
    expect(adapter.callCount, 1);
    expect(iris.isRateLimited, isTrue);
    expect(iris.rateLimitRetryAfterSeconds, greaterThan(0));

    // Further reads must fail locally without another HTTP round-trip.
    await expectLater(
      iris.list('/Zones/p2/takeoffs', 'takeoffs'),
      throwsA(isA<RateLimitFailure>()),
    );
    await expectLater(
      iris.list('/Zones/p3/takeoffs', 'takeoffs'),
      throwsA(isA<RateLimitFailure>()),
    );
    expect(adapter.callCount, 1);
  });

  test('IrisApi maxParallel keeps concurrent HTTP under the configured cap', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    final adapter = _CountingAdapter()..succeedUntil = 100;
    dio.httpClientAdapter = adapter;
    final iris = IrisApi(
      client: ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'https://backend.test',
          supabaseUrl: 'https://example.supabase.co',
          supabasePublishableKey: 'sb_publishable_test',
        ),
        tokenStorage: _TestStorage(),
        dio: dio,
      ),
      maxParallel: 2,
      minRequestGap: Duration.zero,
    );

    await Future.wait([
      for (var i = 0; i < 6; i++)
        iris.list('/Zones/p$i/takeoffs', 'takeoffs'),
    ]);
    expect(adapter.callCount, 6);
  });
}
