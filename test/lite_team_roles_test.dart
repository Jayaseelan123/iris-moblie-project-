import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_team_roles_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Organization Admin Team & Roles renders exact sections, 5 roles, device policy, email validation, and authorization checks without overflow',
    (tester) async {
      final emptyState = AppState()..switchRole(UserRole.organizationAdmin);
      addTearDown(emptyState.dispose);

      // 1. Empty state across 320x640, 360x800, 412x915
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: emptyState,
            child: const MaterialApp(
              home: LiteTeamRolesScreen(persona: LitePersona.organizationAdmin),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(
        find.textContaining('Admin Only · 5 IRIS Lite Roles'),
        findsOneWidget,
      );
      expect(find.text('Team & Roles'), findsWidgets);
      expect(
        find.text(
          'Invite team members with unlimited seats. Site Engineers are automatically scoped to the IRIS Mobile App.',
        ),
        findsOneWidget,
      );
      expect(find.text('Active Members (0)'), findsOneWidget);
      expect(find.text('No active members returned.'), findsOneWidget);
      expect(find.text('Invitations (0)'), findsOneWidget);
      expect(find.text('No invitations sent yet.'), findsOneWidget);

      // 2. Populated state + invite submission + validation
      final populated = AppState()..switchRole(UserRole.organizationAdmin);
      populated.seedForTest(
        Zones: [
          Zone(
            id: 'p1',
            name: 'chennai Zone',
            location: 'Chennai',
            progress: 40,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
        members: [
          Employee(
            id: 'u1',
            name: '11111111-1111-1111-1111-111111111111',
            role: 'Organization Owner',
            department: 'Office',
            status: 'Active',
            phone: '',
          ),
          Employee(
            id: 'u2',
            name: 'Srinath',
            role: 'Site Engineer',
            department: 'Site',
            status: 'Active',
            phone: '',
          ),
        ],
      );
      addTearDown(populated.dispose);

      String? capturedEmail;
      String? capturedRole;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: populated,
          child: MaterialApp(
            home: LiteTeamRolesScreen(
              key: const ValueKey('populated_team'),
              persona: LitePersona.organizationAdmin,
              onSendInvitation:
                  ({
                    required String email,
                    required String targetRole,
                    String? ZoneId,
                  }) async {
                    capturedEmail = email;
                    capturedRole = targetRole;
                    return {
                      'success': true,
                      'message': 'Invitation sent to $email.',
                    };
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Active Members (2)'), findsOneWidget);
      // UUID must not be displayed as a member name
      expect(find.text('11111111-1111-1111-1111-111111111111'), findsNothing);
      expect(find.text('Team Member'), findsOneWidget);
      expect(find.text('Srinath'), findsOneWidget);
      expect(find.text('Mobile App Only'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Send Invitation'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Device policy: Site Engineers log in via the IRIS Mobile App for live-camera GPS photos, 14-trade daily headcounts, and cement logging. Web desktop login is restricted for Site Engineers on Lite.',
        ),
        findsOneWidget,
      );

      // Invalid email check
      await tester.enterText(
        find.widgetWithText(TextField, 'Work Email *'),
        'not-an-email',
      );
      await tester.tap(find.text('Send Invitation'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid work email address.'), findsOneWidget);

      // Valid trimmed email check
      await tester.enterText(
        find.widgetWithText(TextField, 'Work Email *'),
        '  engineer@company.com  ',
      );
      await tester.tap(find.text('Send Invitation'));
      await tester.pumpAndSettle();
      expect(capturedEmail, 'engineer@company.com');
      expect(capturedRole, 'organization_admin');

      // 3. Unauthorized personas cannot access Team & Roles
      for (final blocked in const [
        LitePersona.siteEngineer,
        LitePersona.designTeam,
        LitePersona.ZoneManager,
        LitePersona.accountsManager,
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: populated,
            child: MaterialApp(
              home: LiteTeamRolesScreen(
                key: ValueKey('blocked_${blocked.name}'),
                persona: blocked,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Access denied. Team & Roles is restricted to Organization Admin.',
          ),
          findsOneWidget,
        );
        expect(find.text('Send Invitation'), findsNothing);
      }
    },
  );

  testWidgets(
    'Team & Roles separates invitation statuses, detects expired pending, supports resend/revoke, member details, and conflict checks',
    (tester) async {
      final emp = Employee.fromJson({
        'user_id': '22222222-2222-2222-2222-222222222222',
        'roleId': 'Zone_manager',
        'users': {
          'fullName': 'Dharani PM',
          'email': 'dharani.pm@company.com',
          'status': 'Active',
        },
      });
      expect(emp.name, 'Dharani PM');
      expect(emp.email, 'dharani.pm@company.com');
      expect(emp.role, 'Zone Manager');

      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(members: [emp]);
      final seededInvitations = [
        TeamInvitation(
          id: 'inv-pending',
          email: 'pending@company.com',
          targetRole: 'civil_site_engineer',
          status: 'pending',
          delivery: 'sent',
          expires: DateTime.now()
              .add(const Duration(days: 5))
              .toIso8601String(),
          ZoneId: 'p1',
          ZoneName: 'chennai Zone',
        ),
        TeamInvitation(
          id: 'inv-accepted',
          email: 'accepted@company.com',
          targetRole: 'finance_manager',
          status: 'accepted',
          delivery: 'sent',
          expires: '',
        ),
        TeamInvitation(
          id: 'inv-expired',
          email: 'expired@company.com',
          targetRole: 'architect_design_engineer',
          status: 'pending',
          delivery: 'sent',
          expires: DateTime.now()
              .subtract(const Duration(days: 2))
              .toIso8601String(),
        ),
      ];
      addTearDown(state.dispose);

      String? resentId;
      String? revokedId;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LiteTeamRolesScreen(
              persona: LitePersona.organizationAdmin,
              initialInvitations: seededInvitations,
              onResendInvitation: (id) async {
                resentId = id;
                return {'success': true, 'message': 'Invitation resent.'};
              },
              onRevokeInvitation: (id) async {
                revokedId = id;
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Summary separates pending (1) vs accepted (1) — expired is not counted as pending
      expect(find.text('Pending: 1 · Accepted: 1'), findsOneWidget);
      expect(find.text('Dharani PM'), findsOneWidget);
      expect(find.text('EXPIRED'), findsOneWidget);

      // Member details sheet opens
      await tester.tap(find.text('Dharani PM'));
      await tester.pumpAndSettle();
      expect(find.text('Device Access'), findsOneWidget);
      expect(
        find.text(
          'Role and membership updates are managed in the IRIS web console.',
        ),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Resend and Revoke actions work
      await tester.scrollUntilVisible(
        find.text('Resend').first,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Resend').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resend').first);
      await tester.pumpAndSettle();
      expect(resentId, 'inv-pending');

      await tester.ensureVisible(find.text('Revoke'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Revoke'));
      await tester.pumpAndSettle();
      expect(find.text('Revoke Invitation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();
      expect(revokedId, 'inv-pending');

      // Duplicate pending invitation conflict is blocked inline
      await tester.scrollUntilVisible(
        find.text('Send Invitation'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Work Email *'),
        'pending@company.com',
      );
      await tester.tap(find.text('Send Invitation'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'A pending invitation already exists for pending@company.com.',
        ),
        findsOneWidget,
      );
    },
  );
}
