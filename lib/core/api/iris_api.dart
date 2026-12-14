import 'dart:async';

import 'package:dio/dio.dart';

import '../../app/config/app_config.dart';
import '../errors/app_failure.dart';
import '../storage/secure_token_storage.dart';
import 'api_client.dart';

typedef Json = Map<String, dynamic>;

/// Access to the existing Next.js API. Every business record is read and
/// written through it, so the backend's authorization, validation, numbering
/// and audit rules apply to this app exactly as they do to the web.
///
/// Success replies are `{data: ..., request_id}`; failures are
/// `{error: {code, message, request_id}}` and arrive as [AppFailure].
class IrisApi {
  IrisApi({
    ApiClient? client,
    this.maxParallel = 2,
    this.minRequestGap = const Duration(milliseconds: 1100),
  }) : _injected = client;

  static const root = '/api/v1';

  final ApiClient? _injected;
  ApiClient? _client;
  ApiClient get _api => _injected ??
      (_client ??= ApiClient(
        config: AppConfig.fromEnvironment(),
        tokenStorage: SecureTokenStorage(),
      ));

  /// The backend limits requests per minute (~60–120), so reads are capped.
  final int maxParallel;
  /// Minimum spacing between HTTP starts (~50–60 safe req/min).
  /// Tests may set [Duration.zero] to avoid sleeping.
  final Duration minRequestGap;
  int _running = 0;
  final _waiting = <Completer<void>>[];
  final _reads = <String, Future<Object?>>{};
  DateTime? _rateLimitedUntil;
  DateTime? _lastRequestStarted;

  bool get isRateLimited =>
      _rateLimitedUntil != null && DateTime.now().isBefore(_rateLimitedUntil!);

  /// Seconds left on the cooldown, or `null` when not rate-limited.
  int? get rateLimitRetryAfterSeconds {
    final until = _rateLimitedUntil;
    if (until == null) return null;
    final remaining = until.difference(DateTime.now()).inSeconds + 1;
    return remaining > 0 ? remaining : null;
  }

  void _throwIfRateLimited() {
    final remaining = rateLimitRetryAfterSeconds;
    if (remaining != null) {
      throw RateLimitFailure(
        'Too many attempts. Please wait ${remaining}s and try again.',
        code: 'RATE_LIMIT_EXCEEDED',
        retryAfterSeconds: remaining,
      );
    }
  }

  void _noteRateLimit(AppFailure f) {
    if (f.statusCode != 429 && f is! RateLimitFailure) return;
    final waitSecs = (f.retryAfterSeconds ?? 30).clamp(15, 60);
    final until = DateTime.now().add(Duration(seconds: waitSecs));
    if (_rateLimitedUntil == null || until.isAfter(_rateLimitedUntil!)) {
      _rateLimitedUntil = until;
    }
    // Wake queued callers so they exit via _throwIfRateLimited (no more HTTP).
    while (_waiting.isNotEmpty) {
      _waiting.removeAt(0).complete();
    }
  }

