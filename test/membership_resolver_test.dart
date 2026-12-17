// Membership resolution with a fake backend.
// Proves the parsing and error handling, not the contents of the live system.
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/api/backend_api.dart';
import 'package:fudho_app/core/auth/membership_resolver.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/services/api_service.dart';

const authId = '11111111-1111-4111-8111-111111111111';
const appId = '22222222-2222-4222-8222-222222222222';
const orgA = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const orgB = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

class _Backend extends BackendApi {
  _Backend(this.result);
  final ApiResult result;
  @override
  Future<ApiResult> me() async => result;
}

Map<String, dynamic> org(
  String id, {
  String status = 'active',
  String role = 'Zone_manager',
}) => {
  'id': id,
  'name': 'Org',
  'role': 'Label',
  'roleId': role,
  'status': status,
};

ApiResult me(
  List<Map<String, dynamic>> organizations, {
  String claimedAuthId = authId,
}) => ApiResult(
  ok: true,
  statusCode: 200,
  message: '',
  data: {
    'user': {'id': appId, 'authUserId': claimedAuthId},
    'organizations': organizations,
  },
);

ApiResult failed(int? status, [String? code]) => ApiResult(
  ok: false,
  statusCode: status,
  code: code,
  message: 'Server says no',
);

Future<MembershipLookup> resolve(ApiResult reply) =>
    MembershipResolver(backend: _Backend(reply)).resolve(authId);
void main() {
  group('From the backend (auth/me)', () {
    test('returns organization, role and the application user id', () async {
      final r = await resolve(me([org(orgA, role: 'organization_admin')]));
      expect(r.error, isNull);
      expect(r.appUserId, appId);
      expect(r.appUserId, isNot(authId));
      expect(r.memberships.single.organizationId, orgA);
      expect(r.memberships.single.roleId, 'organization_admin');
    });

    test(
      'keeps every active organization of a multi-organization user',
      () async {
        final r = await resolve(
          me([org(orgA), org(orgB), org('c', status: 'suspended')]),
        );
        expect(r.memberships.map((m) => m.organizationId), [orgA, orgB]);
      },
    );

    test('a user with no organization is not an error', () async {
      final r = await resolve(me([]));
      expect(r.isResolved, isTrue);
      expect(r.memberships, isEmpty);
    });

    test('only inactive memberships is reported as such', () async {
      final r = await resolve(me([org(orgA, status: 'invited')]));
      expect(r.memberships, isEmpty);
      expect(r.error, contains('invited'));
    });

    test('a reply for another account is refused', () async {
      final r = await resolve(me([org(orgA)], claimedAuthId: 'other'));
      expect(r.memberships, isEmpty);
      expect(r.denied, isTrue);
    });

    test('401 and 403 are refusals', () async {
      for (final status in [401, 403]) {
        final r = await resolve(failed(status));
        expect(r.error, 'Server says no');
        expect(r.denied, isTrue);
      }
    });

    test('pending or rejected organization blocks sign-in', () async {
      for (final code in [
        'ORGANIZATION_PENDING_APPROVAL',
        'ORGANIZATION_REJECTED',
      ]) {
        final r = await resolve(failed(403, code));
        expect(r.blocked, isTrue, reason: code);
      }
    });
  });

  group('No usable answer', () {
    test(
      'a lost reply, server error or odd reply is an error, not "none"',
      () async {
        for (final reply in [
          failed(null),
          failed(500),
          const ApiResult(ok: true, statusCode: 200, message: '', data: {}),
        ]) {
          final r = await resolve(reply);
          expect(r.memberships, isEmpty);
          expect(r.error, isNotNull);
          expect(r.denied, isFalse);
        }
      },
    );
  });
  group('Session cache', () {
    test(
      'temporary failure keeps memberships; refusal and sign-out drop them',
      () async {
        final api = ApiService();
        final good = await resolve(me([org(orgA)]));
        api.applyLookup(good);
        expect(api.memberships, hasLength(1));
        expect(api.appUserId, appId);

        api.applyLookup(const MembershipLookup(error: 'offline'));
        expect(api.memberships, hasLength(1));
        expect(api.membershipError, 'offline');

        api.applyLookup(const MembershipLookup(error: 'revoked', denied: true));
        expect(api.memberships, isEmpty);

        api.applyLookup(good);
        api.forgetIdentity();
        expect(api.memberships, isEmpty);
        expect(api.appUserId, isNull);
        expect(api.membershipError, isNull);
      },
    );

    test('roles from roleId', () {
      expect(ApiService.roleFromId('project_manager'), UserRole.projectManager);
    });

    test('mergePermissions enriches OrgMembership from GET /api/v1/me/permissions payload', () {
      const base = OrgMembership(
        organizationId: orgA,
        organizationName: 'Acme Builders',
        roleId: 'civil_site_engineer',
        status: 'active',
        permissions: ['project.view'],
        projectRoles: {'proj-1': 'civil_site_engineer'},
      );

      final mergedList = MembershipResolver.mergePermissions(base, {
        'roleId': 'project_manager',
        'permissions': ['project.view', 'project.update', 'boq.approve'],
        'projectRoles': {'proj-2': 'project_manager'},
      });
      expect(mergedList.roleId, 'project_manager');
      expect(mergedList.permissions, [
        'project.view',
        'project.update',
        'boq.approve',
      ]);
      expect(mergedList.projectRoles['proj-1'], 'civil_site_engineer');
      expect(mergedList.projectRoles['proj-2'], 'project_manager');

      final mergedMap = MembershipResolver.mergePermissions(base, {
        'effectivePermissions': {
          'safety.view': true,
          'finance.budget.view': false,
        },
      });
      expect(mergedMap.permissions, ['safety.view']);
    });

    test(
      'Lite plan variants disable purchase_orders and procurement entitlement',
      () async {
        for (final orgPayload in [
          {
            'id': orgA,
            'name': 'Acme',
            'roleId': 'organization_admin',
            'status': 'active',
            'plan': 'lite_500',
          },
          {
            'id': orgA,
            'name': 'Acme',
            'roleId': 'organization_admin',
            'status': 'active',
            'plan': {'code': 'lite_500'},
          },
          {
            'id': orgA,
            'name': 'Acme',
            'roleId': 'organization_admin',
            'status': 'active',
            'isLite': true,
          },
        ]) {
          final r = await resolve(me([orgPayload]));
          expect(r.memberships, hasLength(1));
          expect(r.memberships.single.planCode, 'lite_500');
          expect(
            r.memberships.single.isModuleEntitled('Purchase orders'),
            isFalse,
          );
          expect(r.memberships.single.isModuleEntitled('procurement'), isFalse);
        }
      },
    );

    test('Lite plan variants disable purchase_orders and procurement entitlement', () async {
      for (final orgPayload in [
        {'id': orgA, 'name': 'Acme', 'roleId': 'organization_admin', 'status': 'active', 'plan': 'lite_500'},
        {'id': orgA, 'name': 'Acme', 'roleId': 'organization_admin', 'status': 'active', 'plan': {'code': 'lite_500'}},
        {'id': orgA, 'name': 'Acme', 'roleId': 'organization_admin', 'status': 'active', 'isLite': true},
      ]) {
        final r = await resolve(me([orgPayload]));
        expect(r.memberships, hasLength(1));
        expect(r.memberships.single.planCode, 'lite_500');
        expect(r.memberships.single.isModuleEntitled('Purchase orders'), isFalse);
        expect(r.memberships.single.isModuleEntitled('procurement'), isFalse);
      }
    });
  });
}
