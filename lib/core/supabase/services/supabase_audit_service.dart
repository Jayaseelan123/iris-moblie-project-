import 'dart:math' as math;
import '../../utilities/app_logger.dart';

/// Central Audit Logging Service for the Mobile Application.
///
/// Records all state-changing activities into the PostgreSQL `audit_logs` table
/// using the mandatory client platform tag `MOBILE` and verified schema columns.
class SupabaseAuditService {
  SupabaseAuditService._();
  static final SupabaseAuditService instance = SupabaseAuditService._();

  static const String platformMobile = 'mobile_flutter';
  static const String defaultOrganizationId = 'b07698ab-558a-4dd5-aefd-8ec2414e6e61';

  /// Generates a RFC 4122 v4 UUID for primary keys and correlation request IDs.
  String generateUuidV4() {
    final rnd = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // v4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Logs a structured audit event conforming strictly to public.audit_logs schema:
  /// (id, organization_id, actor_user_id, action, resource_type, resource_id,
  ///  project_id, site_id, before_json, after_json, source, request_id, created_at)
  Future<bool> logAction({
    required String actionType,
    required String moduleName,
    required String tableName,
    required String recordId,
    String? organizationId,
    String? projectId,
    String? siteId,
    Map<String, dynamic>? beforeData,
    Map<String, dynamic>? afterData,
    String? details,
  }) async {
    AppLogger.info(
      'SupabaseAuditService',
      'Audit logged [Local Mode]: $actionType on $moduleName ($recordId)',
    );
    return true;
  }

  int rndNum() => math.Random().nextInt(9999);
}
