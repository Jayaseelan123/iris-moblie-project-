import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/config/api_config.dart';
import 'package:fudho_app/core/constants/team_roles.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End Complete Application Functionality Verification Suite', () {
    late AppState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Supabase.initialize(
        url: ApiConfig.supabaseUrl,
        publishableKey: ApiConfig.supabaseAnonKey,
      );
      state = AppState();
    });

    test('1. Authentication & Role Authority Check', () {
      // Without a verified membership the app grants least privilege.
      expect(state.currentRole, equals(UserRole.teamMember));
      expect(state.isOrgAdmin, isFalse);
      expect(state.isTeamMember, isTrue);

      // Switch role to Site Engineer (Team Member)
      state.switchRole(UserRole.teamMember);
      expect(state.isOrgAdmin, isFalse);
      expect(state.isTeamMember, isTrue);

      // Switch back to Organization Admin
      state.switchRole(UserRole.organizationAdmin);
      expect(state.isOrgAdmin, isTrue);
    });

    test('2. Zones CRUD Operations Check', () async {
      final initialCount = state.Zones.length;

      // Create new Zone
      final newProj = Zone(
        id: 'test_proj_999',
        name: 'Automated Test Infrastructure Zone',
        location: 'Hosur Tech Park',
        progress: 0.10,
        status: 'active',
        startDate: '19 Nov 2026',
        endDate: '31 Dec 2027',
        value: '₹3,20,00,000',
        manager: 'Lead Engineer',
        description: 'Sites: 1 Active / 1 Total',
        totalTasks: 10,
        completedTasks: 1,
      );

      await state.addZone(newProj);
      expect(state.Zones.length, equals(initialCount + 1));
      expect(state.Zones.any((p) => p.id == 'test_proj_999'), isTrue);

      // Delete the created Zone
      await state.deleteZone('test_proj_999');
      expect(state.Zones.length, equals(initialCount));
    });

    test('3. Sites Management Check', () {
      expect(state.sites.isNotEmpty, isTrue);
      final site = state.sites.first;
      expect(site.id, isNotEmpty);
      expect(site.name, isNotEmpty);
      expect(site.ZoneId, isNotEmpty);
    });

    test('4. Workforce & Payroll Functionality Check', () {
      expect(state.employees.isNotEmpty, isTrue);
      expect(state.wagePayables.isNotEmpty, isTrue);

      // Check attendance toggle
      final emp = state.employees.first;
      final initialAttendance = emp.isPresentToday;
      state.toggleEmployeeAttendance(emp.id);
      expect(state.employees.first.isPresentToday, equals(!initialAttendance));
      state.toggleEmployeeAttendance(emp.id); // Revert

      // Disburse wage payable
      final initialPayable = state.wagePayables.first;
      state.updateWagePayableStatus(initialPayable.id, 'Disbursed');
      final updatedPayable = state.wagePayables.firstWhere((w) => w.id == initialPayable.id);
      expect(updatedPayable.status.toLowerCase(), equals('disbursed'));
    });

    test('5. Approvals Decision Execution Check', () {
      expect(state.approvals.isNotEmpty, isTrue);

      final pendingItem = state.approvals.firstWhere(
        (a) => a.status.toLowerCase() == 'pending',
        orElse: () => state.approvals.first,
      );

      // Approve Decision execution
      state.approveApproval(pendingItem.id);
      final approvedItem = state.approvals.firstWhere((a) => a.id == pendingItem.id);
      expect(approvedItem.status.toLowerCase(), equals('approved'));

      // Reject Decision execution on another item
      if (state.approvals.length > 1) {
        final secondItem = state.approvals[1];
        state.rejectApproval(secondItem.id);
        final rejectedItem = state.approvals.firstWhere((a) => a.id == secondItem.id);
        expect(rejectedItem.status.toLowerCase(), equals('rejected'));
      }
    });

    test('6. Audit Ledger Logging & Record ID Overflow Safety Check', () async {
      final initialLogCount = state.auditLogs.length;

      await state.logAuditAction(
        action: 'Civil Site Audit Completed',
        module: 'Operations',
        recordType: 'site_audit',
        recordId: 'uuid-98765432-1234-5678-abcd-0123456789ef',
        details: 'Automated test suite logged durable ledger verification',
      );

      expect(state.auditLogs.length, equals(initialLogCount + 1));

      final newestLog = state.auditLogs.first;
      expect(newestLog.action, equals('Civil Site Audit Completed'));
      expect(newestLog.recordId, equals('uuid-98765432-1234-5678-abcd-0123456789ef'));
      expect(newestLog.recordType, equals('site_audit'));
    });

    test('7. Team Member 13 Canonical Roles Verification', () {
      expect(TeamRoles.all.length, equals(13));
      for (final role in [
        'Organization Admin',
        'Management',
        'Promoter / Developer',
        'Main Engineer / Zone Manager',
        'Architect / Design Engineer',
        'Site Engineer',
        'Site Supervisor',
        'QA/QC Engineer',
        'Safety Officer',
        'Procurement Manager',
        'Finance/Admin',
        'Subcontractor',
        'Auditor / Client',
      ]) {
        expect(TeamRoles.all, contains(role));
      }
    });

    test('8. Finance & Purchase Orders Check', () {
      expect(state.clientInvoices.isNotEmpty, isTrue);
      expect(state.procurements.isNotEmpty, isTrue);
      expect(state.vendors.isNotEmpty, isTrue);

      final inv = state.clientInvoices.first;
      expect(inv.amount, greaterThan(0));
      expect(inv.invoiceNumber, isNotEmpty);
    });
  });
}
