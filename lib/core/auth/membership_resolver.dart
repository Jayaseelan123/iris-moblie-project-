/// Resolves which organizations the signed-in person belongs to.
///
/// Two different ids identify a person:
///  * the Supabase Auth id (`auth.users.id`, inside the access token), and
///  * the application user id (`public.users.id`).
/// They are linked by `public.users.auth_user_id`. `organization_members.user_id`
/// and columns such as `created_by` hold the **application** id.
library;

import '../api/backend_api.dart';
import '../models/overview_records.dart';
import '../utilities/app_logger.dart';

/// The outcome of a lookup. [error] is set whenever the answer is not a
/// trustworthy "these are the organizations", so a failure is never mistaken
/// for "belongs to no organization".
class MembershipLookup {
  const MembershipLookup({
    this.appUserId,
    this.memberships = const [],
    this.error,
    this.blocked = false,
    this.denied = false,
    this.registrationPaymentRequired = false,
    this.code,
  });

  final String? appUserId;

  /// Active memberships only.
  final List<OrgMembership> memberships;
  final String? error;

  /// The organization is awaiting approval or was rejected: sign-in must stop.
  final bool blocked;

  /// The server refused the request, so cached memberships must be dropped.
  final bool denied;

  /// Mobile self-service registrant still owes the ₹500 registration fee.
  final bool registrationPaymentRequired;

  final String? code;

  bool get isResolved => error == null;
}

class MembershipResolver {
  const MembershipResolver({required this.backend});

  final BackendApi backend;
  static const _blockedCodes = {
    'ORGANIZATION_PENDING_APPROVAL':
        'Your company registration is waiting for approval by the IRIS team. You will receive an email when it is approved.',
    'ORGANIZATION_REJECTED':
        'Your company registration was not approved. Please contact IRIS support.',
    'REGISTRATION_PAYMENT_REQUIRED':
        'Complete the ₹500 registration payment before signing in.',
    'WEB_ACCESS_BLOCKED':
        'Site Engineer access is available only through the IRIS mobile application. Please sign in using your registered mobile app account.',
  };

