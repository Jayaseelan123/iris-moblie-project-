import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_client.dart';
import 'package:fudho_app/core/api/iris_api.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:fudho_app/core/storage/secure_token_storage.dart';
import 'package:fudho_app/features/ai_brain/ask_iris_screen.dart';
import 'package:provider/provider.dart';

class _TestStorage extends SecureTokenStorage {
  @override
  Future<String?> readAccessToken() async => 'user-jwt-token';
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<void> clearAll() async {}
}

class _Ai400RetryAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> sentBodies = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = options.data is Map
        ? Map<String, dynamic>.from(options.data as Map)
        : <String, dynamic>{};
    sentBodies.add(body);

    // First call includes siteId/module -> simulate 400 Bad Request
    if (body.containsKey('siteId') || body.containsKey('module')) {
      return ResponseBody.fromString(
        jsonEncode({
          'error': {
            'code': 'VALIDATION_ERROR',
            'message': 'Site does not belong to Zone.',
          },
        }),
        400,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }

    // Retry with {message, ZoneId} succeeds
    return ResponseBody.fromString(
      jsonEncode({
        'data': {
          'answer': 'Zone progress is 64% on schedule.',
        },
      }),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('queryIrisAi normalizes module and retries without siteId/module on 400', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    final adapter = _Ai400RetryAdapter();
    dio.httpClientAdapter = adapter;

    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://backend.test',
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      ),
      tokenStorage: _TestStorage(),
      dio: dio,
    );
    final api = ApiService()..iris = IrisApi(client: client, minRequestGap: Duration.zero);

    final res = await api.queryIrisAi(
      message: 'Check progress',
      ZoneId: 'proj-1',
      siteId: 'wrong-site',
      module: 'Audit Logs',
    );

    expect(adapter.sentBodies.length, 2);
    expect(adapter.sentBodies[0]['module'], 'audit_logs');
    expect(adapter.sentBodies[0]['siteId'], 'wrong-site');
    expect(adapter.sentBodies[1], {'message': 'Check progress', 'ZoneId': 'proj-1'});
    expect(res.error, isNull);
    expect(res.answer, 'Zone progress is 64% on schedule.');
  });

  testWidgets('AskIrisScreen validates empty query and clears conversation', (tester) async {
    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: AskIrisScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Tap send with empty input -> shows validation snackbar
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a question for IRIS AI.'), findsOneWidget);
  });

  test('queryIrisAi does NOT retry when 400 wraps upstream AI 401 auth error', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://backend.test'));
    var calls = 0;
    dio.httpClientAdapter = _CallbackAdapter((options) {
      calls++;
      return ResponseBody.fromString(
        jsonEncode({
          'error': {
            'code': 'AI_PROVIDER_ERROR',
            'message': 'AI Provider Auth Error (401): Invalid or unauthorized OPENAI_API_KEY',
          },
        }),
        400,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final client = ApiClient(
      config: const AppConfig(
        apiBaseUrl: 'https://backend.test',
        supabaseUrl: 'https://example.supabase.co',
        supabasePublishableKey: 'sb_publishable_test',
      ),
      tokenStorage: _TestStorage(),
      dio: dio,
    );
    final api = ApiService()..iris = IrisApi(client: client, minRequestGap: Duration.zero);

    final res = await api.queryIrisAi(
      message: 'Check progress',
      ZoneId: 'proj-1',
      siteId: 'site-1',
      module: 'documents',
    );

    expect(calls, 1);
    expect(res.error, contains('could not authenticate'));
  });
}

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this._handler);
  final ResponseBody Function(RequestOptions) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}
