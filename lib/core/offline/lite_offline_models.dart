import 'dart:convert';

/// Outbox entry status for offline-capable Lite writes.
enum LiteOutboxStatus {
  pending,
  syncing,
  completed,
  failed,
  conflict,
}

enum LiteOutboxKind {
  headcount,
  cement,
  photo,
  weeklyReport,
  tradeBill,
  drawingUpload,
}

class LiteOutboxEntry {
  LiteOutboxEntry({
    required this.id,
    required this.kind,
    required this.clientEventId,
    required this.endpoint,
    required this.method,
    required this.body,
    required this.createdAt,
    this.status = LiteOutboxStatus.pending,
    this.lastError,
    this.serverUpdatedAt,
    this.localUpdatedAt,
    this.attempts = 0,
  });

  final String id;
  final LiteOutboxKind kind;
  final String clientEventId;
  final String endpoint;
  final String method;
  final Map<String, dynamic> body;
  final DateTime createdAt;
  LiteOutboxStatus status;
  String? lastError;
  DateTime? serverUpdatedAt;
  DateTime? localUpdatedAt;
  int attempts;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'clientEventId': clientEventId,
        'endpoint': endpoint,
        'method': method,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'lastError': lastError,
        'serverUpdatedAt': serverUpdatedAt?.toIso8601String(),
        'localUpdatedAt': localUpdatedAt?.toIso8601String(),
        'attempts': attempts,
      };

  static LiteOutboxEntry fromJson(Map<String, dynamic> json) {
    return LiteOutboxEntry(
      id: '${json['id']}',
      kind: LiteOutboxKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => LiteOutboxKind.headcount,
      ),
      clientEventId: '${json['clientEventId']}',
      endpoint: '${json['endpoint']}',
      method: '${json['method'] ?? 'PUT'}',
      body: Map<String, dynamic>.from(json['body'] as Map? ?? const {}),
      createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.now().toUtc(),
      status: LiteOutboxStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => LiteOutboxStatus.pending,
      ),
      lastError: json['lastError']?.toString(),
      serverUpdatedAt: DateTime.tryParse('${json['serverUpdatedAt'] ?? ''}'),
      localUpdatedAt: DateTime.tryParse('${json['localUpdatedAt'] ?? ''}'),
      attempts: int.tryParse('${json['attempts'] ?? 0}') ?? 0,
    );
  }

  static String encodeList(List<LiteOutboxEntry> entries) =>
      jsonEncode([for (final e in entries) e.toJson()]);

  static List<LiteOutboxEntry> decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final row in decoded)
          if (row is Map) LiteOutboxEntry.fromJson(Map<String, dynamic>.from(row)),
      ];
    } catch (_) {
      return const [];
    }
  }
}
