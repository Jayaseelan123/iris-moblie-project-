import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/diagnostics/connection_diagnostics.dart';
import 'package:fudho_app/core/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Flutter's TestWidgetsFlutterBinding stubs HttpClient to always return 400.
/// Live connectivity tests must restore real network I/O.
class _AllowRealHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _AllowRealHttpOverrides();

  group('Connection diagnostics — live integration', () {
    late ConnectionDiagnostics diagnostics;

    setUpAll(() async {
      SharedPreferences.setMockInitialValues({});
      HttpOverrides.global = _AllowRealHttpOverrides();

      await Supabase.initialize(
        url: ApiConfig.supabaseUrl,
        publishableKey: ApiConfig.supabaseAnonKey,
      );
      await ApiService().init();
      diagnostics = ConnectionDiagnostics();
    });

    test('Full audit verifies Next.js, Supabase Auth, and PostgreSQL independently', () async {
      final report = await diagnostics.runFullAudit();

      print('\n=== CONNECTION AUDIT REPORT ===');
      print('supabaseConfigured: ${report['supabaseConfigured']}');
      print('clientInitialized: ${report['clientInitialized']}');
      print('databaseReachable: ${report['databaseReachable']}');
      print('querySuccessful: ${report['querySuccessful']}');
      print('error: ${report['error']}');
      print('summary: ${report['summary']}');
      print('components: ${report['components']}');

      expect(report['supabaseConfigured'], isTrue);
      expect(report['clientInitialized'], isTrue);
      expect(report['databaseReachable'], isTrue);
      expect(report['querySuccessful'], isTrue);

      final summary = Map<String, dynamic>.from(report['summary'] as Map);
      expect(summary['flutterToNextJs'], equals('PASS'));
      expect(summary['nextJsToSupabase'], equals('PASS'));
      expect(summary['supabaseAuthentication'], equals('PASS'));
      expect(summary['postgresqlQueryExecution'], equals('PASS'));

      // vendors GRANT issue is expected until SQL approval is applied
      final rls = Map<String, dynamic>.from(
        (report['components'] as Map)['rls'] as Map,
      );
      expect(rls['tables'], isA<Map>());
      final vendors = Map<String, dynamic>.from(rls['tables']['vendors'] as Map);
      expect(vendors['code'], equals('42501'));
      expect(rls['pendingSqlApproval'], isNotNull);
    });

    test('checkDatabaseHealth performs an actual PostgreSQL probe', () async {
      final health = await ApiService().checkDatabaseHealth();
      print('health: $health');
      expect(health['connected'], isTrue);
      expect(health['postgresQuerySuccessful'], isTrue);
      expect(health['backendReachable'], isTrue);
    });
  });
}
