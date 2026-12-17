import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/models/overview_records.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/overview_widgets.dart';
import '../../shared/components/permission_gate.dart';
import 'daily_report_screen.dart';

/// Module 4 — Construction Site Console & Field Logging Hub
///
/// Features the 12 comprehensive sections:
/// 1. Header Banner (Site Name, Status Badge, Monospace Site ID & Date)
/// 2. ⚡ Site Quick Capture (Tap-First):
///    - 👷‍♂️ Record Headcount
///    - 🏗️ Progress Update
///    - 📦 Material Transaction
///    - 💵 Field Expense
///    - 🚨 Safety & Issue
///    - 📋 Field Inspection
///    - 📖 Daily Site Diary
/// 3. KPI Metrics Grid (Workforce, Man-days, Labour Cost, Tasks, Issues, RFIs, Decisions)
/// 4. Planned vs Actual Progress (No activities tracked)
/// 5. Open Issues (No open issues)
/// 6. Material Shortage Alerts (9 tracked line items with Current/Threshold)
/// 7. Requests for Information (RFIs)
/// 8. Decision & Evidence Ledger
/// 9. Proof photos (Filter chips: All, Delivery, Defect, Safety, Work done)
/// 10. 💵 Site Expenses & Petty Cash Ledger (Empty ledger state)
/// 11. 📖 Daily Site Diary (Synthesis & Generation)
/// 12. 📦 Material Master Catalog (Interactive creation & 9 detailed catalog items)
class SiteUpdateScreen extends StatefulWidget {
  final SiteItem? site;
  const SiteUpdateScreen({super.key, this.site});

  @override
  State<SiteUpdateScreen> createState() => _SiteUpdateScreenState();
}

