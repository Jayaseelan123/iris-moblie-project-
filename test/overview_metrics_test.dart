// Calculation and row-mapping tests for the overview screens.
//
// Rows below are FIXTURES shaped like the real database columns. They prove the
// mapping and arithmetic, not the contents of the live database.
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/json_values.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/overview/overview_metrics.dart' as m;
import 'package:fudho_app/core/services/api_service.dart';

ClientInvoice invoice(String status, num total, num paid) =>
    ClientInvoice.fromJson({
      'id': '$status$total',
      'status': status,
      'total_amount': total,
      'paid_amount': paid,
    });

SiteItem site(String status, DateTime? lastReport) => SiteItem.fromJson({
      'id': 's',
      'status': status,
    }).copyWith(lastReportDate: lastReport);

void main() {
  group('Row mapping uses real columns and invents nothing', () {
    test('Zone: contract_value and target_end_date; blanks stay blank', () {
      final p = Zone.fromJson({
        'id': 'p1',
        'name': 'Tower',
        'status': 'active',
        'contract_value': 1240000,
        'target_end_date': '2027-03-31',
        'start_date': null,
        'location': null,
      });
      expect(p.value, '₹12,40,000.00');
      expect(p.endDate, '2027-03-31');
      expect(p.startDate, 'Not set');
      expect(p.location, 'Location not recorded');
      expect(p.manager, 'Not assigned');
      expect(p.progressTracked, isFalse);
      expect(p.progressLabel, 'Not tracked');
      expect(p.totalTasks, 0);
    });

    test('Zone without a contract value is not given one', () {
      final p = Zone.fromJson({'id': 'p2', 'name': 'x', 'status': 'active'});
      expect(p.value, 'Not recorded');
      expect(p.contractValue, isNull);
      expect(p.endDate, 'Not set');
    });

    test('purchase order and wage amounts are read (were always 0)', () {
      final po = ProcurementItem.fromJson({
        'id': 'po',
        'po_number': 'PO-9',
        'total_amount': '4200.50',
        'status': 'pending_approval',
        'vendors': {'name': 'Acme'},
      });
      expect(po.amount, 4200.50);
      expect(po.status, 'Pending Approval');
      expect(po.vendor, 'Acme');

      final wage = WagePayable.fromJson(
          {'id': 'w', 'net_amount': 900, 'status': 'settled'});
      expect(wage.amount, 900);
      expect(wage.totalDays, 0);
    });

    test('claim uses total_amount and assumes no retention', () {
      final c = ClaimItem.fromJson(
          {'id': 'c', 'claim_number': 'C-1', 'total_amount': 500});
      expect(c.amount, 500);
      expect(c.netPayableAmount, 500);
    });

    test('audit entry never fabricates actor or IP', () {
      final log = AuditLogItem.fromJson({
        'id': 'a',
        'action': 'Zone.create',
        'resource_type': 'Zone',
        'created_at': '2026-11-20T10:00:00Z',
      });
      expect(log.userName, 'Unknown user');
      expect(log.userEmail, isEmpty);
      expect(log.ipAddress, isEmpty);
      expect(log.role, isEmpty);
      expect(log.action, 'Zone Create');
      expect(log.createdAt, isNotNull);
    });

    test('member comes from organization_members with embedded user', () {
      final e = Employee.fromJson({
        'user_id': 'u1',
        'role_id': 'site_supervisor',
        'users': {'name': 'A', 'email': 'a@x.test', 'status': 'active'},
      });
      expect(e.id, 'u1');
      expect(e.role, 'Site Supervisor');
      expect(e.contact, 'a@x.test');
      expect(e.phone, isEmpty);
      expect(e.isPresentToday, isFalse);
    });
  });

  group('Calculations', () {
    test('receivables exclude cancelled invoices', () {
      final r = m.ReceivablesSummary.from([
        invoice('sent', 1000, 0),
        invoice('partially_paid', 500, 200),
        invoice('draft', 0, 0),
        invoice('overdue', 300, 0),
        invoice('cancelled', 9999, 0),
      ]);
      expect(r.invoiceCount, 4);
      expect(r.invoiced, 1800);
      expect(r.collected, 200);
      expect(r.outstanding, 1600);
      expect(r.overdueCount, 1);
    });

    test('commitment buckets count only qualifying statuses', () {
      ProcurementItem po(String s, num a) => ProcurementItem.fromJson(
          {'id': s, 'status': s, 'total_amount': a});
      ClaimItem claim(String s, num a) =>
          ClaimItem.fromJson({'id': s, 'status': s, 'total_amount': a});
      WagePayable wage(String s, num a) =>
          WagePayable.fromJson({'id': s, 'status': s, 'net_amount': a});
      SiteExpense expense(String s, num a) =>
          SiteExpense.fromJson({'id': s, 'status': s, 'amount': a});
      SubcontractorInvoice sub(String s, num t, num p) =>
          SubcontractorInvoice.fromJson(
              {'id': s, 'status': s, 'total_amount': t, 'paid_amount': p});

      final c = m.CommitmentSummary.from(
        expenses: [expense('approved', 100), expense('pending', 50)],
        purchaseOrders: [
          po('approved', 10),
          po('closed', 20),
          po('draft', 40),
          po('submitted', 80),
          po('cancelled', 160),
        ],
        claims: [claim('approved', 7), claim('submitted', 9)],
        subcontractorInvoices: [
          sub('approved', 100, 40),
          sub('cancelled', 500, 0),
        ],
        wagePayables: [wage('settled', 3), wage('submitted', 4)],
      );
      expect(c.approvedSiteExpenses, 100);
      expect(c.committedPurchaseOrders, 30);
      expect(c.certifiedClaims, 7);
      expect(c.subcontractorInvoiced, 100);
      expect(c.subcontractorPaid, 40);
      expect(c.subcontractorOutstanding, 60);
      expect(c.approvedWages, 3);
    });

    test('pending and settled wage figures do not overlap', () {
      final list = [
        for (final s in ['draft', 'submitted', 'approved', 'settled', 'cancelled'])
          WagePayable.fromJson({'id': s, 'status': s, 'net_amount': 10}),
      ];
      expect(m.pendingWageCount(list), 1); // only submitted awaits a decision
      expect(m.settledWageTotal(list), 10);
    });

    test('claims awaiting a decision are submitted or under review', () {
      final list = [
        for (final s in ['draft', 'submitted', 'under_review', 'approved', 'rejected', 'closed'])
          ClaimItem.fromJson({'id': s, 'status': s}),
      ];
      expect(m.pendingClaimCount(list), 2);
    });

    test('a draft daily report does not count as filed', () {
      DailyReportRecord r(String date, String status) => DailyReportRecord.fromJson(
          {'id': date, 'site_id': 's', 'report_date': date, 'status': status});
      expect(
        m.latestReportDate([r('2026-11-20', 'submitted'), r('2026-11-24', 'draft')]),
        DateTime(2026, 11, 20),
      );
    });

    test('missing daily report: active sites, two days or more', () {
      final today = DateTime(2026, 11, 25, 18);
      expect(m.isReportMissing(site('active', null), today), isTrue);
      expect(m.isReportMissing(site('active', DateTime(2026, 11, 24)), today), isFalse);
      expect(m.isReportMissing(site('active', DateTime(2026, 11, 23)), today), isTrue);
      expect(m.isReportMissing(site('completed', null), today), isFalse);
    });

    test('attendance summary uses the latest date only', () {
      AttendanceRecord a(String date, String status) => AttendanceRecord.fromJson(
          {'id': '$date$status', 'site_id': 's', 'attendance_date': date, 'status': status});
      final s = m.AttendanceSummary.from([
        a('2026-11-24T14:30:00', 'half_day'),
        a('2026-11-20', 'present'),
        a('2026-11-24', 'present'),
        a('2026-11-24', 'absent'),
      ]);
      expect(formatDate(s.latestDate), '2026-11-24');
      expect(s.presentOnLatestDate, 2); // timestamps on one day are grouped
      expect(s.recordsOnLatestDate, 3);
      expect(s.manDays, 3);
    });

    test('audit date filter is calendar based', () {
      final now = DateTime(2026, 11, 25, 9);
      bool f(DateTime d, String name) => m.matchesDateFilter(d, name, now);
      expect(f(DateTime(2026, 11, 25, 0, 1), 'Today'), isTrue);
      expect(f(DateTime(2026, 11, 24, 23), 'Today'), isFalse);
      expect(f(DateTime(2026, 11, 19), 'Last 7 Days'), isTrue);
      expect(f(DateTime(2026, 11, 18), 'Last 7 Days'), isFalse);
      expect(f(DateTime(2026, 10, 27), 'Last 30 Days'), isTrue);
      expect(f(DateTime(2026, 10, 26), 'Last 30 Days'), isFalse);
      expect(m.matchesDateFilter(null, 'Today', now), isFalse);
      expect(m.matchesDateFilter(null, 'All Time', now), isTrue);
    });

    test('sanctioned budget sums the latest version only', () {
      BudgetRecord b(int v, num a) => BudgetRecord.fromJson(
          {'id': '$v$a', 'Zone_id': 'p', 'version': v, 'amount': a});
      expect(m.sanctionedBudget([b(1, 100), b(2, 60), b(2, 50)], 'p'), 110);
      expect(m.sanctionedBudget([], 'p'), isNull);
    });

    test('Indian currency grouping', () {
      expect(formatInr(0), '₹0.00');
      expect(formatInr(999.5), '₹999.50');
      expect(formatInr(100000), '₹1,00,000.00');
      expect(formatInr(-12345678), '-₹1,23,45,678.00');
    });
  });

  group('Authorization', () {
    test('role comes from role_id; unknown roles get least privilege', () {
      expect(ApiService.roleFromId('organization_admin'), UserRole.organizationAdmin);
      expect(ApiService.roleFromId('organization_owner'), UserRole.organizationAdmin);
      expect(ApiService.roleFromId('site_supervisor'), UserRole.siteManager);
      expect(ApiService.roleFromId('worker'), UserRole.teamMember);
      expect(ApiService.roleFromId(''), UserRole.teamMember);
    });

    test('an email address never grants a role', () {
      for (final email in ['admin@evil.test', 'info@infrys.com']) {
        expect(
          UserProfile.fromJson({'id': 'x', 'email': email}).role,
          UserRole.teamMember,
        );
      }
    });

    test('suspended or invited memberships are not usable', () {
      for (final s in ['invited', 'suspended', 'revoked']) {
        expect(
          OrgMembership.fromJson({'organization_id': 'o', 'status': s}).isUsable,
          isFalse,
        );
      }
    });

    test('memberships of unapproved organizations are not usable', () {
      OrgMembership member(String orgStatus) => OrgMembership.fromJson({
            'organization_id': 'o',
            'status': 'active',
            'organizations': {'name': 'n', 'status': orgStatus},
          });
      expect(member('active').isUsable, isTrue);
      for (final s in ['pending_approval', 'rejected', 'suspended']) {
        expect(member(s).isUsable, isFalse, reason: s);
      }
    });

    test('signed out: sign-in fails and reads return nothing', () async {
      final api = ApiService();
      final result = await api.login('admin@example.test', 'whatever123');
      expect(result['success'], isFalse);
      expect(api.isAuthenticated, isFalse);
      expect(api.currentUser, isNull);
      expect(await api.resolveOrganizationId(), isNull);
      expect(await api.fetchLiveZones(), isNull);
      expect(await api.fetchLiveAuditLogs(), isNull);
    });
  });
}