  Future<T> _limited<T>(Future<T> Function() call) async {
    _throwIfRateLimited();
    if (_running >= maxParallel) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
      _throwIfRateLimited();
    } else {
      _running++;
    }
    try {
      final last = _lastRequestStarted;
      if (last != null) {
        final wait = minRequestGap - DateTime.now().difference(last);
        if (wait > Duration.zero) {
          await Future<void>.delayed(wait);
          _throwIfRateLimited();
        }
      }
      _lastRequestStarted = DateTime.now();
      return await call();
    } on AppFailure catch (f) {
      _noteRateLimit(f);
      rethrow;
    } finally {
      if (_waiting.isEmpty) {
        _running--;
      } else {
        _waiting.removeAt(0).complete(); // hands the slot on
      }
    }
  }

  static Object? _data(Response<dynamic> response) {
    final body = response.data;
    if (body is! Map || !body.containsKey('data')) {
      throw UnknownFailure(
        'The server sent an unexpected reply.',
        statusCode: response.statusCode,
        code: 'UNEXPECTED_RESPONSE',
      );
    }
    return body['data'];
  }

  /// `data` of a GET. Identical requests already in flight share one reply.
  Future<Object?> read(String path, [Map<String, String> query = const {}]) {
    final key = Uri(path: path, queryParameters: query.isEmpty ? null : query).toString();
    final running = _reads[key];
    if (running != null) return running;
    late final Future<Object?> future;
    future = _limited(() async => _data(await _api.get<dynamic>(
              '$root$path',
              queryParameters: query.isEmpty ? null : query,
            )))
        .whenComplete(() {
      if (identical(_reads[key], future)) _reads.remove(key);
    });
    return _reads[key] = future;
  }

  static List<Json> _rows(Object? value) {
    if (value is! List) {
      throw const UnknownFailure(
        'The server sent an unexpected reply.',
        code: 'UNEXPECTED_RESPONSE',
      );
    }
    return [for (final row in value) if (row is Map) toColumns(row)];
  }

  /// A list at `data[key]`, or `data` itself when [key] is null.
  Future<List<Json>> list(String path, String? key, [Map<String, String> query = const {}]) async {
    final data = await read(path, query);
    return _rows(key == null ? data : (data is Map ? data[key] : null));
  }

  /// A list that the backend pages with `pagination.nextCursor`.
  Future<List<Json>> pagedList(String path, String key,
      [Map<String, String> query = const {}]) async {
    final all = <Json>[];
    String? cursor;
    for (var page = 0; page < 20; page++) {
      final data = await read(path, {
        ...query,
        'limit': '100',
        'cursor': ?cursor,
      });
      all.addAll(_rows(data is Map ? data[key] : null));
      final paging = data is Map ? data['pagination'] : null;
      final next = paging is Map ? paging['nextCursor']?.toString() : null;
      if (next == null || next.isEmpty || (paging as Map)['hasMore'] == false) {
        return all;
      }
      cursor = next;
    }
    // A partial list would produce wrong totals.
    throw const UnknownFailure('Too many records to total in the app.');
  }

  /// A write. Returns `data`; any refusal or lost reply throws [AppFailure].
  Future<Object?> send(String method, String path, [Json? body]) {
    return sendIdempotent(method, path, body: body);
  }

  /// Write with optional idempotency / client event headers for Lite outbox.
  Future<Object?> sendIdempotent(
    String method,
    String path, {
    Json? body,
    String? idempotencyKey,
    String? clientEventId,
    Map<String, String> extraHeaders = const {},
  }) async {
    try {
      final headers = <String, dynamic>{
        ...extraHeaders,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'Idempotency-Key': idempotencyKey,
        if (clientEventId != null && clientEventId.isNotEmpty)
          'x-client-event-id': clientEventId,
      };
      final payload = body == null
          ? null
          : <String, dynamic>{
              ...body,
              if (clientEventId != null &&
                  clientEventId.isNotEmpty &&
                  !body.containsKey('clientEventId') &&
                  !body.containsKey('client_event_id'))
                'clientEventId': clientEventId,
            };
      final response = await _api.raw.request<dynamic>(
        '$root$path',
        data: payload,
        options: Options(method: method, headers: headers),
      );
      return _data(response);
    } catch (e) {
      throw AppFailure.fromAny(e);
    }
  }

  /// A multipart upload. Returns `data`; any refusal or lost reply throws [AppFailure].
  ///
  /// [extraHeaders] / [queryParameters] may carry integrity metadata (for example
  /// SHA-256) when a localhost proxy drops multipart text fields.
  Future<Object?> uploadMultipart(
    String path,
    FormData formData, {
    Map<String, String> extraHeaders = const {},
    Map<String, dynamic>? queryParameters,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      // Do NOT set Content-Type here (and never set it to null in headers).
      // The auth interceptor clears it so Dio can attach multipart boundary.
      // Query + checksum headers back up when a proxy drops multipart text fields.
      final response = await _api.raw.post<dynamic>(
        '$root$path',
        data: formData,
        queryParameters: queryParameters,
        options: Options(
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
          headers: <String, dynamic>{
            for (final e in extraHeaders.entries) e.key: e.value,
          },
        ),
        onSendProgress: onSendProgress,
      );
      return _data(response);
    } catch (e) {
      throw AppFailure.fromAny(e);
    }
  }

  /// `checks.database` from `GET /health` (this reply has no `data` wrapper).
  Future<String> databaseHealth() async {
    _throwIfRateLimited();
    try {
      final response = await _api.get<dynamic>('$root/health');
      final body = response.data;
      final checks = body is Map ? body['checks'] : null;
      return checks is Map ? '${checks['database']}' : 'unknown';
    } on AppFailure catch (f) {
      _noteRateLimit(f);
      rethrow;
    }
  }

  /// API records are camelCase; the app's models use the column names.
  static Json toColumns(Map<dynamic, dynamic> record) => {
        for (final entry in record.entries)
          _column(entry.key.toString()): _value(entry.value),
      };

  static String _column(String key) => key.replaceAllMapped(
      RegExp('(?<=[a-z0-9])[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

  static Object? _value(Object? value) => switch (value) {
        Map map => toColumns(map),
        List list => [for (final item in list) _value(item)],
        _ => value,
      };
}