class _SiteUpdateScreenState extends State<SiteUpdateScreen> {
  String _selectedPhotoFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Field console needs fresh attendance/issues/photos — bypass 5‑min cache.
      context.read<AppState>().fetchLiveData(silent: true, force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final site = widget.site ??
        (state.sites.isNotEmpty
            ? state.sites.first
            : SiteItem(
                id: '',
                name: 'No Site Selected',
                projectId: '',
                projectName: 'No Zone',
                location: 'Not specified',
                supervisor: '',
                progress: 0.0,
                activeWorkers: 0,
                status: 'inactive',
                gpsCoordinates: '',
                lastUpdated: 'No reports',
              ));

    final siteAttendance = state.attendance.where((a) => a.siteId == site.id).toList();
    final today = DateTime.now();
    final attendance = metrics.AttendanceSummary.from(siteAttendance);
    final activities = state.activities.where((a) => a.siteId == site.id).toList();
    final issues = state.openIssues.where((i) => i.siteId == site.id).toList();
    final rfis = state.rfis.where((r) => r.siteId == site.id).toList();
    final photos = state.sitePhotos.where((p) => p.siteId == site.id).toList();
    final shownPhotos = photos
        .where((p) =>
            _selectedPhotoFilter == 'All' ||
            metrics.normalizeStatus(p.category) == metrics.normalizeStatus(_selectedPhotoFilter))
        .toList();
    final expenses = state.siteExpenses.where((e) => e.siteId == site.id).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              site.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              [
                'Site Console',
                if (state.organizationName.trim().isNotEmpty &&
                    state.organizationName != 'No organization')
                  state.organizationName,
                if (site.projectName.trim().isNotEmpty) site.projectName,
              ].join(' • '),
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.assessment_outlined, size: 16, color: Color(0xFF075B43)),
            label: const Text(
              'Daily Report',
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF075B43), fontSize: 12),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DailyReportScreen(siteId: site.id.isEmpty ? null : site.id)),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(sources: {
              DataSource.attendance,
              DataSource.activities,
              DataSource.progress,
              DataSource.issues,
              DataSource.inspections,
              DataSource.rfis,
              DataSource.siteExpenses,
              DataSource.sitePhotos,
              DataSource.materials,
              DataSource.dailyReports,
            }),
            // ==========================================
            // 1. HEADER BANNER
            // ==========================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF6EE7B7), width: 1.3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          site.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFA7F3D0), width: 1.2),
                        ),
                        child: Text(
                          site.status,
                          style: const TextStyle(
                            color: Color(0xFF059669),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (state.organizationName.trim().isNotEmpty &&
                          state.organizationName != 'No organization')
                        'Org: ${state.organizationName}',
                      if (site.projectName.trim().isNotEmpty) 'Zone: ${site.projectName}',
                      'Site ID: ${site.id}',
                      'Date: ${formatDate(today)}',
                    ].join('  |  '),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontFamily: 'monospace',
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // ==========================================
            // 2. ⚡ SITE QUICK CAPTURE (TAP-FIRST)
            // ==========================================
            const Text(
              '⚡ Site Quick Capture (Tap-First)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 4),
            const Text(
              'One-click field logging for headcount, progress, materials, expenses, issues, inspections, and diary.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PermissionGate(
                  permission: AppPermission.labourAttendanceMark,
                  child: _buildQuickCapturePill(
                    '👷‍♂️ Record Headcount',
                    () => _openHeadcountModal(site, state),
                  ),
                ),
                PermissionGate(
                  permission: AppPermission.executionProgressUpdate,
                  child: _buildQuickCapturePill(
                    '🏗️ Progress Update',
                    () => _openProgressModal(site, state),
                  ),
                ),
                PermissionGate(
                  permission: AppPermission.executionView,
                  child: _buildQuickCapturePill(
                    '📦 Material Transaction',
                    () => _openMaterialModal(site, state),
                  ),
                ),
                PermissionGate(
                  permission: AppPermission.executionView,
                  child: _buildQuickCapturePill(
                    '💵 Field Expense',
                    () => _openExpenseModal(site, state),
                  ),
                ),
                PermissionGate(
                  permission: AppPermission.safetyIncidentCreate,
                  child: _buildQuickCapturePill(
                    '🚨 Safety & Issue',
                    () => _openSafetyModal(site, state),
                  ),
                ),
                if (state.hasPermission(AppPermission.qaqcInspectionCreate) ||
                    state.hasPermission(AppPermission.safetyInspectionCreate))
                  _buildQuickCapturePill(
                    '📋 Field Inspection',
                    () => _openInspectionModal(site, state),
                  ),
                PermissionGate(
                  permission: AppPermission.executionDailyReportCreate,
                  child: _buildQuickCapturePill(
                    '📖 Daily Site Diary',
                    () => _openDailyReportModal(site, state),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ==========================================
            // 3. KPI METRICS GRID (7 METRICS)
            // ==========================================
            Row(
              children: [
                _buildKpiTile('Workforce (Today)', state.display(DataSource.attendance, metrics.presentOnDay(siteAttendance, today))),
                const SizedBox(width: 8),
                _buildKpiTile('Man-days', state.display(DataSource.attendance, attendance.manDays)),
                const SizedBox(width: 8),
                _buildKpiTile(
                  'Expenses (Approved)',
                  state.has(DataSource.siteExpenses)
                      ? formatInr(metrics.CommitmentSummary.from(
                          expenses: expenses,
                          purchaseOrders: const [],
                          claims: const [],
                          subcontractorInvoices: const [],
                          wagePayables: const [],
                        ).approvedSiteExpenses)
                      : '—',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildKpiTile('Tasks Completed', state.display(DataSource.activities, '${metrics.completedActivityCount(activities)} / ${activities.length}')),
                const SizedBox(width: 8),
                _buildKpiTile('Active Issues', state.display(DataSource.issues, issues.length)),
                const SizedBox(width: 8),
                _buildKpiTile('Open RFIs', state.display(DataSource.rfis, rfis.where(metrics.isOpenRfi).length)),
              ],
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Planned vs Actual Progress'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.activities,
              emptyText: 'No activities tracked for this site.',
              rows: activities.map((a) {
                final progress = metrics.latestProgressFor(a.id, state.progressUpdates);
                return OverviewRow(
                  a.name,
                  subtitle: [
                    titleCaseStatus(a.status),
                    if (a.plannedQuantity != null) 'Planned ${a.plannedQuantity} ${a.unit}'.trim(),
                  ].join(' • '),
                  trailing: progress == null ? 'Not reported' : '${progress.round()}%',
                );
              }).toList(),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Today\'s Headcount'),
            const SizedBox(height: 8),
            Builder(builder: (_) {
              final byTrade = metrics.headcountByTrade(siteAttendance, today);
              final totalToday = metrics.presentOnDay(siteAttendance, today);
              final sortedAttendance = List<AttendanceRecord>.from(siteAttendance)
                ..sort((a, b) {
                  final ad = a.createdAt ?? a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final bd = b.createdAt ?? b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return bd.compareTo(ad);
                });
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total workers today: ${state.display(DataSource.attendance, totalToday)}'
                    '${byTrade.isEmpty ? '' : ' • ${byTrade.entries.map((e) => '${e.key}: ${e.value}').join(', ')}'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  OverviewRecordList(
                    source: DataSource.attendance,
                    emptyText: 'No headcount recorded for this site yet.',
                    maxRows: 20,
                    rows: sortedAttendance
                        .map(
                          (a) => OverviewRow(
                            a.trade.isEmpty ? 'Headcount' : a.trade,
                            subtitle: [
                              if (a.contractor.isNotEmpty) a.contractor,
                              if (a.shift.isNotEmpty) a.shift,
                              formatDate(a.date, ''),
                            ].where((s) => s.trim().isNotEmpty).join(' • '),
                            trailing: a.workerCount > 0 ? '${a.workerCount}' : titleCaseStatus(a.status),
                          ),
                        )
                        .toList(),
                  ),
                ],
              );
            }),

            const SizedBox(height: 20),
            _buildSectionHeader('Open Issues'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.issues,
              emptyText: 'No open issues.',
              rows: () {
                final sorted = List<IssueRecord>.from(issues)
                  ..sort((a, b) {
                    int statusRank(IssueRecord i) {
                      final s = i.status.trim().toLowerCase();
                      if (s == 'open' || s.isEmpty) return 0;
                      if (s.contains('progress')) return 1;
                      return 2;
                    }
                    final c = statusRank(a).compareTo(statusRank(b));
                    if (c != 0) return c;
                    final ad = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                    final bd = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                    return bd.compareTo(ad);
                  });
                return sorted
                    .map(
                      (i) => OverviewRow(
                        i.title,
                        subtitle: [
                          if (i.location.isNotEmpty) i.location,
                          i.description,
                        ].where((s) => s.trim().isNotEmpty).join(' • '),
                        trailing: titleCaseStatus(i.status.isEmpty ? i.severity : i.status),
                      ),
                    )
                    .toList();
              }(),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Field Inspections'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.inspections,
              emptyText: 'No field inspections recorded.',
              maxRows: 20,
              rows: () {
                final siteInspections = state.inspections
                    .where(
                      (i) =>
                          i.siteId == site.id ||
                          (i.siteId.isEmpty &&
                              site.projectId.isNotEmpty &&
                              i.projectId == site.projectId),
                    )
                    .toList()
                  ..sort((a, b) {
                    final ad = a.inspectedAt ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                    final bd = b.inspectedAt ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                    return bd.compareTo(ad);
                  });
                return siteInspections
                    .map(
                      (i) => OverviewRow(
                        i.category.isEmpty ? 'Inspection' : titleCaseStatus(i.category),
                        subtitle: [
                          if (i.area.isNotEmpty) i.area,
                          if (i.inspector.isNotEmpty) i.inspector,
                          i.observations,
                        ].where((s) => s.trim().isNotEmpty).join(' • '),
                        trailing: titleCaseStatus(i.result),
                      ),
                    )
                    .toList();
              }(),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Requests for Information (RFIs)'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.rfis,
              emptyText: 'No RFIs recorded.',
              rows: rfis.map((r) => OverviewRow(r.subject, trailing: titleCaseStatus(r.status))).toList(),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Proof photos'),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Delivery', 'Defect', 'Safety', 'Work done'].map((filter) {
                  final isSel = _selectedPhotoFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                          color: isSel ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF075B43),
                      backgroundColor: Colors.white,
                      onSelected: (val) {
                        if (val) setState(() => _selectedPhotoFilter = filter);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.sitePhotos,
              emptyText: 'No photos yet.',
              rows: shownPhotos
                  .map((p) => OverviewRow(p.title.isEmpty ? 'Site photo' : p.title, subtitle: titleCaseStatus(p.category), trailing: formatDate(p.createdAt, '')))
                  .toList(),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Site Expenses & Petty Cash Ledger'),
            const SizedBox(height: 8),
            Builder(builder: (_) {
              final now = DateTime.now();
              final dayTotal = expenses
                  .where((e) {
                    final d = e.expenseDate ?? e.createdAt;
                    return d != null &&
                        d.year == now.year &&
                        d.month == now.month &&
                        d.day == now.day;
                  })
                  .fold<double>(0, (s, e) => s + e.amount);
              final monthTotal = expenses
                  .where((e) {
                    final d = e.expenseDate ?? e.createdAt;
                    return d != null && d.year == now.year && d.month == now.month;
                  })
                  .fold<double>(0, (s, e) => s + e.amount);
              final byCategory = <String, double>{};
              for (final e in expenses) {
                final key = e.category.trim().isEmpty ? 'misc' : e.category.trim();
                byCategory[key] = (byCategory[key] ?? 0) + e.amount;
              }
              final sorted = List<SiteExpense>.from(expenses)
                ..sort((a, b) {
                  final ad = a.expenseDate ?? a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final bd = b.expenseDate ?? b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return bd.compareTo(ad);
                });
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today ${formatInr(dayTotal)} • Month ${formatInr(monthTotal)}'
                    '${byCategory.isEmpty ? '' : ' • ${byCategory.entries.map((e) => '${titleCaseStatus(e.key)} ${formatInr(e.value)}').join(', ')}'}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  OverviewRecordList(
                    source: DataSource.siteExpenses,
                    emptyText: 'No site expenses logged.',
                    maxRows: 30,
                    rows: sorted
                        .map(
                          (e) {
                            final status = e.status.trim().toLowerCase();
                            final canReview = status == 'pending' ||
                                status == 'submitted' ||
                                status.isEmpty;
                            final canSettle = status == 'approved';
                            return OverviewRow(
                              e.description.isEmpty
                                  ? titleCaseStatus(e.category.isEmpty ? 'expense' : e.category)
                                  : e.description,
                              subtitle: [
                                titleCaseStatus(e.status.isEmpty ? e.category : e.status),
                                if (e.paymentMode.isNotEmpty) e.paymentMode,
                                if (e.paidTo.isNotEmpty) 'Paid to ${e.paidTo}',
                                formatDate(e.expenseDate ?? e.createdAt, ''),
                                if (canReview) 'Tap to approve/reject',
                                if (canSettle) 'Tap to settle',
                              ].where((s) => s.trim().isNotEmpty).join(' • '),
                              trailing: formatInr(e.amount),
                              onTap: (canReview || canSettle)
                                  ? () => _openExpenseActionSheet(site, state, e)
                                  : null,
                            );
                          },
                        )
                        .toList(),
                  ),
                ],
              );
            }),

            const SizedBox(height: 20),
            _buildSectionHeader('Daily Site Diary'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.dailyReports,
              emptyText: 'No daily diary entries yet.',
              maxRows: 15,
              rows: () {
                final reports = state.dailyReports.where((r) => r.siteId == site.id).toList()
                  ..sort((a, b) {
                    final ad = a.reportDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                    final bd = b.reportDate ?? DateTime.fromMillisecondsSinceEpoch(0);
                    return bd.compareTo(ad);
                  });
                return reports
                    .map(
                      (r) => OverviewRow(
                        formatDate(r.reportDate, 'Diary entry'),
                        subtitle: [
                          titleCaseStatus(r.status),
                          if (r.summary.isNotEmpty) r.summary,
                        ].where((s) => s.trim().isNotEmpty).join(' • '),
                        trailing: r.workforceCount == null ? '' : '${r.workforceCount} workers',
                      ),
                    )
                    .toList();
              }(),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.auto_stories_rounded, size: 16),
                label: const Text('View daily reports'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DailyReportScreen(siteId: site.id.isEmpty ? null : site.id),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),
            _buildSectionHeader('Material Master Catalog'),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.materials,
              emptyText: 'No materials in the catalogue.',
              maxRows: 50,
              rows: state.materials
                  .map(
                    (m) => OverviewRow(
                      m.name,
                      subtitle: 'Stock = Received + Returned − Issued − Wasted',
                      trailing: [
                        if (m.quantity.trim().isNotEmpty) m.quantity.trim(),
                        if (m.unit.trim().isNotEmpty) m.unit.trim(),
                      ].join(' ').trim(),
                    ),
                  )
                  .toList(),
            ),

            const SizedBox(height: 30),
          ],
        ),
        ),
      ),
    );
  }

  // ==========================================
  // HELPER COMPONENTS
  // ==========================================

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
    );
  }

  Widget _buildQuickCapturePill(String title, VoidCallback onTap) {
    return ActionChip(
      backgroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      label: Text(
        title,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      onPressed: onTap,
    );
  }

  Widget _buildKpiTile(String title, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              val,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // QUICK CAPTURE MODALS
  // ==========================================

  void _openHeadcountModal(SiteItem site, AppState state) {
    const tradeOptions = [
      'Mason',
      'Carpenter',
      'Helper',
      'Masonry',
      'Concrete',
      'Steel Fixer',
      'Formwork',
      'Carpentry',
      'Electrical',
      'Plumbing',
    ];
    const shiftOptions = ['Day', 'Night', 'General'];
    String? selectedTrade = tradeOptions.first;
    String selectedShift = shiftOptions.first;
    String selectedStatus = 'present';
    final countCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '8');
    final leadCtrl = TextEditingController();
    final contractorCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    bool isSubmitting = false;
    String? formError;
    const statusOptions = <(String value, String label)>[
      ('present', 'Present'),
      ('absent', 'Absent'),
      ('half_day', 'Half day'),
      ('leave', 'Leave'),
    ];

    String isoDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => PopScope(
          canPop: !isSubmitting,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 18,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '👷‍♂️ Record Headcount (Attendance)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    Text(
                      'Site: ${site.name}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    if (formError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          formError!,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // 1. Trade / Crew
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedTrade,
                      decoration: InputDecoration(
                        labelText: 'Trade / Crew *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: tradeOptions
                          .map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: isSubmitting ? null : (v) => setModalState(() => selectedTrade = v),
                    ),
                    const SizedBox(height: 12),
                    // 2. Attendance status
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedStatus,
                      decoration: InputDecoration(
                        labelText: 'Attendance Status *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: statusOptions
                          .map(
                            (o) => DropdownMenuItem(
                              value: o.$1,
                              child: Text(o.$2, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) => setModalState(() => selectedStatus = v ?? 'present'),
                    ),
                    const SizedBox(height: 12),
                    // 3. Worker Count
                    TextField(
                      controller: countCtrl,
                      enabled: !isSubmitting,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Worker Count *',
                        hintText: 'e.g. 12',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 4. Hours
                    TextField(
                      controller: hoursCtrl,
                      enabled: !isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Hours *',
                        hintText: 'e.g. 8 or 8.5',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 4. Date
                    InkWell(
                      onTap: isSubmitting
                          ? null
                          : () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now().add(const Duration(days: 7)),
                              );
                              if (picked != null) {
                                setModalState(() => selectedDate = picked);
                              }
                            },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Date *',
                          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(isoDate(selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contractorCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Contractor / Company *',
                        hintText: 'e.g. ABC Labour Contractors',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedShift,
                      decoration: InputDecoration(
                        labelText: 'Shift *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: shiftOptions
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) => setModalState(() => selectedShift = v ?? shiftOptions.first),
                    ),
                    const SizedBox(height: 12),
                    // 5. Worker / Lead Name (Optional)
                    TextField(
                      controller: leadCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Worker / Lead Name (Optional)',
                        hintText: 'e.g. Ramesh (Masonry Lead)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: remarksCtrl,
                      enabled: !isSubmitting,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Remarks (Optional)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textPrimary,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF075B43),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (site.id.isEmpty) {
                                      setModalState(() => formError = 'Select an active site first.');
                                      return;
                                    }
                                    if (selectedTrade == null || !tradeOptions.contains(selectedTrade)) {
                                      setModalState(() => formError = 'Select a valid Trade / Crew.');
                                      return;
                                    }
                                    final contractor = contractorCtrl.text.trim();
                                    if (contractor.isEmpty) {
                                      setModalState(() => formError = 'Enter contractor or company name.');
                                      return;
                                    }
                                    final rawCount = countCtrl.text.trim();
                                    final workerCount = int.tryParse(rawCount);
                                    if (rawCount.isEmpty || workerCount == null || workerCount < 0) {
                                      setModalState(() => formError = 'Worker Count must be a whole number of 0 or more.');
                                      return;
                                    }
                                    final rawHours = hoursCtrl.text.trim();
                                    final hours = double.tryParse(rawHours);
                                    if (rawHours.isEmpty || hours == null || hours <= 0 || hours > 24) {
                                      setModalState(() => formError = 'Hours must be between 0.1 and 24.');
                                      return;
                                    }

                                    final dateStr = isoDate(selectedDate);
                                    final duplicate = state.attendance.any((a) {
                                      if (a.siteId != site.id) return false;
                                      if (a.trade.trim().toLowerCase() != selectedTrade!.trim().toLowerCase()) {
                                        return false;
                                      }
                                      if (a.contractor.trim().toLowerCase() != contractor.toLowerCase()) {
                                        return false;
                                      }
                                      if (a.date == null) return false;
                                      final d = a.date!.toLocal();
                                      return d.year == selectedDate.year &&
                                          d.month == selectedDate.month &&
                                          d.day == selectedDate.day;
                                    });
                                    if (duplicate) {
                                      setModalState(
                                        () => formError =
                                            'A headcount for this date, trade and contractor already exists. Edit the existing entry instead.',
                                      );
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                      formError = null;
                                    });

                                    final ok = await ApiService().recordSiteHeadcount(
                                      site.id,
                                      projectId: site.projectId,
                                      trade: selectedTrade!,
                                      workerCount: workerCount,
                                      hours: hours,
                                      date: dateStr,
                                      status: selectedStatus,
                                      workerName: leadCtrl.text.trim(),
                                      contractor: contractor,
                                      shift: selectedShift,
                                      remarks: remarksCtrl.text.trim(),
                                    );
                                    if (!mounted) return;
                                    if (ok) {
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: const Color(0xFF075B43),
                                          content: Text('Recorded $workerCount $selectedTrade workers ($hours hrs).'),
                                        ),
                                      );
                                      await state.fetchLiveData(force: true);
                                    } else {
                                      if (ctx.mounted) {
                                        setModalState(() {
                                          isSubmitting = false;
                                          formError = ApiService().lastMutationError ??
                                              'Could not save attendance. Please try again.';
                                        });
                                      }
                                    }
                                  },
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Record Headcount', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openProgressModal(SiteItem site, AppState state) {
    final siteActivities = state.activities
        .where(
          (a) =>
              a.siteId == site.id ||
              (a.siteId.isEmpty && site.projectId.isNotEmpty && a.projectId == site.projectId),
        )
        .toList();
    String? selectedActivityId = siteActivities.isNotEmpty ? siteActivities.first.id : null;
    final qtyCtrl = TextEditingController();
    final percentCtrl = TextEditingController();
    final remarksCtrl = TextEditingController();
    bool isSubmitting = false;
    String? formError;
    final isLoadingActivities =
        siteActivities.isEmpty && !state.has(DataSource.activities) && state.isFetchingLive;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final selectedActivity = siteActivities.where((a) => a.id == selectedActivityId).firstOrNull;
          final unitLabel = selectedActivity?.unit.trim() ?? '';
          return PopScope(
            canPop: !isSubmitting,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  top: 18,
                  left: 20,
                  right: 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '🏗️ Record Progress Update',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      Text(
                        'Site: ${site.name}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      if (formError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // 1. Select Activity
                      if (isLoadingActivities) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Loading site activities...',
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ] else if (siteActivities.isEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            'No activities available for this site. Sync or configure site activities before recording progress.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF92400E), fontWeight: FontWeight.w500),
                          ),
                        ),
                      ] else ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: selectedActivityId,
                          decoration: InputDecoration(
                            labelText: 'Select Activity *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: siteActivities
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(
                                    a.unit.trim().isNotEmpty ? '${a.name} (${a.unit.trim()})' : a.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (v) => setModalState(() {
                                    selectedActivityId = v;
                                    formError = null;
                                  }),
                        ),
                      ],
                      const SizedBox(height: 12),
                      // 2. Executed Quantity
                      TextField(
                        controller: qtyCtrl,
                        enabled: !isSubmitting && siteActivities.isNotEmpty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: InputDecoration(
                          labelText: 'Executed Quantity *',
                          hintText: 'e.g. 25.5',
                          suffixText: unitLabel.isNotEmpty ? unitLabel : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: percentCtrl,
                        enabled: !isSubmitting && siteActivities.isNotEmpty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: InputDecoration(
                          labelText: 'Percent Complete (0–100) *',
                          hintText: 'e.g. 45',
                          suffixText: '%',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // 3. Field Note / Observations (Optional)
                      TextField(
                        controller: remarksCtrl,
                        enabled: !isSubmitting,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: 'Field Note / Observations (Optional)',
                          hintText: 'Any site observations, quality checks, or blockers',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF075B43),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: (isSubmitting || siteActivities.isEmpty)
                                  ? null
                                  : () async {
                                      if (site.id.isEmpty) {
                                        setModalState(() => formError = 'Select an active site first.');
                                        return;
                                      }
                                      if (selectedActivity == null) {
                                        setModalState(() => formError = 'Please select an activity.');
                                        return;
                                      }
                                      final rawQty = qtyCtrl.text.trim();
                                      final qty = double.tryParse(rawQty);
                                      if (rawQty.isEmpty || qty == null || qty <= 0) {
                                        setModalState(
                                          () => formError = 'Enter a valid positive executed quantity (> 0).',
                                        );
                                        return;
                                      }
                                      final rawPct = percentCtrl.text.trim();
                                      final pct = double.tryParse(rawPct);
                                      if (rawPct.isEmpty || pct == null || pct < 0 || pct > 100) {
                                        setModalState(
                                          () => formError = 'Percent complete must be between 0 and 100.',
                                        );
                                        return;
                                      }
                                      final prior = metrics.latestProgressFor(
                                        selectedActivity.id,
                                        state.progressUpdates,
                                      );
                                      if (prior != null && pct < prior) {
                                        setModalState(
                                          () => formError =
                                              'Percent complete cannot go below previous cumulative progress (${prior.round()}%).',
                                        );
                                        return;
                                      }
                                      setModalState(() {
                                        isSubmitting = true;
                                        formError = null;
                                      });
                                      final ok = await ApiService().recordSiteProgress(
                                        site.id,
                                        activityId: selectedActivity.id,
                                        activityName: selectedActivity.name,
                                        quantity: qty,
                                        progressPercent: pct,
                                        unit: unitLabel,
                                        remarks: remarksCtrl.text.trim(),
                                        projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                      );
                                      if (!mounted) return;
                                      if (ok) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF075B43),
                                            content: Text(
                                              'Recorded $qty${unitLabel.isNotEmpty ? ' $unitLabel' : ''} for ${selectedActivity.name}.',
                                            ),
                                          ),
                                        );
                                        await state.fetchLiveData(force: true);
                                      } else {
                                        if (ctx.mounted) {
                                          setModalState(() {
                                            isSubmitting = false;
                                            formError = ApiService().lastMutationError ??
                                                'Could not record progress update. Please try again.';
                                          });
                                        }
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text(
                                      'Record Progress Update',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openMaterialModal(SiteItem site, AppState state) {
    final materials = state.materials;
    String? selectedMaterialId = materials.isNotEmpty ? materials.first.id : null;
    final qtyCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final searchCtrl = TextEditingController();
    String txType = 'receive';
    String searchQuery = '';
    PlatformFile? selectedAttachment;
    Uint8List? attachmentBytes;
    int attachmentSize = 0;
    double uploadProgress = 0;
    bool isUploading = false;
    bool isSubmitting = false;
    String? formError;

    const allowedExts = ['jpg', 'jpeg', 'png', 'webp', 'pdf'];
    const maxBytes = 25 * 1024 * 1024;

    String formatBytes(int bytes) {
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final isLoadingMaterials =
              materials.isEmpty && !state.has(DataSource.materials) && state.isFetchingLive;
          final materialsFailed =
              materials.isEmpty && state.failedSources.contains(DataSource.materials);
          final filteredMaterials = searchQuery.trim().isEmpty
              ? materials
              : materials.where((m) {
                  final q = searchQuery.trim().toLowerCase();
                  return m.name.toLowerCase().contains(q) ||
                      m.code.toLowerCase().contains(q) ||
                      m.category.toLowerCase().contains(q);
                }).toList();
          if (filteredMaterials.isNotEmpty &&
              !filteredMaterials.any((m) => m.id == selectedMaterialId)) {
            selectedMaterialId = filteredMaterials.first.id;
          }
          final selectedMaterial =
              materials.where((m) => m.id == selectedMaterialId).firstOrNull;
          final unitLabel = selectedMaterial?.unit.trim() ?? '';
          final availableStock =
              selectedMaterial != null ? double.tryParse(selectedMaterial.quantity.trim()) : null;
          final ext = selectedAttachment?.extension?.toLowerCase() ?? '';
          final isImage = const ['jpg', 'jpeg', 'png', 'webp'].contains(ext);

          Future<void> pickAttachment({required bool imageOnly}) async {
            if (isSubmitting) return;
            try {
              final files = await FilePicker.pickFiles(
                type: imageOnly ? FileType.image : FileType.custom,
                allowedExtensions: imageOnly ? null : allowedExts,
              );
              if (files.isEmpty) return;
              final file = files.first;
              final fileExt = (file.extension ?? '').toLowerCase();
              if (!allowedExts.contains(fileExt)) {
                setModalState(() {
                  formError =
                      'Unsupported file format (.$fileExt). Select JPG, PNG, WEBP, or PDF.';
                });
                return;
              }
              final size = await file.length() ?? file.lengthSync() ?? 0;
              if (size > maxBytes) {
                setModalState(() {
                  formError = 'Attachment exceeds 25 MB limit (${formatBytes(size)}).';
                });
                return;
              }
              final bytes = await file.readAsBytes();
              if (bytes.isEmpty) {
                setModalState(() {
                  formError = 'Could not read selected file bytes. Please choose another file.';
                });
                return;
              }
              setModalState(() {
                selectedAttachment = file;
                attachmentBytes = bytes;
                attachmentSize = bytes.length;
                formError = null;
              });
            } catch (e) {
              setModalState(() {
                formError = 'Could not select attachment: $e';
              });
            }
          }

          return PopScope(
            canPop: !isSubmitting,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  top: 18,
                  left: 20,
                  right: 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '📦 Record Material Transaction',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      Text(
                        'Site: ${site.name}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 14),
                      if (formError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // 1. Photo of Delivered Material / Delivery Note (Required)
                      const Text(
                        'Photo of delivered material / delivery note (optional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selectedAttachment != null
                                ? const Color(0xFF075B43)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: selectedAttachment == null
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Attach a delivery photo or signed delivery note (JPG, PNG, WEBP, PDF).',
                                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: isSubmitting
                                            ? null
                                            : () => pickAttachment(imageOnly: true),
                                        icon: const Icon(Icons.photo_camera_outlined, size: 17),
                                        label: const Text('Photo / Camera'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: isSubmitting
                                            ? null
                                            : () => pickAttachment(imageOnly: false),
                                        icon: const Icon(Icons.upload_file_outlined, size: 17),
                                        label: const Text('Gallery / File'),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (isImage && attachmentBytes != null)
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.memory(
                                            attachmentBytes!,
                                            width: 52,
                                            height: 52,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      else
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE2E8F0),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Icon(
                                            Icons.description_outlined,
                                            color: Color(0xFF075B43),
                                          ),
                                        ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              selectedAttachment!.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              formatBytes(attachmentSize),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove attachment',
                                        icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                                        onPressed: isSubmitting
                                            ? null
                                            : () => setModalState(() {
                                                  selectedAttachment = null;
                                                  attachmentBytes = null;
                                                  attachmentSize = 0;
                                                  uploadProgress = 0;
                                                }),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextButton.icon(
                                    onPressed: isSubmitting
                                        ? null
                                        : () => pickAttachment(imageOnly: false),
                                    icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                                    label: const Text('Replace attachment'),
                                  ),
                                  if (isUploading) ...[
                                    const SizedBox(height: 6),
                                    LinearProgressIndicator(
                                      value: uploadProgress > 0 ? uploadProgress : null,
                                      backgroundColor: const Color(0xFFE2E8F0),
                                      color: const Color(0xFF075B43),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                      const SizedBox(height: 12),
                      // 2. Transaction Type
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: txType,
                        decoration: InputDecoration(
                          labelText: 'Transaction Type *',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'receive',
                            child: Text('RECEIVE (Delivery to site)', overflow: TextOverflow.ellipsis),
                          ),
                          DropdownMenuItem(
                            value: 'consume',
                            child: Text('CONSUME (Issued / used on site)', overflow: TextOverflow.ellipsis),
                          ),
                          DropdownMenuItem(
                            value: 'return',
                            child: Text('RETURN (Back to site stock)', overflow: TextOverflow.ellipsis),
                          ),
                          DropdownMenuItem(
                            value: 'adjust',
                            child: Text('ADJUST (Damaged / stock correction)', overflow: TextOverflow.ellipsis),
                          ),
                        ],
                        onChanged: isSubmitting
                            ? null
                            : (v) => setModalState(() {
                                  txType = v ?? 'receive';
                                  formError = null;
                                }),
                      ),
                      const SizedBox(height: 12),
                      // 3. Select Material
                      if (isLoadingMaterials) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Loading materials from inventory...',
                                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ] else if (materialsFailed) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Could not load materials from the backend.',
                                  style: TextStyle(fontSize: 12, color: Color(0xFFDC2626)),
                                ),
                              ),
                              TextButton(
                                onPressed: isSubmitting
                                    ? null
                                    : () => state.fetchLiveData(force: true),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ] else if (materials.isEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            'No materials found in the backend catalogue for this site.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ] else ...[
                        if (materials.length > 6) ...[
                          TextField(
                            controller: searchCtrl,
                            enabled: !isSubmitting,
                            decoration: InputDecoration(
                              hintText: 'Search material by name or code...',
                              prefixIcon: const Icon(Icons.search, size: 18),
                              isDense: true,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onChanged: (v) => setModalState(() => searchQuery = v),
                          ),
                          const SizedBox(height: 8),
                        ],
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: filteredMaterials.any((m) => m.id == selectedMaterialId)
                              ? selectedMaterialId
                              : null,
                          decoration: InputDecoration(
                            labelText: 'Select Material *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: filteredMaterials.map((m) {
                            final codePart = m.code.isNotEmpty ? ' [${m.code}]' : '';
                            final stockPart = m.quantity.isNotEmpty
                                ? ' — ${m.quantity}${m.unit.isNotEmpty ? ' ${m.unit}' : ''}'
                                : (m.unit.isNotEmpty ? ' (${m.unit})' : '');
                            return DropdownMenuItem(
                              value: m.id,
                              child: Text(
                                '${m.name}$codePart$stockPart',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isSubmitting
                              ? null
                              : (v) => setModalState(() {
                                    selectedMaterialId = v;
                                    formError = null;
                                  }),
                        ),
                      ],
                      if (selectedMaterial != null && txType == 'consume') ...[
                        const SizedBox(height: 4),
                        Text(
                          availableStock != null
                              ? 'Available stock: $availableStock ${unitLabel.isNotEmpty ? unitLabel : 'units'}'
                              : 'Current stock unknown from catalogue.',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 12),
                      // 4. Quantity
                      TextField(
                        controller: qtyCtrl,
                        enabled: !isSubmitting && materials.isNotEmpty,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                        decoration: InputDecoration(
                          labelText: 'Quantity *',
                          hintText: 'e.g. 50',
                          suffixText: unitLabel.isNotEmpty ? unitLabel : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // 5. PO / Delivery Note Reference
                      TextField(
                        controller: refCtrl,
                        enabled: !isSubmitting,
                        decoration: InputDecoration(
                          labelText: 'PO / Delivery Note Reference',
                          hintText: 'e.g. PO-99482 / DC-104',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF075B43),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: (isSubmitting || materials.isEmpty)
                                  ? null
                                  : () async {
                                      if (site.id.isEmpty) {
                                        setModalState(() => formError = 'Select an active site first.');
                                        return;
                                      }
                                      if (selectedMaterial == null || selectedMaterial.id.isEmpty) {
                                        setModalState(() => formError = 'Please select a valid material.');
                                        return;
                                      }
                                      final rawQty = qtyCtrl.text.trim();
                                      final qty = double.tryParse(rawQty);
                                      if (rawQty.isEmpty || qty == null || qty <= 0) {
                                        setModalState(
                                          () => formError = 'Enter a valid positive quantity (> 0).',
                                        );
                                        return;
                                      }
                                      if ((txType == 'consume' || txType == 'adjust') &&
                                          availableStock != null &&
                                          qty > availableStock) {
                                        setModalState(
                                          () => formError =
                                              'Cannot $txType $qty ${unitLabel.isNotEmpty ? unitLabel : 'units'}; only $availableStock available in stock.',
                                        );
                                        return;
                                      }
                                      if (txType == 'adjust' && refCtrl.text.trim().isEmpty) {
                                        setModalState(
                                          () => formError =
                                              'Enter a reason / reference for stock adjustment.',
                                        );
                                        return;
                                      }

                                      setModalState(() {
                                        isSubmitting = true;
                                        isUploading = selectedAttachment != null && attachmentBytes != null;
                                        uploadProgress = 0;
                                        formError = null;
                                      });

                                      String attachmentId = '';
                                      String attachmentUrl = '';
                                      if (selectedAttachment != null && attachmentBytes != null) {
                                        final uploaded = await ApiService().uploadSiteMaterialAttachment(
                                          site.id,
                                          fileName: selectedAttachment!.name,
                                          bytes: attachmentBytes!,
                                          projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                          onProgress: (p) {
                                            if (ctx.mounted) {
                                              setModalState(() => uploadProgress = p);
                                            }
                                          },
                                        );
                                        if (!mounted) return;
                                        if (uploaded == null) {
                                          if (ctx.mounted) {
                                            setModalState(() {
                                              isSubmitting = false;
                                              isUploading = false;
                                              formError = ApiService().lastMutationError ??
                                                  'Attachment upload failed. Please retry.';
                                            });
                                          }
                                          return;
                                        }
                                        attachmentId = uploaded.id;
                                        attachmentUrl = uploaded.url;
                                      }

                                      if (ctx.mounted) {
                                        setModalState(() => isUploading = false);
                                      }
                                      final ref = refCtrl.text.trim();
                                      final ok = await ApiService().recordSiteMaterialTransaction(
                                        site.id,
                                        materialId: selectedMaterial.id,
                                        materialName: selectedMaterial.name,
                                        quantity: qty,
                                        unit: unitLabel,
                                        transactionType: txType,
                                        reference: ref,
                                        reason: txType == 'adjust' ? ref : '',
                                        remarks: ref,
                                        attachmentId: attachmentId,
                                        attachmentUrl: attachmentUrl,
                                        projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                      );
                                      if (!mounted) return;
                                      if (ok) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF075B43),
                                            content: Text(
                                              'Recorded ${txType.toUpperCase()} of $qty${unitLabel.isNotEmpty ? ' $unitLabel' : ''} (${selectedMaterial.name}).',
                                            ),
                                          ),
                                        );
                                        await state.fetchLiveData(force: true);
                                      } else {
                                        if (ctx.mounted) {
                                          setModalState(() {
                                            isSubmitting = false;
                                            formError = ApiService().lastMutationError ??
                                                'Could not record material transaction. Please try again.';
                                          });
                                        }
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text(
                                      'Record Material Transaction',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openExpenseModal(SiteItem site, AppState state) {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final paidToCtrl = TextEditingController();
    String? category = 'fuel';
    String paymentMode = 'cash';
    final dateStr = DateTime.now().toIso8601String().split('T').first;
    bool isSubmitting = false;
    String? formError;

    // Must match backend validCategories: materials|transport|tools|fuel|miscellaneous
    const categories = <(String value, String label)>[
      ('fuel', 'Fuel (Diesel for equipment/generators)'),
      ('materials', 'Materials (Local immediate purchase)'),
      ('transport', 'Transport (Freight / haulage)'),
      ('tools', 'Tools & Consumables'),
      ('miscellaneous', 'Miscellaneous (Food, labour cash, other)'),
    ];
    const paymentModes = <(String value, String label)>[
      ('cash', 'Cash'),
      ('upi', 'UPI'),
      ('card', 'Card'),
      ('bank', 'Bank'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => PopScope(
          canPop: !isSubmitting,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 18,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '💵 Log Site Field Expense',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    Text(
                      'Site: ${site.name}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    if (formError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          formError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // 1. Category
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: category,
                      decoration: InputDecoration(
                        labelText: 'Category *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.$1,
                              child: Text(c.$2, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) => setModalState(() {
                                category = v;
                                formError = null;
                              }),
                    ),
                    const SizedBox(height: 12),
                    // 2. Description
                    TextField(
                      controller: descCtrl,
                      enabled: !isSubmitting,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Description *',
                        hintText: 'Enter expense description',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 3. Amount (₹)
                    TextField(
                      controller: amountCtrl,
                      enabled: !isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Amount (₹) *',
                        hintText: 'e.g. 1250.00',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: paymentMode,
                      decoration: InputDecoration(
                        labelText: 'Payment Mode *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: paymentModes
                          .map(
                            (p) => DropdownMenuItem(
                              value: p.$1,
                              child: Text(p.$2),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) => setModalState(() => paymentMode = v ?? 'cash'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: paidToCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Paid To *',
                        hintText: 'Person or vendor name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF475569),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF075B43),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (site.id.isEmpty) {
                                      setModalState(() => formError = 'Select an active site first.');
                                      return;
                                    }
                                    if (category == null || category!.trim().isEmpty) {
                                      setModalState(() => formError = 'Please select an expense category.');
                                      return;
                                    }
                                    final desc = descCtrl.text.trim();
                                    if (desc.isEmpty) {
                                      setModalState(() => formError = 'Enter an expense description.');
                                      return;
                                    }
                                    final rawAmt = amountCtrl.text.trim();
                                    final amount = double.tryParse(rawAmt);
                                    if (rawAmt.isEmpty || amount == null || amount <= 0) {
                                      setModalState(
                                        () => formError = 'Enter a valid positive amount in ₹ (> 0).',
                                      );
                                      return;
                                    }
                                    final paidTo = paidToCtrl.text.trim();
                                    if (paidTo.isEmpty) {
                                      setModalState(() => formError = 'Enter who was paid.');
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                      formError = null;
                                    });
                                    final ok = await ApiService().recordSiteExpense(
                                      site.id,
                                      category: category!,
                                      amount: amount,
                                      expenseDate: dateStr,
                                      description: desc,
                                      projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                      paymentMode: paymentMode,
                                      paidTo: paidTo,
                                    );
                                    if (!mounted) return;
                                    if (ok) {
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: const Color(0xFF075B43),
                                          content: Text('Logged field expense of ₹${amount.toStringAsFixed(2)}.'),
                                        ),
                                      );
                                      await state.fetchLiveData(force: true);
                                    } else {
                                      if (ctx.mounted) {
                                        setModalState(() {
                                          isSubmitting = false;
                                          formError = ApiService().lastMutationError ??
                                              'Could not log field expense. Please try again.';
                                        });
                                      }
                                    }
                                  },
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text(
                                    'Log Field Expense',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openExpenseActionSheet(
    SiteItem site,
    AppState state,
    SiteExpense expense,
  ) async {
    final status = expense.status.trim().toLowerCase();
    final canReview =
        status == 'pending' || status == 'submitted' || status.isEmpty;
    final canSettle = status == 'approved';
    if (!canReview && !canSettle) return;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                expense.description.isEmpty
                    ? titleCaseStatus(expense.category)
                    : expense.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text('${titleCaseStatus(expense.status)} • ${formatInr(expense.amount)}'),
            ),
            if (canReview) ...[
              ListTile(
                leading: const Icon(Icons.check_circle_outline, color: Color(0xFF15803D)),
                title: const Text('Approve expense'),
                onTap: () => Navigator.pop(ctx, 'approve'),
              ),
              ListTile(
                leading: const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626)),
                title: const Text('Reject expense'),
                onTap: () => Navigator.pop(ctx, 'reject'),
              ),
            ],
            if (canSettle)
              ListTile(
                leading: const Icon(Icons.payments_outlined, color: Color(0xFF075B43)),
                title: const Text('Mark as settled'),
                onTap: () => Navigator.pop(ctx, 'settle'),
              ),
            ListTile(
              leading: const Icon(Icons.close_rounded),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    final api = ApiService();
    final ok = switch (choice) {
      'approve' => await api.approveSiteExpense(site.id, expense.id, approve: true),
      'reject' => await api.approveSiteExpense(site.id, expense.id, approve: false),
      'settle' => await api.settleSiteExpense(site.id, expense.id),
      _ => false,
    };
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? const Color(0xFF075B43) : const Color(0xFFDC2626),
        content: Text(
          ok
              ? (choice == 'settle'
                  ? 'Expense settled.'
                  : choice == 'approve'
                      ? 'Expense approved.'
                      : 'Expense rejected.')
              : (api.lastMutationError ?? 'Could not update expense.'),
        ),
      ),
    );
    if (ok) await state.fetchLiveData(force: true);
  }

  void _openSafetyModal(SiteItem site, AppState state) {
    final titleCtrl = TextEditingController();
    final issueCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final peopleCtrl = TextEditingController();
    final actionCtrl = TextEditingController();
    String category = 'Hazard';
    String severity = 'medium';
    String status = 'open';
    DateTime occurredAt = DateTime.now();
    bool isSubmitting = false;
    String? formError;

    String isoDateTime(DateTime d) => d.toUtc().toIso8601String();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => PopScope(
          canPop: !isSubmitting,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 18,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '🚨 Safety & Issue Observation',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF0F172A)),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    Text('Site: ${site.name}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 12),
                    if (formError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          formError!,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: category,
                      decoration: InputDecoration(
                        labelText: 'Type *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Hazard', child: Text('Hazard')),
                        DropdownMenuItem(value: 'safety_incident', child: Text('Safety incident')),
                        DropdownMenuItem(value: 'near_miss', child: Text('Near miss')),
                        DropdownMenuItem(value: 'Injury', child: Text('Injury')),
                        DropdownMenuItem(value: 'PPE', child: Text('PPE observation')),
                        DropdownMenuItem(value: 'Property Damage', child: Text('Property damage')),
                        DropdownMenuItem(value: 'Environmental', child: Text('Environmental incident')),
                        DropdownMenuItem(value: 'Equipment', child: Text('Equipment incident')),
                        DropdownMenuItem(value: 'Unsafe Occurrence', child: Text('Unsafe occurrence')),
                        DropdownMenuItem(value: 'site_issue', child: Text('Site issue')),
                      ],
                      onChanged: isSubmitting ? null : (v) => setModalState(() => category = v ?? 'safety_incident'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: severity,
                      decoration: InputDecoration(
                        labelText: 'Severity *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Low')),
                        DropdownMenuItem(value: 'medium', child: Text('Medium')),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                        DropdownMenuItem(value: 'critical', child: Text('Critical')),
                      ],
                      onChanged: isSubmitting ? null : (v) => setModalState(() => severity = v ?? 'medium'),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: status,
                      decoration: InputDecoration(
                        labelText: 'Status *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'open', child: Text('Open')),
                        DropdownMenuItem(value: 'in_progress', child: Text('In progress')),
                        DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                      ],
                      onChanged: isSubmitting ? null : (v) => setModalState(() => status = v ?? 'open'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Issue Title *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: issueCtrl,
                      enabled: !isSubmitting,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Description *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locationCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Location on site *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: peopleCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'People involved (Optional)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: actionCtrl,
                      enabled: !isSubmitting,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Action taken (Optional)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (site.id.isEmpty) {
                                  setModalState(() => formError = 'Select an active site first.');
                                  return;
                                }
                                if (titleCtrl.text.trim().isEmpty || issueCtrl.text.trim().isEmpty) {
                                  setModalState(() => formError = 'Enter issue title and description.');
                                  return;
                                }
                                if (locationCtrl.text.trim().isEmpty) {
                                  setModalState(() => formError = 'Enter location on site.');
                                  return;
                                }
                                setModalState(() {
                                  isSubmitting = true;
                                  formError = null;
                                });
                                final ok = await ApiService().recordSiteIssue(
                                  site.id,
                                  category: category,
                                  title: titleCtrl.text.trim(),
                                  description: issueCtrl.text.trim(),
                                  severity: severity,
                                  status: status,
                                  location: locationCtrl.text.trim(),
                                  peopleInvolved: peopleCtrl.text.trim(),
                                  actionTaken: actionCtrl.text.trim(),
                                  occurredAt: isoDateTime(occurredAt),
                                );
                                if (!mounted) return;
                                if (ok) {
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      backgroundColor: Color(0xFF075B43),
                                      content: Text('Safety issue reported.'),
                                    ),
                                  );
                                  await state.fetchLiveData(force: true);
                                } else if (ctx.mounted) {
                                  setModalState(() {
                                    isSubmitting = false;
                                    formError = ApiService().lastMutationError ??
                                        'Could not report safety issue. Please try again.';
                                  });
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Report Safety Issue', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openInspectionModal(SiteItem site, AppState state) {
    final notesCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final inspectorCtrl = TextEditingController(
      text: (state.user?.fullName.trim().isNotEmpty == true)
          ? state.user!.fullName.trim()
          : '',
    );
    String? inspectionType =
        state.hasPermission(AppPermission.safetyInspectionCreate) &&
                !state.hasPermission(AppPermission.qaqcInspectionCreate)
            ? 'safety_walk'
            : 'foundation_check';
    String? result = 'passed';
    bool isSubmitting = false;
    String? formError;
    final checklist = <String, String>{
      'PPE compliance': 'pass',
      'Workmanship quality': 'pass',
      'Site housekeeping': 'na',
      'Safety barriers': 'pass',
    };

    const inspectionTypes = <(String value, String label)>[
      ('safety_walk', 'Safety Walk'),
      ('ppe_observation', 'PPE Observation'),
      ('toolbox_talk', 'Toolbox Talk'),
      ('foundation_check', 'Foundation Check'),
      ('rebar_inspection', 'Rebar Inspection'),
      ('concrete_slump_test', 'Concrete Slump Test'),
      ('waterproofing_inspection', 'Waterproofing Inspection'),
    ];

    const resultOptions = <(String value, String label, Color color)>[
      ('passed', 'PASSED (Compliant)', Color(0xFF15803D)),
      ('conditional', 'CONDITIONAL (Minor rectification required)', Color(0xFFB45309)),
      ('failed', 'FAILED (Work halted pending resolution)', Color(0xFFDC2626)),
    ];

    void syncResultFromChecklist(void Function(void Function()) setModalState) {
      final hasFail = checklist.values.any((v) => v == 'fail');
      if (hasFail && result == 'passed') {
        setModalState(() => result = 'failed');
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => PopScope(
          canPop: !isSubmitting,
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                top: 18,
                left: 20,
                right: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '📋 Record Field Inspection',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    Text(
                      'Site: ${site.name}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    if (formError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          formError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // 1. Inspection Type
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: inspectionType,
                      decoration: InputDecoration(
                        labelText: 'Inspection Type *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: inspectionTypes
                          .map(
                            (t) => DropdownMenuItem(
                              value: t.$1,
                              child: Text(t.$2, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) => setModalState(() {
                                inspectionType = v;
                                formError = null;
                              }),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: areaCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Area / Location *',
                        hintText: 'e.g. Block A — Level 2',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Checklist',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...checklist.entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: entry.value,
                          decoration: InputDecoration(
                            labelText: entry.key,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'pass', child: Text('Pass')),
                            DropdownMenuItem(value: 'fail', child: Text('Fail')),
                            DropdownMenuItem(value: 'na', child: Text('N/A')),
                          ],
                          onChanged: isSubmitting
                              ? null
                              : (v) => setModalState(() {
                                    checklist[entry.key] = v ?? 'na';
                                    formError = null;
                                    syncResultFromChecklist(setModalState);
                                  }),
                        ),
                      );
                    }),
                    const SizedBox(height: 4),
                    // 2. Result
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      key: ValueKey('inspection-result-$result'),
                      initialValue: result,
                      decoration: InputDecoration(
                        labelText: 'Result *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: resultOptions
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.$1,
                              child: Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: r.$3,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      r.$2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: r.$3,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: isSubmitting
                          ? null
                          : (v) {
                              final hasFail = checklist.values.any((x) => x == 'fail');
                              if (hasFail && v == 'passed') {
                                setModalState(
                                  () => formError =
                                      'Overall result cannot be Pass when any checklist item is Fail.',
                                );
                                return;
                              }
                              setModalState(() {
                                result = v;
                                formError = null;
                              });
                            },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: inspectorCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Inspector *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 3. Inspector Notes
                    TextField(
                      controller: notesCtrl,
                      enabled: !isSubmitting,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: 'Inspector Notes *',
                        hintText: 'Enter inspection observations, findings or corrective actions...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF475569),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF075B43),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    if (site.id.isEmpty) {
                                      setModalState(() => formError = 'Select an active site first.');
                                      return;
                                    }
                                    if (inspectionType == null || inspectionType!.trim().isEmpty) {
                                      setModalState(() => formError = 'Please select an inspection type.');
                                      return;
                                    }
                                    if (areaCtrl.text.trim().isEmpty) {
                                      setModalState(() => formError = 'Enter area or location.');
                                      return;
                                    }
                                    if (inspectorCtrl.text.trim().isEmpty) {
                                      setModalState(() => formError = 'Enter inspector name.');
                                      return;
                                    }
                                    if (result == null || result!.trim().isEmpty) {
                                      setModalState(() => formError = 'Please select an inspection result.');
                                      return;
                                    }
                                    final hasFail = checklist.values.any((v) => v == 'fail');
                                    if (hasFail && result == 'passed') {
                                      setModalState(
                                        () => formError =
                                            'Overall result cannot be Pass when any checklist item is Fail.',
                                      );
                                      return;
                                    }
                                    final notes = notesCtrl.text.trim();
                                    if (notes.isEmpty) {
                                      setModalState(() {
                                        if (result == 'conditional') {
                                          formError =
                                              'Enter inspector notes describing the required minor rectification.';
                                        } else if (result == 'failed') {
                                          formError =
                                              'Enter inspector notes explaining the failure and work stoppage reason.';
                                        } else {
                                          formError = 'Enter inspection observations or findings.';
                                        }
                                      });
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                      formError = null;
                                    });
                                    final ok = await ApiService().recordSiteInspection(
                                      site.id,
                                      category: inspectionType!,
                                      result: result!,
                                      observations: notes,
                                      correctiveAction:
                                          (result == 'conditional' || result == 'failed') ? notes : '',
                                      projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                      area: areaCtrl.text.trim(),
                                      inspector: inspectorCtrl.text.trim(),
                                      checklist: checklist.entries
                                          .map((e) => {'item': e.key, 'result': e.value})
                                          .toList(),
                                    );
                                    if (!mounted) return;
                                    if (ok) {
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: const Color(0xFF075B43),
                                          content: Text(
                                            'Recorded ${result!.toUpperCase()} field inspection.',
                                          ),
                                        ),
                                      );
                                      await state.fetchLiveData(force: true);
                                    } else {
                                      if (ctx.mounted) {
                                        setModalState(() {
                                          isSubmitting = false;
                                          formError = ApiService().lastMutationError ??
                                              'Could not record field inspection. Please try again.';
                                        });
                                      }
                                    }
                                  },
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text(
                                    'Record Inspection',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openDailyReportModal(SiteItem site, AppState state) {
    final nowLocal = DateTime.now();
    final todayStr =
        '${nowLocal.year.toString().padLeft(4, '0')}-${nowLocal.month.toString().padLeft(2, '0')}-${nowLocal.day.toString().padLeft(2, '0')}';
    bool isSubmitting = false;
    String? formError;

    bool isSameDay(DateTime? d) {
      if (d == null) return false;
      final local = d.toLocal();
      return local.year == nowLocal.year &&
          local.month == nowLocal.month &&
          local.day == nowLocal.day;
    }

    final existingToday = state.dailyReports.where((r) {
      if (r.siteId != site.id || !isSameDay(r.reportDate)) return false;
      final st = r.status.trim().toLowerCase();
      return const {'confirmed', 'committed', 'sealed', 'submitted', 'finalized', 'draft'}
          .contains(st);
    }).toList();
    if (existingToday.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DailyReportScreen(siteId: site.id.isEmpty ? null : site.id),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Today\'s diary already exists — opening it for review/edit.'),
        ),
      );
      return;
    }

    bool isMaterialAlert(MaterialItem m) {
      final st = m.status.trim().toLowerCase().replaceAll(' ', '_');
      if (const {'low_stock', 'out_of_stock', 'reorder', 'alert', 'critical'}.contains(st)) {
        return true;
      }
      final qty = double.tryParse(m.quantity.trim());
      return qty != null && qty <= 0;
    }

    Widget metricRow({
      required String label,
      required String valueText,
      required bool isLoading,
      required bool isFailed,
      bool isWarning = false,
    }) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isWarning ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isFailed
                ? const Color(0xFFFECACA)
                : isWarning
                    ? const Color(0xFFFDE68A)
                    : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$label:',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (isFailed)
              const Text(
                'Unavailable',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFDC2626),
                ),
              )
            else ...[
              if (isWarning) ...[
                const Icon(Icons.warning_amber_rounded, size: 17, color: Color(0xFFD97706)),
                const SizedBox(width: 4),
              ],
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isWarning ? const Color(0xFFB45309) : const Color(0xFF0F172A),
                ),
              ),
            ],
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final liveState = Provider.of<AppState>(ctx, listen: true);
          final attendanceLoaded = liveState.has(DataSource.attendance);
          final attendanceFailed = liveState.failedSources.contains(DataSource.attendance);
          final activitiesLoaded = liveState.has(DataSource.activities);
          final activitiesFailed = liveState.failedSources.contains(DataSource.activities);
          final issuesLoaded = liveState.has(DataSource.issues);
          final issuesFailed = liveState.failedSources.contains(DataSource.issues);
          final materialsLoaded = liveState.has(DataSource.materials);
          final materialsFailed = liveState.failedSources.contains(DataSource.materials);

          final seenAtt = <String>{};
          final siteAttendance = liveState.attendance.where((a) {
            if (a.siteId != site.id) return false;
            return a.id.isEmpty || seenAtt.add(a.id);
          }).toList();
          final workforcePresent = metrics.presentOnDay(siteAttendance, nowLocal);

          final seenAct = <String>{};
          final siteActivities = liveState.activities.where((a) {
            final matchesSite = a.siteId == site.id ||
                (a.siteId.isEmpty && site.projectId.isNotEmpty && a.projectId == site.projectId);
            if (!matchesSite) return false;
            return a.id.isEmpty || seenAct.add(a.id);
          }).toList();
          final completedTasks = metrics.completedActivityCount(siteActivities);
          final totalTasks = siteActivities.length;

          final seenIssues = <String>{};
          final siteOpenIssues = liveState.openIssues.where((i) {
            final matchesSite = i.siteId == site.id ||
                (i.siteId.isEmpty && site.projectId.isNotEmpty && i.projectId == site.projectId);
            if (!matchesSite) return false;
            return i.id.isEmpty || seenIssues.add(i.id);
          }).toList();
          final activeIssuesCount = siteOpenIssues.length;

          final seenMats = <String>{};
          final alertMaterials = liveState.materials.where((m) {
            if (!isMaterialAlert(m)) return false;
            return m.id.isEmpty || seenMats.add(m.id);
          }).toList();
          final materialAlertsCount = alertMaterials.length;

          final alreadyCommitted = liveState.dailyReports.any((r) {
            if (r.siteId != site.id || !isSameDay(r.reportDate)) return false;
            final st = r.status.trim().toLowerCase();
            return const {'confirmed', 'committed', 'sealed', 'submitted', 'finalized'}.contains(st);
          });

          final canCommit = liveState.hasPermission(AppPermission.executionDailyReportCreate);
          final anySourceLoading = liveState.isFetchingLive &&
              (!attendanceLoaded || !activitiesLoaded || !issuesLoaded || !materialsLoaded);
          final anySourceFailed =
              attendanceFailed || activitiesFailed || issuesFailed || materialsFailed;

          return PopScope(
            canPop: !isSubmitting,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                  top: 18,
                  left: 20,
                  right: 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '📖 Confirm Daily Site Diary',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      Text(
                        'Site: ${site.name} • $todayStr',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Confirm and seal today's site activities into the permanent daily diary audit ledger.",
                        style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
                      ),
                      const SizedBox(height: 14),
                      if (formError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (alreadyCommitted) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Text(
                            'Daily diary already committed for $todayStr.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF065F46),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!canCommit) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            'Your role does not have permission to commit daily site diaries.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // 1. Workforce Present
                      metricRow(
                        label: 'Workforce Present',
                        valueText: '$workforcePresent',
                        isLoading: !attendanceLoaded && liveState.isFetchingLive,
                        isFailed: attendanceFailed && !attendanceLoaded,
                      ),
                      const SizedBox(height: 10),
                      // 2. Completed Tasks
                      metricRow(
                        label: 'Completed Tasks',
                        valueText: '$completedTasks / $totalTasks',
                        isLoading: !activitiesLoaded && liveState.isFetchingLive,
                        isFailed: activitiesFailed && !activitiesLoaded,
                      ),
                      const SizedBox(height: 10),
                      // 3. Active Issues
                      metricRow(
                        label: 'Active Issues',
                        valueText: '$activeIssuesCount',
                        isLoading: !issuesLoaded && liveState.isFetchingLive,
                        isFailed: issuesFailed && !issuesLoaded,
                      ),
                      const SizedBox(height: 10),
                      // 4. Material Stock Alerts
                      metricRow(
                        label: 'Material Stock Alerts',
                        valueText: '$materialAlertsCount',
                        isLoading: !materialsLoaded && liveState.isFetchingLive,
                        isFailed: materialsFailed && !materialsLoaded,
                        isWarning: materialsLoaded && materialAlertsCount > 0,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF075B43),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: (isSubmitting ||
                                      alreadyCommitted ||
                                      !canCommit ||
                                      anySourceLoading)
                                  ? null
                                  : () async {
                                      if (site.id.isEmpty) {
                                        setModalState(() => formError = 'Select an active site first.');
                                        return;
                                      }
                                      if (anySourceFailed ||
                                          !attendanceLoaded ||
                                          !activitiesLoaded ||
                                          !issuesLoaded ||
                                          !materialsLoaded) {
                                        setModalState(
                                          () => formError =
                                              'All daily summary data sources must load before committing.',
                                        );
                                        return;
                                      }

                                      setModalState(() {
                                        isSubmitting = true;
                                        formError = null;
                                      });

                                      final ok = await ApiService().commitDailyDiary(
                                        site.id,
                                        reportDate: todayStr,
                                        workforcePresent: workforcePresent,
                                        completedTasks: completedTasks,
                                        totalTasks: totalTasks,
                                        activeIssues: activeIssuesCount,
                                        materialStockAlerts: materialAlertsCount,
                                        projectId: site.projectId.isNotEmpty ? site.projectId : null,
                                        sourceReferences: {
                                          'attendanceIds': siteAttendance
                                              .map((a) => a.id)
                                              .where((id) => id.isNotEmpty)
                                              .toList(),
                                          'activityIds': siteActivities
                                              .map((a) => a.id)
                                              .where((id) => id.isNotEmpty)
                                              .toList(),
                                          'issueIds': siteOpenIssues
                                              .map((i) => i.id)
                                              .where((id) => id.isNotEmpty)
                                              .toList(),
                                          'materialAlertIds': alertMaterials
                                              .map((m) => m.id)
                                              .where((id) => id.isNotEmpty)
                                              .toList(),
                                        },
                                      );
                                      if (!mounted) return;
                                      if (ok) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF075B43),
                                            content: Text('Daily site diary committed for $todayStr.'),
                                          ),
                                        );
                                        await state.fetchLiveData(force: true);
                                      } else {
                                        if (ctx.mounted) {
                                          setModalState(() {
                                            isSubmitting = false;
                                            formError = ApiService().lastMutationError ??
                                                'Could not commit daily site diary. Please try again.';
                                          });
                                        }
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text(
                                      'Confirm & Commit Daily Diary',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
