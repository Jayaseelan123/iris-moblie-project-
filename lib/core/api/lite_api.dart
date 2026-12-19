import '../errors/app_failure.dart';
import '../offline/lite_offline_store.dart';
import 'iris_api.dart';

typedef Json = Map<String, dynamic>;

/// Thin client for production IRIS Lite endpoints under `/api/v1`.
/// Does not invent schemas — parses flexible `{data: ...}` envelopes.
class LiteApi {
  LiteApi({IrisApi? iris, LiteOfflineStore? store})
    : _iris = iris ?? IrisApi(),
      _store = store ?? LiteOfflineStore.instance;

  final IrisApi _iris;
  final LiteOfflineStore _store;

  Future<Json> overview({String? organizationId}) async {
    final query = <String, String>{
      if (organizationId != null && organizationId.isNotEmpty)
        'organizationId': organizationId,
    };
    final data = await _iris.read('/lite/overview', query);
    return _asMap(data);
  }

  Future<List<Json>> learning({String? category}) async {
    final query = <String, String>{
      if (category != null && category.isNotEmpty) 'category': category,
    };
    final data = await _iris.read('/lite/learning', query);
    return _asList(data, keys: const ['items', 'resources', 'learning']);
  }

  Future<Json> learningBySlug(String slug) async {
    final data = await _iris.read(
      '/lite/learning/${Uri.encodeComponent(slug)}',
    );
    return _asMap(data);
  }

  Future<Json> computeCalculator(Json body) async {
    final data = await _iris.send('POST', '/lite/calculators/compute', body);
    return _asMap(data);
  }

  Future<List<Json>> notifications() async {
    final data = await _iris.read('/notifications');
    return _asList(data, keys: const ['notifications', 'items']);
  }

  Future<Json> updateNotifications(Json body) async {
    final data = await _iris.send('PUT', '/notifications', body);
    return _asMap(data);
  }

  Future<Json> dailyHeadcount(String siteId, {String? date}) async {
    final query = <String, String>{
      if (date != null && date.isNotEmpty) 'date': date,
    };
    final data = await _iris.read(
      '/sites/${Uri.encodeComponent(siteId)}/daily-headcount',
      query,
    );
    return _asMap(data);
  }

