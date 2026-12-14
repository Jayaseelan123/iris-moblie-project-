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
  });

  final String? appUserId;

  /// Active memberships only.
  final List<OrgMembership> memberships;
  final String? error;

  /// The organization is awaiting approval or was rejected: sign-in must stop.
  final bool blocked;

  /// The server refused the request, so cached memberships must be dropped.
  final bool denied;

  bool get isResolved => error == null;
}

class MembershipResolver {
  const MembershipResolver({required this.backend});

  final BackendApi backend;
  static const _blockedCodes = {
    'ORGANIZATION_PENDING_APPROVAL':
        'Your organization is still waiting for approval.',
    'ORGANIZATION_REJECTED':
        'Your organization registration was not approved.',
  };

  /// `GET /api/v1/auth/me`, the same source the web application uses. A
  /// refusal is final; a temporary failure is reported, not treated as "none".
  Future<MembershipLookup> resolve(String authUserId) async {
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
      );
    } else if (status == 401 || status == 403) {
      return MembershipLookup(error: result.message, denied: true);
    } else {
      AppLogger.warn('Membership', 'auth/me unavailable (HTTP $status)');
    }
    return const MembershipLookup(
      error: 'Your organization could not be loaded. Check your connection.',
    );
  }
  /// Parses `{data: {user: {id, authUserId}, organizations: [...]}}`.
  /// Returns null when the reply does not have that shape.
  static MembershipLookup? fromMe(
      Map<String, dynamic> data, String authUserId) {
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
            permissions: [
              for (final p in (o['permissions'] as List? ??
                  data['permissions'] as List? ??
                  const []))
                p.toString(),
            ],
            ZoneRoles: {
              for (final entry in (o['ZoneRoles'] as Map? ??
                      data['ZoneRoles'] as Map? ??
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
        error: 'Your organization membership is not active (status: $states).',
        denied: true,
      );
    }
    return MembershipLookup(appUserId: appUserId, memberships: usable);
  }
}
