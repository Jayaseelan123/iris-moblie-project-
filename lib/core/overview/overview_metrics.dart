/// The single definition of every overview calculation.
///
/// Screens must call these instead of re-deriving counts, so that the same
/// number is shown wherever the same metric appears.
library;

import '../models/models.dart';
import '../models/overview_records.dart';

/// Lower-cases and unifies separators: `Partially_Paid` → `partially paid`.
String normalizeStatus(String status) =>
    status.toLowerCase().replaceAll(RegExp(r'[\s_\-]+'), ' ').trim();

bool _isIn(String status, Set<String> set) => set.contains(normalizeStatus(status));

/// Status groupings, using the values of the database enums.
class StatusSets {
  StatusSets._();

  static const voided = {'cancelled', 'rejected'};
  static const approvedExpense = {'approved', 'settled'};
  static const pendingExpense = {'submitted', 'under review'};
  static const committedPo = {'approved', 'closed'};
  static const pendingPo = {'submitted'};
  static const certifiedClaim = {'approved', 'closed'};
  static const pendingClaim = {'submitted', 'under review'};
  static const approvedWage = {'approved', 'settled'};
  static const settledWage = {'settled'};
  static const pendingWage = {'submitted'};
  static const presentAttendance = {'present', 'half day'};
  static const closedIssue = {'closed', 'resolved'};
}

double _sum<T>(Iterable<T> items, double Function(T) value) =>
    items.fold(0.0, (total, item) => total + value(item));

// ---------------------------------------------------------------------------
// Projects and sites
// ---------------------------------------------------------------------------

int countByStatus(Iterable<String> statuses, String wanted) =>
    statuses.where((s) => normalizeStatus(s) == normalizeStatus(wanted)).length;

int activeProjectCount(Iterable<Project> projects) =>
    countByStatus(projects.map((p) => p.status), 'active');

int completedProjectCount(Iterable<Project> projects) =>
    countByStatus(projects.map((p) => p.status), 'completed');

int activeSiteCount(Iterable<SiteItem> sites) =>
    countByStatus(sites.map((s) => s.status), 'active');

int siteCountForProject(Iterable<SiteItem> sites, String projectId) =>
    sites.where((s) => s.projectId == projectId).length;

int activeSiteCountForProject(Iterable<SiteItem> sites, String projectId) =>
    activeSiteCount(sites.where((s) => s.projectId == projectId));

// ---------------------------------------------------------------------------
// Client invoices (accounts receivable)
// ---------------------------------------------------------------------------

class ReceivablesSummary {
  const ReceivablesSummary({
    required this.invoiceCount,
    required this.invoiced,
    required this.collected,
    required this.outstanding,
    required this.overdueCount,
  });

  final int invoiceCount;
  final double invoiced;
  final double collected;
  final double outstanding;
  final int overdueCount;

  /// Cancelled and void invoices are excluded from every figure.
  factory ReceivablesSummary.from(Iterable<ClientInvoice> invoices) {
    final live =
        invoices.where((i) => !_isIn(i.status, StatusSets.voided)).toList();
    return ReceivablesSummary(
      invoiceCount: live.length,
      invoiced: _sum<ClientInvoice>(live, (i) => i.amount),
      collected: _sum<ClientInvoice>(live, (i) => i.amountPaid),
      outstanding: _sum<ClientInvoice>(live, (i) => i.outstandingBalance),
      overdueCount: countByStatus(live.map((i) => i.status), 'overdue'),
    );
  }
}

// ---------------------------------------------------------------------------
// Financial commitments & actuals
// ---------------------------------------------------------------------------

/// Separate accounting buckets — deliberately never added together.
class CommitmentSummary {
  const CommitmentSummary({
    required this.approvedSiteExpenses,
    required this.committedPurchaseOrders,
    required this.certifiedClaims,
    required this.subcontractorInvoiced,
    required this.subcontractorPaid,
    required this.subcontractorOutstanding,
    required this.approvedWages,
  });

  final double approvedSiteExpenses;
  final double committedPurchaseOrders;
  final double certifiedClaims;
  final double subcontractorInvoiced;
  final double subcontractorPaid;
  final double subcontractorOutstanding;
  final double approvedWages;

