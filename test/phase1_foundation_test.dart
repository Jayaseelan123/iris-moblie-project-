import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/app/config/app_config.dart';
import 'package:fudho_app/core/api/api_register.dart';
import 'package:fudho_app/core/authorization/authorization_context.dart';
import 'package:fudho_app/core/errors/app_failure.dart';
import 'package:fudho_app/core/utilities/app_logger.dart';

void main() {
  group('AppConfig security & defaults', () {
    test('loads valid non-secret configuration without service-role key', () {
      final config = AppConfig.fromEnvironment();
      expect(config.apiBaseUrl, startsWith('https://'));
      expect(config.supabaseUrl, startsWith('https://'));
      expect(config.supabasePublishableKey, startsWith('sb_publishable_'));
      expect(config.supabasePublishableKey.toLowerCase(), isNot(contains('service_role')));
      expect(config.supabasePublishableKey.toLowerCase(), isNot(contains('secret')));
    });
  });

  group('AppLogger redaction', () {
    test('redacts bearer tokens and inline secrets', () {
      final out = AppLogger.redactText(
        'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.abc password=MySecret123 token=tok_999',
      );
      expect(out, contains('Bearer [REDACTED]'));
      expect(out, contains('password=[REDACTED]'));
      expect(out, contains('token=[REDACTED]'));
      expect(out, isNot(contains('MySecret123')));
      expect(out, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
    });

    test('redacts sensitive keys in nested maps', () {
      final redacted = AppLogger.redactMap({
        'email': 'pm@irisai.com',
        'password': 'secret',
        'nested': {'access_token': 'jwt_abc', 'Zone': 'Tower A'},
      });
      expect(redacted['email'], 'pm@irisai.com');
      expect(redacted['password'], '[REDACTED]');
      expect((redacted['nested'] as Map)['access_token'], '[REDACTED]');
      expect((redacted['nested'] as Map)['Zone'], 'Tower A');
    });
  });

  group('AppFailure mapping', () {
    test('maps HTTP status codes accurately', () {
      expect(AppFailure.fromStatusCode(401), isA<UnauthorizedFailure>());
      expect(AppFailure.fromStatusCode(403), isA<ForbiddenFailure>());
      expect(
        AppFailure.fromStatusCode(403, message: 'Membership revoked by admin'),
        isA<MembershipRevokedFailure>(),
      );
      expect(AppFailure.fromStatusCode(422), isA<ValidationFailure>());
      expect(AppFailure.fromStatusCode(500), isA<ServerFailure>());
    });

    test('maps Dio timeout to NetworkFailure', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/api/v1/auth/me'),
        type: DioExceptionType.connectionTimeout,
      );
      expect(AppFailure.fromDioException(err), isA<NetworkFailure>());
    });
  });

  group('AuthorizationContext & 15 canonical roles', () {
    test('supports all 15 canonical roles', () {
      expect(CanonicalRole.values.length, 15);
      expect(CanonicalRole.fromRaw('platform_super_admin'), CanonicalRole.platformSuperAdmin);
      expect(CanonicalRole.fromRaw('Site Supervisor'), CanonicalRole.siteSupervisor);
      expect(CanonicalRole.fromRaw('QA/QC Engineer'), CanonicalRole.qaQcEngineer);
      expect(CanonicalRole.fromRaw('auditor_client'), CanonicalRole.auditorClient);
    });

    test('enforces membership validity, expiry, and maker-checker', () {
      final activeCtx = AuthorizationContext.fromJson({
        'data': {
          'user': {'id': 'u_pm', 'email': 'pm@iris.ai', 'fullName': 'PM User'},
          'roleId': 'Zone_manager',
          'organizationId': 'org_1',
          'ZoneId': 'proj_1',
          'permissions': ['Zone.read', 'report.approve'],
          'membershipStatus': 'active',
        },
      });

      expect(activeCtx.isMembershipValid, isTrue);
      expect(activeCtx.hasPermission('Zone.read'), isTrue);
      expect(activeCtx.hasPermission('finance.approve'), isFalse);
      // Maker-checker: cannot approve own submission
      expect(activeCtx.canApproveItem(submittedByUserId: 'u_pm'), isFalse);
      // Can approve another user's submission with permission
      expect(
        activeCtx.canApproveItem(
          submittedByUserId: 'u_sup',
          requiredPermission: 'report.approve',
        ),
        isTrue,
      );

      final revokedCtx = AuthorizationContext.fromJson({
        'user': {'id': 'u_2', 'email': 'x@iris.ai'},
        'roleId': 'site_supervisor',
        'permissions': ['report.create'],
        'membershipStatus': 'revoked',
      });
      expect(revokedCtx.isMembershipValid, isFalse);
      expect(revokedCtx.hasPermission('report.create'), isFalse);

      final expiredCtx = AuthorizationContext(
        userId: 'u_3',
        email: 'auditor@iris.ai',
        fullName: 'Auditor',
        role: CanonicalRole.auditorClient,
        permissions: const {'Zone.read'},
        expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(expiredCtx.isMembershipValid, isFalse);
      expect(expiredCtx.hasPermission('Zone.read'), isFalse);
    });
  });

  group('ApiRegister integrity', () {
    test('contains verified auth and invitation paths', () {
      final paths = ApiRegister.verifiedEndpoints.map((e) => e.path).toSet();
      expect(paths, contains(ApiRegister.authLogin));
      expect(paths, contains(ApiRegister.authMe));
      expect(paths, contains(ApiRegister.invitationsVerify));
      expect(paths, contains(ApiRegister.invitationsAccept));
    });
  });
}

