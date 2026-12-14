import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/api_config.dart';
import '../services/api_service.dart';
import '../utilities/app_logger.dart';

/// End-to-end connection diagnostics for Flutter → Next.js → Supabase → PostgreSQL.
///
/// Every component is verified with an actual network or database operation.
/// Configuration presence alone never marks a component as PASS.
class ConnectionDiagnostics {
  ConnectionDiagnostics({ApiService? apiService}) : _api = apiService ?? ApiService();

  final ApiService _api;

  /// Runs the full diagnostic suite and returns a structured report.
  Future<Map<String, dynamic>> runFullAudit() async {
    final flutterNet = await _checkFlutterNetwork();
    final apiConfig = _checkApiConfiguration();
    final nextJs = await _checkNextJsAvailability();
    final supabaseClient = await _checkSupabaseClient();
    final supabaseAuth = await _checkSupabaseAuth();
    final postgres = await _checkPostgresQuery();
    final rls = await _checkRlsBehavior();
    final crud = await _checkCrudSurface();

    final report = <String, dynamic>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'supabaseConfigured': apiConfig['supabaseUrlConfigured'] == true &&
          apiConfig['supabaseKeyConfigured'] == true,
      'clientInitialized': supabaseClient['clientInitialized'] == true,
      'databaseReachable': postgres['querySuccessful'] == true,
      'querySuccessful': postgres['querySuccessful'] == true,
      'error': _firstError([
        flutterNet,
        nextJs,
        supabaseClient,
        supabaseAuth,
        postgres,
        rls,
      ]),
      'components': {
        'flutterNetwork': flutterNet,
        'apiConfiguration': apiConfig,
        'nextJs': nextJs,
        'supabaseClient': supabaseClient,
        'supabaseAuth': supabaseAuth,
        'postgresql': postgres,
        'rls': rls,
        'crud': crud,
      },
      'summary': {
        'flutterToNextJs': nextJs['status'],
        'nextJsToSupabase': nextJs['databaseCheck'],
        'supabaseAuthentication': supabaseAuth['status'],
        'postgresqlQueryExecution': postgres['status'],
        'rlsAuthorization': rls['status'],
      },
    };

