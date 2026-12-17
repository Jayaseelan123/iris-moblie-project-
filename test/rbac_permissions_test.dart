import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/membership_resolver.dart';
import 'package:fudho_app/core/auth/rbac_permissions.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/shared/components/permission_gate.dart';
import 'package:provider/provider.dart';

void main() {
  group('RBAC Baseline & Action-Level Permissions', () {
    test('All 15 specification roles resolve non-empty permission sets', () {
      const roles = [
        'platform_super_admin',
        'organization_owner',
        'organization_admin',
        'promoter_developer',
        'project_manager',
        'architect_design_engineer',
        'civil_site_engineer',
        'site_supervisor',
        'procurement_manager',
        'finance_manager',
        'qaqc_engineer',
        'safety_officer',
        'contractor',
        'auditor_client',
        'worker',
      ];
      for (final r in roles) {
        final ctx = RbacContext(organizationRoleId: r);
        expect(ctx.effectivePermissions, isNotEmpty, reason: 'Role $r');
      }
    });

    test('Action-level separation: view without export/approve, initiate without approve', () {
      const auditor = RbacContext(organizationRoleId: 'auditor_client');
      expect(auditor.can(AppPermission.auditLogView), isTrue);
      expect(auditor.can(AppPermission.auditLogExport), isFalse);
      expect(auditor.can(AppPermission.reportView), isTrue);
      expect(auditor.can(AppPermission.reportExport), isFalse);
      expect(auditor.can(AppPermission.financeInvoiceApprove), isFalse);

      const engineer = RbacContext(organizationRoleId: 'civil_site_engineer');
      expect(engineer.can(AppPermission.executionDailyReportCreate), isTrue);
      expect(engineer.can(AppPermission.labourAttendanceMark), isTrue);
      expect(engineer.can(AppPermission.labourAttendanceReview), isFalse);
      expect(engineer.can(AppPermission.procurementPoApprove), isFalse);
      expect(engineer.can(AppPermission.financePaymentApprove), isFalse);

      const contractor = RbacContext(organizationRoleId: 'contractor');
      expect(contractor.can(AppPermission.financeInvoiceCreate), isTrue);
      expect(contractor.can(AppPermission.financeInvoiceApprove), isFalse);
      expect(contractor.can(AppPermission.financePaymentApprove), isFalse);

      const worker = RbacContext(organizationRoleId: 'worker');
      expect(worker.can(AppPermission.labourView), isTrue);
      expect(worker.can(AppPermission.labourAttendanceMark), isFalse);
      expect(worker.can(AppPermission.financeBudgetView), isFalse);
    });

    test('Maker-checker prevents self-approval and enforces approval limit', () {
      const finance = RbacContext(
        organizationRoleId: 'finance_manager',
        currentUserId: 'user-1',
        approvalLimitInr: 100000,
      );

      // Cannot self-approve own transaction
      expect(
        finance.canApproveTransaction(
          permission: AppPermission.financePaymentApprove,
          createdByUserId: 'user-1',
          amount: 50000,
        ),
        isFalse,
      );

      // Cannot approve above limit
      expect(
        finance.canApproveTransaction(
          permission: AppPermission.financePaymentApprove,
          createdByUserId: 'user-2',
          amount: 150000,
        ),
        isFalse,
      );

      // Can approve another user's transaction within limit
      expect(
        finance.canApproveTransaction(
          permission: AppPermission.financePaymentApprove,
          createdByUserId: 'user-2',
          amount: 50000,
        ),
        isTrue,
      );
    });

    test('Project-scoped role overrides organization role when active', () {
      const zoneA = RbacContext(
        organizationId: 'org-1',
        organizationRoleId: 'auditor_client',
        projectId: 'proj-a',
        projectRoleId: 'project_manager',
      );
      expect(zoneA.can(AppPermission.boqApprove), isTrue);

      const zoneB = RbacContext(
        organizationId: 'org-1',
        organizationRoleId: 'auditor_client',
        projectId: 'proj-b',
        projectRoleId: null,
      );
      expect(zoneB.can(AppPermission.boqApprove), isFalse);
    });

    test('Explicit backend permissions override role baseline', () {
      const ctx = RbacContext(
        organizationRoleId: 'organization_admin',
        explicitPermissions: {AppPermission.projectView, AppPermission.reportView},
      );
      expect(ctx.can(AppPermission.projectView), isTrue);
      expect(ctx.can(AppPermission.financePaymentApprove), isFalse);
    });

    test('MembershipResolver parses permissions and projectRoles from auth/me', () {
      final lookup = MembershipResolver.fromMe({
        'user': {'id': 'u1', 'authUserId': 'auth-1'},
        'organizations': [
          {
            'id': 'org-1',
            'name': 'IRIS Org',
            'roleId': 'project_manager',
            'status': 'active',
            'permissions': ['project.view', 'boq.approve'],
            'projectRoles': {'proj-1': 'finance_manager'},
          },
        ],
      }, 'auth-1');

      expect(lookup, isNotNull);
      expect(lookup!.memberships.single.permissions, ['project.view', 'boq.approve']);
      expect(lookup.memberships.single.projectRoles, {'proj-1': 'finance_manager'});
    });

    testWidgets('PermissionGate renders child only when permission is granted', (tester) async {
      final state = AppState();
      state.switchRole(UserRole.siteManager);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  PermissionGate(
                    permission: AppPermission.executionDailyReportCreate,
                    child: Text('Allowed Action'),
                  ),
                  PermissionGate(
                    permission: AppPermission.financePaymentApprove,
                    fallback: Text('Denied Fallback'),
                    child: Text('Forbidden Action'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Allowed Action'), findsOneWidget);
      expect(find.text('Forbidden Action'), findsNothing);
      expect(find.text('Denied Fallback'), findsOneWidget);
    });
  });
}
