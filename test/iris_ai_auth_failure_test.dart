import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/api/iris_api.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';

class _TestStorage extends SecureTokenStorage {
  bool cleared = false;

  @override
  Future<String?> readAccessToken() async => 'user-session-token';

  @override
  Future<void> clearAll() async {
    cleared = true;
  }
}

class _OpenAiUnauthorizedAdapter implements HttpClientAdapter {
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
    return ResponseBody.fromString(
      jsonEncode({
        'error': {
          'code': 'OPENAI_AUTH_FAILED',
          'message': 'Invalid Authentication',
        }
      }),
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  test('AppFailure maps OpenAI Invalid Authentication to AI_PROVIDER_UNAUTHORIZED', () {
    final failure = AppFailure.fromDioException(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/ai/query'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/ai/query'),
          statusCode: 401,
          data: {
            'error': {
              'code': 'OPENAI_AUTH_FAILED',
              'message': 'Invalid Authentication',
            }
          },
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    expect(failure, isA<ServerFailure>());
    expect(failure.code, 'AI_PROVIDER_UNAUTHORIZED');
    expect(failure.statusCode, 502);
    expect(AppFailure.isUpstreamAiAuthFailure(failure), isTrue);
    expect(failure.message.toLowerCase(), contains('authenticate'));
    expect(failure.message.toLowerCase(), isNot(contains('sk-')));
  });

  test('mapAiQueryError never echoes API key material', () {
    const failure = ServerFailure(
      'Incorrect API key provided: sk-proj-SECRETFRAG',
      statusCode: 401,
      code: 'OPENAI_AUTH_FAILED',
    );
    final mapped = ApiService.mapAiQueryError(failure);
    expect(mapped.toLowerCase(), contains('authenticate'));
    expect(mapped, isNot(contains('sk-proj')));
    expect(mapped, isNot(contains('SECRETFRAG')));
  });

  test('AI /ai/query OpenAI 401 does not clear the IRIS user session', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    final adapter = _OpenAiUnauthorizedAdapter();
    dio.httpClientAdapter = adapter;
    final storage = _TestStorage();
    var sessionRevoked = false;

    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://backend.test',
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      ),
      tokenStorage: storage,
      dio: dio,
      onSessionRevoked: () => sessionRevoked = true,
    );
    final iris = IrisApi(client: client);
    final api = ApiService()..iris = iris;

    final result = await api.queryIrisAi(
      message: 'Summarize Zone risk',
      ZoneId: 'proj-1',
    );

    expect(result.answer, isEmpty);
    expect(result.error, isNotNull);
    expect(result.error!.toLowerCase(), contains('authenticate'));
    expect(storage.cleared, isFalse);
    expect(sessionRevoked, isFalse);
    expect(adapter.callCount, 1);
  });
}
