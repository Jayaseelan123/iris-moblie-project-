/// 15 Canonical IRIS AI Platform Roles (Section 4).
enum CanonicalRole {
  platformSuperAdmin('platform_super_admin', 'Platform Super Admin'),
  organizationOwner('org_owner', 'Organization Owner'),
  organizationAdmin('org_admin', 'Organization Admin'),
  promoterDeveloper('promoter_developer', 'Promoter / Developer'),
  projectManager('project_manager', 'Project Manager'),
  architectDesignEngineer('architect_design_engineer', 'Architect / Design Engineer'),
  civilSiteEngineer('civil_site_engineer', 'Civil / Site Engineer'),
  siteSupervisor('site_supervisor', 'Site Supervisor'),
  procurementManager('procurement_manager', 'Procurement Manager'),
  financeManager('finance_manager', 'Finance Manager'),
  qaQcEngineer('qa_qc_engineer', 'QA/QC Engineer'),
  safetyOfficer('safety_officer', 'Safety Officer'),
  contractor('contractor', 'Contractor'),
  auditorClient('auditor_client', 'Auditor / Client'),
  worker('worker', 'Worker');

  const CanonicalRole(this.id, this.label);

  final String id;
  final String label;

  static CanonicalRole fromRaw(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase().replaceAll(RegExp(r'[\s\-/]+'), '_');
    for (final role in CanonicalRole.values) {
      if (role.id == normalized || role.name.toLowerCase() == normalized) {
        return role;
      }
    }
    if (normalized.contains('super')) return CanonicalRole.platformSuperAdmin;
    if (normalized.contains('owner')) return CanonicalRole.organizationOwner;
    if (normalized.contains('management')) return CanonicalRole.organizationAdmin;
    if (normalized.contains('org_admin') || normalized == 'admin') return CanonicalRole.organizationAdmin;
    if (normalized.contains('promoter') || normalized.contains('developer')) return CanonicalRole.promoterDeveloper;
    if (normalized.contains('architect') || normalized.contains('design')) return CanonicalRole.architectDesignEngineer;
    if (normalized.contains('civil') || normalized.contains('site_engineer')) return CanonicalRole.civilSiteEngineer;
    if (normalized.contains('supervisor')) return CanonicalRole.siteSupervisor;
    if (normalized.contains('procurement') || normalized.contains('store')) return CanonicalRole.procurementManager;
    if (normalized.contains('finance')) return CanonicalRole.financeManager;
    if (normalized.contains('qa') || normalized.contains('qc') || normalized.contains('quality')) return CanonicalRole.qaQcEngineer;
    if (normalized.contains('safety')) return CanonicalRole.safetyOfficer;
    if (normalized.contains('subcontractor') || normalized.contains('contractor')) return CanonicalRole.contractor;
    if (normalized.contains('auditor') || normalized.contains('client')) return CanonicalRole.auditorClient;
    if (normalized.contains('worker')) return CanonicalRole.worker;
    return CanonicalRole.projectManager;
  }
}

enum MembershipStatus {
  active,
  invited,
  suspended,
  revoked,
  expired;

  static MembershipStatus fromRaw(String? raw) {
    switch ((raw ?? 'active').trim().toLowerCase()) {
      case 'invited':
      case 'pending':
        return MembershipStatus.invited;
      case 'suspended':
        return MembershipStatus.suspended;
      case 'revoked':
      case 'deactivated':
        return MembershipStatus.revoked;
      case 'expired':
        return MembershipStatus.expired;
      default:
        return MembershipStatus.active;
    }
  }
}

/// Server-authoritative authorization context returned by `/api/v1/auth/me`.
///
/// The mobile UI uses this purely to tailor views; the backend remains the
/// sole enforcement authority for every request.
class AuthorizationContext {
  const AuthorizationContext({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.role,
    this.organizationId,
    this.organizationName,
    this.projectId,
    this.siteId,
    this.permissions = const {},
    this.approvalLimit,
    this.membershipStatus = MembershipStatus.active,
    this.expiresAt,
  });

  final String userId;
  final String email;
  final String fullName;
  final CanonicalRole role;
  final String? organizationId;
  final String? organizationName;
  final String? projectId;
  final String? siteId;
  final Set<String> permissions;
  final double? approvalLimit;
  final MembershipStatus membershipStatus;
  final DateTime? expiresAt;

  bool get isMembershipValid {
    if (membershipStatus == MembershipStatus.suspended ||
        membershipStatus == MembershipStatus.revoked ||
        membershipStatus == MembershipStatus.expired) {
      return false;
    }
    if (expiresAt != null && DateTime.now().isAfter(expiresAt!)) {
      return false;
    }
    return true;
  }

  bool hasPermission(String permission) {
    if (!isMembershipValid) return false;
    return permissions.contains(permission) || permissions.contains('*');
  }

  bool hasAnyPermission(Iterable<String> requiredPermissions) {
    if (!isMembershipValid) return false;
    return requiredPermissions.any(hasPermission);
  }

  /// Enforces UI-level maker-checker guard (backed by server enforcement).
  bool canApproveItem({required String? submittedByUserId, String? requiredPermission}) {
    if (!isMembershipValid) return false;
    if (submittedByUserId != null && submittedByUserId == userId) {
      return false;
    }
    if (requiredPermission != null && permissions.isNotEmpty) {
      return hasPermission(requiredPermission);
    }
    return true;
  }

  factory AuthorizationContext.fromJson(Map<String, dynamic> json) {
    final payload = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    final userObj = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : payload;

    final rawPerms = payload['permissions'];
    final permSet = <String>{};
    if (rawPerms is List) {
      for (final p in rawPerms) {
        permSet.add(p.toString());
      }
    }

    final rawExpiry = payload['expiresAt'] ?? payload['expires_at'];
    DateTime? parsedExpiry;
    if (rawExpiry is String && rawExpiry.isNotEmpty) {
      parsedExpiry = DateTime.tryParse(rawExpiry);
    }

    final limitVal = payload['approvalLimit'] ?? payload['approval_limit'];

    return AuthorizationContext(
      userId: (userObj['id'] ?? '').toString(),
      email: (userObj['email'] ?? '').toString(),
      fullName: (userObj['fullName'] ?? userObj['full_name'] ?? 'User').toString(),
      role: CanonicalRole.fromRaw(
        (payload['roleId'] ?? payload['role_id'] ?? userObj['role'] ?? 'project_manager').toString(),
      ),
      organizationId: (payload['organizationId'] ?? payload['organization_id'] ?? userObj['organizationId'])?.toString(),
      organizationName: (payload['organizationName'] ?? payload['organization_name'] ?? userObj['organizationName'])?.toString(),
      projectId: (payload['projectId'] ?? payload['project_id'])?.toString(),
      siteId: (payload['siteId'] ?? payload['site_id'])?.toString(),
      permissions: permSet,
      approvalLimit: limitVal is num ? limitVal.toDouble() : double.tryParse('${limitVal ?? ''}'),
      membershipStatus: MembershipStatus.fromRaw(
        (payload['membershipStatus'] ?? payload['membership_status'] ?? 'active').toString(),
      ),
      expiresAt: parsedExpiry,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'email': email,
        'fullName': fullName,
        'roleId': role.id,
        'organizationId': organizationId,
        'organizationName': organizationName,
        'projectId': projectId,
        'siteId': siteId,
        'permissions': permissions.toList(),
        'approvalLimit': approvalLimit,
        'membershipStatus': membershipStatus.name,
        'expiresAt': expiresAt?.toIso8601String(),
      };
}