  /// `GET /api/v1/auth/me`, the same source the web application uses. A
  /// refusal is final; a temporary failure is reported, not treated as "none".
  Future<MembershipLookup> resolve(String authUserId) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final result = await backend.me();
      final status = result.statusCode;
      if (result.ok) {
        final parsed = fromMe(result.data, authUserId);
        if (parsed != null) return parsed;
        AppLogger.warn('Membership', 'auth/me reply had an unexpected shape');
      } else if (status == 403 && _blockedCodes.containsKey(result.code)) {
        return MembershipLookup(
          error: _blockedCodes[result.code],
          blocked: true,
          denied: true,
          registrationPaymentRequired:
              result.code == 'REGISTRATION_PAYMENT_REQUIRED',
          code: result.code,
        );
      } else if (status == 401 || status == 403) {
        return MembershipLookup(error: result.message, denied: true);
      } else {
        AppLogger.warn('Membership', 'auth/me unavailable (HTTP $status)');
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
    }
    return const MembershipLookup(
      error: 'Your organization could not be loaded. Check your connection.',
    );
  }

  /// Parses `{data: {user: {id, authUserId}, organizations: [...]}}`.
  /// Returns null when the reply does not have that shape.
  static MembershipLookup? fromMe(
    Map<String, dynamic> data,
    String authUserId,
  ) {
    final user = data['user'];
    final organizations = data['organizations'];
    if (user is! Map || organizations is! List) return null;

    final claimed = user['authUserId']?.toString();
    if (claimed != null && claimed != authUserId) {
      return const MembershipLookup(
        error: 'The server returned a different account. Sign in again.',
        denied: true,
      );
    }
    final all = [
      for (final o in organizations)
        if (o is Map)
          OrgMembership(
            organizationId: (o['id'] ?? '').toString(),
            organizationName: (o['name'] ?? '').toString(),
            roleId: (o['roleId'] ?? o['role'] ?? '').toString(),
            status: (o['status'] ?? 'active').toString(),
            planCode: _extractPlanCode(o, data),
            enabledModules: _parseModuleSet(
              o['enabledModules'] ??
                  o['enabled_modules'] ??
                  data['enabledModules'],
            ),
            disabledModules: _parseModuleSet(
              o['disabledModules'] ??
                  o['disabled_modules'] ??
                  data['disabledModules'],
            ),
            permissions: [
              for (final p
                  in (o['permissions'] as List? ??
                      data['permissions'] as List? ??
                      const []))
                p.toString(),
            ],
            projectRoles: {
              for (final entry
                  in (o['projectRoles'] as Map? ??
                          data['projectRoles'] as Map? ??
                          const {})
                      .entries)
                entry.key.toString(): entry.value.toString(),
            },
          ),
    ];
    return _outcome(user['id']?.toString(), all);
  }

  static MembershipLookup _outcome(String? appUserId, List<OrgMembership> all) {
    final usable = all
        .where((m) => m.isUsable && m.organizationId.isNotEmpty)
        .toList();
    if (usable.isEmpty && all.isNotEmpty) {
      final states = all.map((m) => m.status.toLowerCase()).toSet().join(', ');
      return MembershipLookup(
        appUserId: appUserId,
        error: 'Your organization access is not active (status: $states).',
        denied: true,
      );
    }
    return MembershipLookup(appUserId: appUserId, memberships: usable);
  }

  /// Merges the payload returned by `GET /api/v1/me/permissions?organizationId=...`
  /// into an existing [OrgMembership] without dropping organization metadata.
  static OrgMembership mergePermissions(
    OrgMembership membership,
    Map<String, dynamic> data,
  ) {
    final rawPerms = data['permissions'] ?? data['effectivePermissions'];
    final parsedPerms = <String>[];
    if (rawPerms is List) {
      for (final p in rawPerms) {
        if (p != null && p.toString().trim().isNotEmpty) {
          parsedPerms.add(p.toString().trim());
        }
      }
    } else if (rawPerms is Map) {
      for (final entry in rawPerms.entries) {
        if (entry.value == true) {
          parsedPerms.add(entry.key.toString().trim());
        }
      }
    }

    final rawProjectRoles = data['projectRoles'] ?? data['project_roles'];
    final parsedProjectRoles = <String, String>{
      ...membership.projectRoles,
      if (rawProjectRoles is Map)
        for (final entry in rawProjectRoles.entries)
          if (entry.value != null && entry.value.toString().trim().isNotEmpty)
            entry.key.toString(): entry.value.toString().trim(),
    };

    final rawRoleId = (data['roleId'] ?? data['role_id'] ?? data['role'] ?? '')
        .toString()
        .trim();

    final mergedDisabled = {
      ...membership.disabledModules,
      ..._parseModuleSet(data['disabledModules'] ?? data['disabled_modules']),
    };
    final parsedEnabled = _parseModuleSet(
      data['enabledModules'] ?? data['enabled_modules'],
    );
    final rawPlan = _extractPlanCode(const {}, data);

    return OrgMembership(
      organizationId: membership.organizationId,
      organizationName: membership.organizationName,
      roleId: rawRoleId.isNotEmpty ? rawRoleId : membership.roleId,
      status: membership.status,
      planCode: rawPlan.isNotEmpty ? rawPlan : membership.planCode,
      enabledModules: parsedEnabled.isNotEmpty
          ? parsedEnabled
          : membership.enabledModules,
      disabledModules: mergedDisabled,
      permissions: parsedPerms.isNotEmpty
          ? parsedPerms
          : membership.permissions,
      projectRoles: parsedProjectRoles,
    );
  }

  static String _extractPlanCode(Map o, Map data) {
    for (final raw in [
      o['planCode'],
      o['plan_code'],
      o['subscriptionPlan'],
      o['subscription_plan'],
      o['plan'],
      o['subscription'],
      data['planCode'],
      data['plan_code'],
      data['subscriptionPlan'],
      data['subscription_plan'],
      data['plan'],
      data['subscription'],
    ]) {
      if (raw is String && raw.trim().isNotEmpty) return raw.trim();
      if (raw is Map) {
        for (final k in const ['code', 'planCode', 'plan_code', 'id', 'slug']) {
          final v = raw[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
      }
    }
    if (o['isLite'] == true ||
        o['is_lite'] == true ||
        data['isLite'] == true ||
        data['is_lite'] == true) {
      return 'lite_500';
    }
    return '';
  }

  static Set<String> _parseModuleSet(Object? raw) {
    if (raw is! List) return const {};
    return {
      for (final item in raw)
        if (item != null && item.toString().trim().isNotEmpty)
          item.toString().trim().toLowerCase().replaceAll(
            RegExp(r'[\s\-]+'),
            '_',
          ),
    };
  }
}