  factory CommitmentSummary.from({
    required Iterable<SiteExpense> expenses,
    required Iterable<ProcurementItem> purchaseOrders,
    required Iterable<ClaimItem> claims,
    required Iterable<SubcontractorInvoice> subcontractorInvoices,
    required Iterable<WagePayable> wagePayables,
  }) {
    final invoices = subcontractorInvoices
        .where((i) => !_isIn(i.status, StatusSets.voided))
        .toList();
    return CommitmentSummary(
      approvedSiteExpenses: _sum<SiteExpense>(
        expenses.where((e) => _isIn(e.status, StatusSets.approvedExpense)),
        (e) => e.amount,
      ),
      committedPurchaseOrders: _sum<ProcurementItem>(
        purchaseOrders.where((p) => _isIn(p.status, StatusSets.committedPo)),
        (p) => p.amount,
      ),
      certifiedClaims: _sum<ClaimItem>(
        claims.where((c) => _isIn(c.status, StatusSets.certifiedClaim)),
        (c) => c.amount,
      ),
      subcontractorInvoiced:
          _sum<SubcontractorInvoice>(invoices, (i) => i.totalAmount),
      subcontractorPaid:
          _sum<SubcontractorInvoice>(invoices, (i) => i.paidAmount),
      subcontractorOutstanding: _sum<SubcontractorInvoice>(
        invoices,
        (i) => (i.totalAmount - i.paidAmount).clamp(0.0, double.infinity),
      ),
      approvedWages: _sum<WagePayable>(
        wagePayables.where((w) => _isIn(w.status, StatusSets.approvedWage)),
        (w) => w.amount,
      ),
    );
  }
}

class CashFloatSummary {
  const CashFloatSummary({
    required this.approvedReplenishments,
    required this.approvedExpenses,
    required this.reconciliationAdjustments,
    required this.netFloat,
    required this.totalRecords,
  });

  final double approvedReplenishments;
  final double approvedExpenses;
  final double reconciliationAdjustments;
  final double netFloat;
  final int totalRecords;

  factory CashFloatSummary.fromEntries(Iterable<PettyCashEntry> entries) {
    final list = entries.toList();
    final valid = list.where((e) => e.countsTowardBalance).toList();
    final replenished = _sum<PettyCashEntry>(
      valid.where((e) => e.normalizedType == 'replenishment'),
      (e) => e.amount,
    );
    final expenses = _sum<PettyCashEntry>(
      valid.where((e) => e.normalizedType == 'expense'),
      (e) => e.amount,
    );
    final reconciliations = _sum<PettyCashEntry>(
      valid.where((e) => e.normalizedType == 'reconciliation'),
      (e) => e.amount,
    );
    return CashFloatSummary(
      approvedReplenishments: replenished,
      approvedExpenses: expenses,
      reconciliationAdjustments: reconciliations,
      netFloat: replenished - expenses + reconciliations,
      totalRecords: list.length,
    );
  }
}

class PaymentLedgerSummary {
  const PaymentLedgerSummary({
    required this.clientInflow,
    required this.outflowDisbursements,
    required this.netCashFlow,
    required this.settledCount,
    required this.totalCount,
  });

  final double clientInflow;
  final double outflowDisbursements;
  final double netCashFlow;
  final int settledCount;
  final int totalCount;

  factory PaymentLedgerSummary.fromPayments(Iterable<PaymentRecord> payments) {
    final list = payments.toList();
    final completed = list.where((p) => p.normalizedStatus == 'Completed').toList();
    final inflow = _sum<PaymentRecord>(
      completed.where((p) => p.isInflow),
      (p) => p.amount,
    );
    final outflow = _sum<PaymentRecord>(
      completed.where((p) => !p.isInflow),
      (p) => p.amount,
    );
    return PaymentLedgerSummary(
      clientInflow: inflow,
      outflowDisbursements: outflow,
      netCashFlow: inflow - outflow,
      settledCount: completed.length,
      totalCount: list.length,
    );
  }
}

// ---------------------------------------------------------------------------
// Claims and wages
// ---------------------------------------------------------------------------

int pendingClaimCount(Iterable<ClaimItem> claims) =>
    claims.where((c) => _isIn(c.status, StatusSets.pendingClaim)).length;

int pendingWageCount(Iterable<WagePayable> payables) =>
    payables.where((w) => _isIn(w.status, StatusSets.pendingWage)).length;

double settledWageTotal(Iterable<WagePayable> payables) => _sum<WagePayable>(
      payables.where((w) => _isIn(w.status, StatusSets.settledWage)),
      (w) => w.amount,
    );

// ---------------------------------------------------------------------------
// Attendance and daily reports
// ---------------------------------------------------------------------------

class AttendanceSummary {
  const AttendanceSummary({
    this.latestDate,
    this.presentOnLatestDate = 0,
    this.recordsOnLatestDate = 0,
    this.manDays = 0,
  });

  final DateTime? latestDate;
  final int presentOnLatestDate;
  final int recordsOnLatestDate;

  /// All-time count of present records.
  final int manDays;

  /// Attendance timestamps are grouped by local calendar day.
  factory AttendanceSummary.from(Iterable<AttendanceRecord> records) {
    DateTime? dayOf(AttendanceRecord r) =>
        r.date == null ? null : dateOnly(r.date!.toLocal());
    DateTime? latest;
    for (final r in records) {
      final d = dayOf(r);
      if (d != null && (latest == null || d.isAfter(latest))) latest = d;
    }
    final onLatest =
        records.where((r) => latest != null && dayOf(r) == latest).toList();
    bool present(AttendanceRecord r) =>
        _isIn(r.status, StatusSets.presentAttendance);
    return AttendanceSummary(
      latestDate: latest,
      presentOnLatestDate: onLatest.where(present).length,
      recordsOnLatestDate: onLatest.length,
      manDays: records.where(present).length,
    );
  }
}

DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

int presentOnDay(Iterable<AttendanceRecord> records, DateTime day) {
  var total = 0;
  for (final r in records) {
    if (r.date == null) continue;
    if (dateOnly(r.date!.toLocal()) != dateOnly(day)) continue;
    if (!_isIn(r.status, StatusSets.presentAttendance) &&
        r.status.trim().isNotEmpty &&
        r.workerCount <= 0) {
      continue;
    }
    // Headcount rows store a workerCount; legacy rows count as 1 present.
    total += r.workerCount > 0 ? r.workerCount : 1;
  }
  return total;
}

/// Sum of worker counts for [day], grouped by trade label.
Map<String, int> headcountByTrade(Iterable<AttendanceRecord> records, DateTime day) {
  final map = <String, int>{};
  for (final r in records) {
    if (r.date == null) continue;
    if (dateOnly(r.date!.toLocal()) != dateOnly(day)) continue;
    final trade = r.trade.trim().isEmpty ? 'Unspecified' : r.trade.trim();
    final count = r.workerCount > 0 ? r.workerCount : 1;
    map[trade] = (map[trade] ?? 0) + count;
  }
  return map;
}

DateTime? latestReportDate(Iterable<DailyReportRecord> reports) {
  DateTime? latest;
  for (final r in reports) {
    // A draft has not been filed.
    if (normalizeStatus(r.status) == 'draft') continue;
    final d = r.reportDate;
    if (d != null && (latest == null || d.isAfter(latest))) latest = d;
  }
  return latest;
}

/// An active site is stale when it has no daily report in the last 2 days or more.
bool isReportMissing(SiteItem site, DateTime today) {
  if (normalizeStatus(site.status) != 'active') return false;
  final last = site.lastReportDate;
  if (last == null) return true;
  return dateOnly(today).difference(dateOnly(last)).inDays >= 2;
}

int missingReportCount(Iterable<SiteItem> sites, DateTime today) =>
    sites.where((s) => isReportMissing(s, today)).length;

// ---------------------------------------------------------------------------
// Issues, activities and progress
// ---------------------------------------------------------------------------

bool isOpenIssue(IssueRecord issue) =>
    !_isIn(issue.status, StatusSets.closedIssue);

bool isOpenRfi(RfiRecord rfi) => normalizeStatus(rfi.status) == 'open';

int completedActivityCount(Iterable<ActivityRecord> activities) => activities
    .where((a) => const {'completed', 'done'}.contains(normalizeStatus(a.status)))
    .length;

int inProgressActivityCount(Iterable<ActivityRecord> activities) =>
    countByStatus(activities.map((a) => a.status), 'in progress');

/// Latest reported percentage for one activity, or null if never reported.
double? latestProgressFor(
  String activityId,
  Iterable<ProgressUpdate> updates,
) {
  ProgressUpdate? latest;
  for (final u in updates) {
    if (u.activityId != activityId || u.percentComplete == null) continue;
    final at = u.reportedAt ?? DateTime.utc(1970);
    if (latest == null || at.isAfter(latest.reportedAt ?? DateTime.utc(1970))) {
      latest = u;
    }
  }
  return latest?.percentComplete;
}

// ---------------------------------------------------------------------------
// Budgets
// ---------------------------------------------------------------------------

/// Sum of the lines in each Project's highest budget version.
double? sanctionedBudget(Iterable<BudgetRecord> budgets, String projectId) {
  final lines = budgets.where((b) => b.projectId == projectId).toList();
  if (lines.isEmpty) return null;
  final latest =
      lines.map((b) => b.version).reduce((a, b) => a > b ? a : b);
  return _sum<BudgetRecord>(
    lines.where((b) => b.version == latest),
    (b) => b.amount,
  );
}

// ---------------------------------------------------------------------------
// Audit log
// ---------------------------------------------------------------------------

/// Calendar-day filter in the viewer's local time zone.
/// [filter] is one of `All Time`, `Today`, `Last 7 Days`, `Last 30 Days`.
bool matchesDateFilter(DateTime? timestamp, String filter, DateTime now) {
  if (filter == 'All Time') return true;
  if (timestamp == null) return false;
  final days = switch (filter) {
    'Today' => 1,
    'Last 7 Days' => 7,
    'Last 30 Days' => 30,
    _ => 0,
  };
  if (days == 0) return true;
  final age = dateOnly(now.toLocal())
      .difference(dateOnly(timestamp.toLocal()))
      .inDays;
  return age >= 0 && age < days;
}