  Future<Json> putDailyHeadcount(
    String siteId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final payload = <String, dynamic>{
      ...body,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    final data = await sendIdempotent(
      'PUT',
      '/sites/${Uri.encodeComponent(siteId)}/daily-headcount',
      payload,
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> cementRegister(String siteId, {String? date}) async {
    final query = <String, String>{
      if (date != null && date.isNotEmpty) 'date': date,
    };
    final data = await _iris.read(
      '/sites/${Uri.encodeComponent(siteId)}/cement-register',
      query,
    );
    return _asMap(data);
  }

  Future<Json> putCementRegister(
    String siteId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final payload = <String, dynamic>{
      ...body,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    final data = await sendIdempotent(
      'PUT',
      '/sites/${Uri.encodeComponent(siteId)}/cement-register',
      payload,
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> dailyLog(String siteId, {String? date}) async {
    final query = <String, String>{
      if (date != null && date.isNotEmpty) 'date': date,
    };
    final data = await _iris.read(
      '/sites/${Uri.encodeComponent(siteId)}/daily-log',
      query,
    );
    return _asMap(data);
  }

  Future<List<Json>> weeklyReports(String projectId) async {
    final data = await _iris.read(
      '/projects/${Uri.encodeComponent(projectId)}/weekly-reports',
    );
    return _asList(data, keys: const ['weeklyReports', 'reports', 'items']);
  }

  Future<Json> createWeeklyReport(
    String projectId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final data = await sendIdempotent(
      'POST',
      '/projects/${Uri.encodeComponent(projectId)}/weekly-reports',
      {...body, 'clientEventId': eventId, 'client_event_id': eventId},
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> updateWeeklyReport(
    String projectId,
    String reportId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final data = await sendIdempotent(
      'PATCH',
      '/projects/${Uri.encodeComponent(projectId)}/weekly-reports/${Uri.encodeComponent(reportId)}',
      {...body, 'clientEventId': eventId, 'client_event_id': eventId},
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> getWeeklyReport(String projectId, String reportId) async {
    final data = await _iris.read(
      '/projects/${Uri.encodeComponent(projectId)}/weekly-reports/${Uri.encodeComponent(reportId)}',
    );
    return _asMap(data);
  }

  Future<Json> submitWeeklyReport(
    String projectId,
    String reportId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final payload = <String, dynamic>{
      ...body,
      'action': 'submit',
      'status': 'submitted',
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    try {
      final data = await sendIdempotent(
        'POST',
        '/projects/${Uri.encodeComponent(projectId)}/weekly-reports/${Uri.encodeComponent(reportId)}/submit',
        payload,
        clientEventId: eventId,
      );
      return _asMap(data);
    } on AppFailure catch (f) {
      if (f.statusCode != 404 && f.statusCode != 405) rethrow;
      return updateWeeklyReport(
        projectId,
        reportId,
        payload,
        clientEventId: eventId,
      );
    }
  }

  Future<Json> acknowledgeWeeklyReport(
    String projectId,
    String reportId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final payload = <String, dynamic>{
      ...body,
      'action': 'acknowledge',
      'status': 'acknowledged',
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    try {
      final data = await sendIdempotent(
        'POST',
        '/projects/${Uri.encodeComponent(projectId)}/weekly-reports/${Uri.encodeComponent(reportId)}/acknowledge',
        payload,
        clientEventId: eventId,
      );
      return _asMap(data);
    } on AppFailure catch (f) {
      if (f.statusCode != 404 && f.statusCode != 405) rethrow;
      return updateWeeklyReport(
        projectId,
        reportId,
        payload,
        clientEventId: eventId,
      );
    }
  }

  Future<List<Json>> tradeBills(String projectId) async {
    try {
      final data = await _iris.read(
        '/projects/${Uri.encodeComponent(projectId)}/trade-bills',
      );
      return _asList(data, keys: const ['tradeBills', 'bills', 'items']);
    } on AppFailure catch (f) {
      if (f is ForbiddenFinancialAccessFailure ||
          f.code == 'FORBIDDEN_FINANCIAL_ACCESS') {
        rethrow;
      }
      rethrow;
    }
  }

  Future<Json> createTradeBill(
    String projectId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final data = await sendIdempotent(
      'POST',
      '/projects/${Uri.encodeComponent(projectId)}/trade-bills',
      {...body, 'clientEventId': eventId, 'client_event_id': eventId},
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> updateTradeBill(
    String projectId,
    String billId,
    Json body, {
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final data = await sendIdempotent(
      'PATCH',
      '/projects/${Uri.encodeComponent(projectId)}/trade-bills/${Uri.encodeComponent(billId)}',
      {...body, 'clientEventId': eventId, 'client_event_id': eventId},
      clientEventId: eventId,
    );
    return _asMap(data);
  }

  Future<Json> getTradeBill(String projectId, String billId) async {
    final data = await _iris.read(
      '/projects/${Uri.encodeComponent(projectId)}/trade-bills/${Uri.encodeComponent(billId)}',
    );
    return _asMap(data);
  }

  Future<Json> submitTradeBill(
    String projectId,
    String billId, {
    Json body = const {},
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final payload = <String, dynamic>{
      ...body,
      'action': 'submit',
      'status': 'submitted',
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    try {
      final data = await sendIdempotent(
        'POST',
        '/projects/${Uri.encodeComponent(projectId)}/trade-bills/${Uri.encodeComponent(billId)}/submit',
        payload,
        clientEventId: eventId,
      );
      return _asMap(data);
    } on AppFailure catch (f) {
      if (f.statusCode != 404 && f.statusCode != 405) rethrow;
      return updateTradeBill(
        projectId,
        billId,
        payload,
        clientEventId: eventId,
      );
    }
  }

  Future<Json> decideTradeBill(
    String projectId,
    String billId, {
    required String decision,
    Json body = const {},
    String? clientEventId,
  }) async {
    final eventId = clientEventId ?? _store.newClientEventId();
    final status = decision == 'approve' ? 'approved' : 'rejected';
    final payload = <String, dynamic>{
      ...body,
      'action': decision,
      'decision': decision,
      'status': status,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };
    try {
      final data = await sendIdempotent(
        'POST',
        '/projects/${Uri.encodeComponent(projectId)}/trade-bills/${Uri.encodeComponent(billId)}/decide',
        payload,
        clientEventId: eventId,
      );
      return _asMap(data);
    } on AppFailure catch (f) {
      if (f.statusCode != 404 && f.statusCode != 405) rethrow;
      return updateTradeBill(
        projectId,
        billId,
        payload,
        clientEventId: eventId,
      );
    }
  }

  Future<List<Json>> projectDocuments(String projectId) async {
    final data = await _iris.read(
      '/projects/${Uri.encodeComponent(projectId)}/documents',
    );
    return _asList(data, keys: const ['documents', 'items']);
  }

  /// Version history. Production advertises POST; try GET first, then POST list.
  Future<List<Json>> documentVersions(
    String projectId,
    String documentId,
  ) async {
    final path =
        '/projects/${Uri.encodeComponent(projectId)}/documents/${Uri.encodeComponent(documentId)}/versions';
    try {
      final data = await _iris.read(path);
      return _asList(data, keys: const ['versions', 'items']);
    } on AppFailure catch (f) {
      if (f.statusCode != 405 && f.statusCode != 404) rethrow;
      final data = await _iris.send('POST', path, const {'action': 'list'});
      return _asList(data, keys: const ['versions', 'items']);
    }
  }

  Future<List<Json>> projectSites(String projectId) async {
    final data = await _iris.read(
      '/projects/${Uri.encodeComponent(projectId)}/sites',
    );
    return _asList(data, keys: const ['sites', 'items']);
  }

  /// Shared write path used by live screens and offline flush.
  Future<Object?> sendIdempotent(
    String method,
    String path,
    Json body, {
    required String clientEventId,
  }) {
    return _iris.sendIdempotent(
      method,
      path,
      body: body,
      idempotencyKey: clientEventId,
      clientEventId: clientEventId,
    );
  }

  static Json _asMap(Object? data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{'value': data};
  }

  static List<Json> _asList(Object? data, {List<String> keys = const []}) {
    if (data is List) {
      return [
        for (final row in data)
          if (row is Map) Map<String, dynamic>.from(row),
      ];
    }
    if (data is Map) {
      for (final key in [...keys, for (final k in keys) _snake(k)]) {
        final raw = data[key];
        if (raw is List) {
          return [
            for (final row in raw)
              if (row is Map) Map<String, dynamic>.from(row),
          ];
        }
      }
      if (data.isNotEmpty) return [Map<String, dynamic>.from(data)];
    }
    return const [];
  }

  static String _snake(String key) => key.replaceAllMapped(
    RegExp('(?<=[a-z0-9])[A-Z]'),
    (m) => '_${m[0]!.toLowerCase()}',
  );
}