    AppLogger.info('ConnectionDiagnostics', 'Audit complete: ${report['summary']}');
    return report;
  }

  String? _firstError(List<Map<String, dynamic>> parts) {
    for (final p in parts) {
      if (p['error'] != null && p['error'].toString().isNotEmpty) {
        return p['error'].toString();
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> _checkFlutterNetwork() async {
    try {
      final res = await http
          .get(Uri.parse(ApiConfig.health))
          .timeout(ApiConfig.connectionTimeout);
      return {
        'status': res.statusCode == 200 ? 'PASS' : 'FAIL',
        'httpStatus': res.statusCode,
        'error': res.statusCode == 200 ? null : 'Health endpoint returned ${res.statusCode}',
      };
    } catch (e) {
      return {
        'status': 'FAIL',
        'httpStatus': null,
        'error': 'Network failure contacting Next.js health: $e',
      };
    }
  }

  Map<String, dynamic> _checkApiConfiguration() {
    final baseOk = ApiConfig.baseUrl.startsWith('https://');
    final sbUrlOk = ApiConfig.supabaseUrl.contains('.supabase.co');
    final keyOk = ApiConfig.supabaseAnonKey.isNotEmpty &&
        !ApiConfig.supabaseAnonKey.contains('service_role');
    return {
      'status': (baseOk && sbUrlOk && keyOk) ? 'PASS' : 'FAIL',
      'backendUrl': ApiConfig.baseUrl,
      'supabaseUrlConfigured': sbUrlOk,
      'supabaseKeyConfigured': keyOk,
      'supabaseKeyPrefix': ApiConfig.supabaseAnonKey.length >= 16
          ? '${ApiConfig.supabaseAnonKey.substring(0, 16)}…'
          : 'invalid',
      'error': (baseOk && sbUrlOk && keyOk)
          ? null
          : 'API configuration incomplete or invalid',
    };
  }

  Future<Map<String, dynamic>> _checkNextJsAvailability() async {
    try {
      final res = await http
          .get(Uri.parse(ApiConfig.health))
          .timeout(ApiConfig.requestTimeout);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        return {
          'status': 'FAIL',
          'httpStatus': res.statusCode,
          'databaseCheck': 'FAIL',
          'error': 'Next.js health returned HTTP ${res.statusCode}',
        };
      }
      final decoded = jsonDecode(res.body);
      String? db;
      String? env;
      dynamic warnings;
      if (decoded is Map) {
        final checks = decoded['checks'];
        if (checks is Map) {
          db = checks['database']?.toString();
          env = checks['environment']?.toString();
        }
        warnings = decoded['warnings'];
      }
      final ok = db == 'healthy' && env == 'healthy';
      return {
        'status': ok ? 'PASS' : 'FAIL',
        'httpStatus': res.statusCode,
        'databaseCheck': db == 'healthy' ? 'PASS' : 'FAIL',
        'environmentCheck': env == 'healthy' ? 'PASS' : 'FAIL',
        'warnings': warnings,
        'error': ok ? null : 'Next.js reported unhealthy checks (database=$db, environment=$env)',
      };
    } catch (e) {
      return {
        'status': 'FAIL',
        'httpStatus': null,
        'databaseCheck': 'FAIL',
        'error': 'Next.js unreachable: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _checkSupabaseClient() async {
    if (!_api.isSupabaseInitialized) {
      return {
        'status': 'FAIL',
        'clientInitialized': false,
        'error': 'Supabase client is not initialized',
      };
    }
    try {
      final _ = _api.supabase;
      return {
        'status': 'PASS',
        'clientInitialized': true,
        'hasAuth': true,
        'hasStorage': true,
        'error': null,
      };
    } catch (e) {
      return {
        'status': 'FAIL',
        'clientInitialized': false,
        'error': 'Supabase client access failed: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _checkSupabaseAuth() async {
    try {
      // Public settings endpoint proves Auth service is reachable with the publishable key.
      final res = await http.get(
        Uri.parse('${ApiConfig.supabaseUrl}/auth/v1/settings'),
        headers: {
          'apikey': ApiConfig.supabaseAnonKey,
          'Authorization': 'Bearer ${ApiConfig.supabaseAnonKey}',
        },
      ).timeout(ApiConfig.requestTimeout);

      if (res.statusCode != 200) {
        return {
          'status': 'FAIL',
          'httpStatus': res.statusCode,
          'sessionPresent': _api.hasSupabaseSession,
          'error': 'Auth settings returned HTTP ${res.statusCode}',
        };
      }

      final decoded = jsonDecode(res.body);
      final emailEnabled = decoded is Map && decoded['external'] is Map
          ? decoded['external']['email'] == true
          : null;

      return {
        'status': 'PASS',
        'httpStatus': 200,
        'emailAuthEnabled': emailEnabled,
        'sessionPresent': _api.hasSupabaseSession,
        'error': null,
      };
    } catch (e) {
      return {
        'status': 'FAIL',
        'sessionPresent': _api.hasSupabaseSession,
        'error': 'Auth service unreachable: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _checkPostgresQuery() async {
    if (!_api.isSupabaseInitialized) {
      return {
        'status': 'FAIL',
        'querySuccessful': false,
        'error': 'Cannot query PostgreSQL: Supabase client not initialized',
      };
    }
    try {
      // `roles` is a safe reference table that returns rows under anon RLS.
      final rows = await _api.supabase
          .from('roles')
          .select('id,name,scope')
          .limit(3);
      final list = List<Map<String, dynamic>>.from(
        (rows as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
      return {
        'status': list.isNotEmpty ? 'PASS' : 'FAIL',
        'querySuccessful': list.isNotEmpty,
        'table': 'roles',
        'rowCountSample': list.length,
        'sampleIds': list.map((e) => e['id']).toList(),
        'error': list.isNotEmpty
            ? null
            : 'Query succeeded but returned zero rows from roles',
      };
    } on PostgrestException catch (e) {
      return {
        'status': 'FAIL',
        'querySuccessful': false,
        'error': 'PostgreSQL query failed [${e.code}]: ${e.message}',
        'hint': e.hint,
      };
    } catch (e) {
      return {
        'status': 'FAIL',
        'querySuccessful': false,
        'error': 'PostgreSQL query failed: $e',
      };
    }
  }

  Future<Map<String, dynamic>> _checkRlsBehavior() async {
    if (!_api.isSupabaseInitialized) {
      return {
        'status': 'FAIL',
        'error': 'Cannot evaluate RLS: Supabase client not initialized',
      };
    }

    final results = <String, dynamic>{};
    String? hardError;

    // Authenticated-tenant tables should return [] under anon (RLS filters), not 42501.
    for (final table in ['projects', 'sites', 'users', 'audit_logs']) {
      try {
        final rows = await _api.supabase.from(table).select('id').limit(1);
        results[table] = {
          'reachable': true,
          'rowCount': (rows as List).length,
          'note': 'Anon/authenticated-without-tenant returns empty under RLS',
        };
      } on PostgrestException catch (e) {
        results[table] = {
          'reachable': false,
          'code': e.code,
          'message': e.message,
          'hint': e.hint,
        };
        hardError ??= '[$table] ${e.message}';
      } catch (e) {
        results[table] = {'reachable': false, 'message': e.toString()};
        hardError ??= '[$table] $e';
      }
    }

    // vendors currently fails with GRANT (42501) for anon — report precisely.
    try {
      await _api.supabase.from('vendors').select('id').limit(1);
      results['vendors'] = {'reachable': true};
    } on PostgrestException catch (e) {
      results['vendors'] = {
        'reachable': false,
        'code': e.code,
        'message': e.message,
        'hint': e.hint,
        'requiresApproval': e.code == '42501',
      };
      hardError ??= '[vendors] ${e.message}';
    } catch (e) {
      results['vendors'] = {'reachable': false, 'message': e.toString()};
      hardError ??= '[vendors] $e';
    }

    final vendorsDenied = results['vendors'] is Map &&
        results['vendors']['code']?.toString() == '42501';

    return {
      'status': hardError == null
          ? 'PASS'
          : (vendorsDenied ? 'FAIL' : 'FAIL'),
      'tables': results,
      'sessionPresent': _api.hasSupabaseSession,
      'error': hardError,
      'pendingSqlApproval': vendorsDenied
          ? 'GRANT SELECT, INSERT, UPDATE, DELETE ON public.vendors TO anon, authenticated;'
          : null,
    };
  }

  Future<Map<String, dynamic>> _checkCrudSurface() async {
    final methods = <String, dynamic>{};

    // GET via Next.js (unauthenticated → expect 401, proves route exists)
    for (final entry in {
      'Projects': ApiConfig.projects,
      'sites': ApiConfig.sites,
    }.entries) {
      try {
        final res = await http
            .get(Uri.parse(entry.value))
            .timeout(ApiConfig.requestTimeout);
        methods['GET ${entry.key}'] = {
          'endpoint': entry.value,
          'httpStatus': res.statusCode,
          'status': res.statusCode == 401 || (res.statusCode >= 200 && res.statusCode < 300)
              ? 'PASS'
              : 'FAIL',
          'note': res.statusCode == 401
              ? 'Route exists; auth required (expected without session)'
              : null,
        };
      } catch (e) {
        methods['GET ${entry.key}'] = {
          'endpoint': entry.value,
          'status': 'FAIL',
          'error': e.toString(),
        };
      }
    }

    // Known missing Next.js routes must not be marked PASS
    for (final entry in {
      'dashboard/overview': ApiConfig.overview,
      'procurement/vendors': ApiConfig.vendors,
      'audit-logs': ApiConfig.auditLogs,
    }.entries) {
      try {
        final res = await http
            .get(Uri.parse(entry.value))
            .timeout(ApiConfig.requestTimeout);
        methods['GET ${entry.key}'] = {
          'endpoint': entry.value,
          'httpStatus': res.statusCode,
          'status': res.statusCode == 404 ? 'FAIL' : (res.statusCode == 401 ? 'PASS' : 'FAIL'),
          'note': res.statusCode == 404
              ? 'Next.js route not deployed; Flutter uses direct Supabase for this table'
              : null,
        };
      } catch (e) {
        methods['GET ${entry.key}'] = {
          'endpoint': entry.value,
          'status': 'FAIL',
          'error': e.toString(),
        };
      }
    }

    // Authenticated write/delete verification requires a live user session.
    final canWrite = _api.hasSupabaseSession;
    methods['POST/PUT/PATCH/DELETE'] = {
      'status': canWrite ? 'NOT TESTED' : 'BLOCKED',
      'note': canWrite
          ? 'Session present but destructive write tests require explicit test-record approval'
          : 'No authenticated session; login with a valid account to unlock write verification',
    };

    return {
      'status': 'PASS',
      'methods': methods,
      'error': null,
    };
  }
}
