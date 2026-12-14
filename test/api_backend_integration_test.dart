import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/constants/api_endpoints.dart';
import 'package:fudho_app/core/constants/team_roles.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 1 - 16 Full Backend, Supabase & Architecture Verification Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('1. Centralized ApiConfig is configured without .env or flutter_dotenv', () {
      expect(ApiConfig.baseUrl, equals('https://hire-iris-ai.vercel.app'));
      expect(ApiConfig.supabaseUrl, equals('https://uhiadzpxxhbvqhhrukcw.supabase.co'));
      expect(ApiConfig.supabaseAnonKey.startsWith('sb_publishable_'), isTrue);

      // Verify endpoints consistency
      expect(ApiEndpoints.appBaseUrl, equals(ApiConfig.baseUrl));
      expect(ApiEndpoints.supabaseUrl, equals(ApiConfig.supabaseUrl));
      expect(ApiEndpoints.supabasePublishableKey, equals(ApiConfig.supabaseAnonKey));
      expect(ApiEndpoints.health, equals('${ApiConfig.baseUrl}/api/v1/health'));
      expect(ApiEndpoints.login, equals('${ApiConfig.baseUrl}/api/v1/auth/login'));
      expect(ApiEndpoints.Zones, equals('${ApiConfig.baseUrl}/api/v1/Zones'));
      expect(ApiEndpoints.sites, equals('${ApiConfig.baseUrl}/api/v1/sites'));
      expect(ApiEndpoints.auditLogs, equals('${ApiConfig.baseUrl}/api/v1/audit-logs'));
    });

    test('2. Live Supabase Client initialization & PostgreSQL builder check', () async {
      await Supabase.initialize(
        url: ApiConfig.supabaseUrl,
        publishableKey: ApiConfig.supabaseAnonKey,
      );

      final client = Supabase.instance.client;
      expect(client, isNotNull);
      expect(client.auth, isNotNull);
      expect(client.storage, isNotNull);
      expect(client.realtime, isNotNull);
      expect(client.from('Zones'), isNotNull);
      expect(client.from('audit_logs'), isNotNull);
    });

    test('3. Canonical 13 Platform Roles verification matching hierarchy exactly', () {
      expect(TeamRoles.all.length, equals(13));
      expect(TeamRoles.all, contains('Organization Admin'));
      expect(TeamRoles.all, contains('Management'));
      expect(TeamRoles.all, contains('Promoter / Developer'));
      expect(TeamRoles.all, contains('Main Engineer / Zone Manager'));
      expect(TeamRoles.all, contains('Architect / Design Engineer'));
      expect(TeamRoles.all, contains('Site Engineer'));
      expect(TeamRoles.all, contains('Site Supervisor'));
      expect(TeamRoles.all, contains('QA/QC Engineer'));
      expect(TeamRoles.all, contains('Safety Officer'));
      expect(TeamRoles.all, contains('Procurement Manager'));
      expect(TeamRoles.all, contains('Finance/Admin'));
      expect(TeamRoles.all, contains('Subcontractor'));
      expect(TeamRoles.all, contains('Auditor / Client'));
    });

    test('4. Safe model deserialization with null and missing fields', () {
      // Test UserProfile safe parsing
      final user = UserProfile.fromJson({
        'id': 'usr_test_123',
        'email': 'engineer@site.com',
      });
      expect(user.id, equals('usr_test_123'));
      expect(user.email, equals('engineer@site.com'));
      expect(user.fullName, isNotEmpty);

      // Test AuditLogItem safe parsing
      final logItem = AuditLogItem.fromJson({
        'id': 'log_001',
        'action': 'Zone Initialized',
        'recordId': '6b67b185-621d-4e4e-a5e0-01e7d20165e2',
        'recordType': 'Zone',
      });
      expect(logItem.id, equals('log_001'));
      expect(logItem.recordId, equals('6b67b185-621d-4e4e-a5e0-01e7d20165e2'));
      expect(logItem.recordType, equals('Zone'));

      // Test ApprovalItem safe parsing
      final approval = ApprovalItem.fromJson({
        'id': 'appr_001',
        'title': 'Subcontractor Claim Certification',
        'amount': 340000.0,
      });
      expect(approval.id, equals('appr_001'));
      expect(approval.amount, equals(340000.0));
      expect(approval.status, equals('pending'));
    });

    test('5. Reusable ApiService status code handling and error parsing', () {
      final api = ApiService();

      // Test 200 OK
      final res200 = http.Response('{"status": "ok", "data": [1, 2, 3]}', 200);
      final handled200 = api.handleHttpResponse(res200);
      expect(handled200['status'], equals('ok'));

      // Test 204 No Content
      final res204 = http.Response('', 204);
      final handled204 = api.handleHttpResponse(res204);
      expect(handled204['success'], isTrue);

      // Test 401 Unauthorized
      final res401 = http.Response('{"error": "Invalid token"}', 401);
      expect(
        () => api.handleHttpResponse(res401),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );

      // Test 403 Forbidden
      final res403 = http.Response('{"message": "Role not authorized"}', 403);
      expect(
        () => api.handleHttpResponse(res403),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );

      // Test 404 Not Found
      final res404 = http.Response('{"error": "Not Found"}', 404);
      expect(
        () => api.handleHttpResponse(res404),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );

      // Test 422 Unprocessable Entity
      final res422 = http.Response('{"error": "Validation failed on Zone_id"}', 422);
      expect(
        () => api.handleHttpResponse(res422),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422)),
      );

      // Test 500 Internal Server Error
      final res500 = http.Response('{"error": "Database connection timeout"}', 500);
      expect(
        () => api.handleHttpResponse(res500),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });
}
