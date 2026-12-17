import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/overview_widgets.dart';

/// Module 2 — Operations Screen
/// Multi-site operational rollup computed from the organization's records:
/// sites and Projects, daily report freshness, open issues, attendance,
/// financial commitments (administrators only), site breakdown and activities.
class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  String _selectedSiteTab = 'All'; // 'All', 'Active', 'Missing Reports', 'Completed'
  String? _selectedProjectId; // null = All Authorized Projects

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).fetchLiveData(silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final now = DateTime.now();
    final hasReports = appState.has(DataSource.dailyReports);
    final projId = _selectedProjectId;
    final scopedSites = projId == null
        ? appState.sites
        : appState.sites.where((s) => s.projectId == projId).toList();
    final scopedIssues = projId == null
        ? appState.issues
        : appState.issues.where((i) => i.projectId == projId).toList();
    final scopedOpenIssues = projId == null
        ? appState.openIssues
        : appState.openIssues.where((i) => i.projectId == projId).toList();
    final scopedRfis = projId == null
        ? appState.rfis
        : appState.rfis.where((r) => r.projectId == projId).toList();
    final scopedActivities = projId == null
        ? appState.activities
        : appState.activities.where((a) => a.projectId == projId).toList();
    final activeSites = metrics.activeSiteCount(scopedSites);
    final completedSites = metrics.countByStatus(scopedSites.map((s) => s.status), 'completed');
    final missingReports = metrics.missingReportCount(scopedSites, now);
    final openRfis = scopedRfis.where(metrics.isOpenRfi).length;
    final attendance = appState.attendanceSummary;
    final money = appState.commitments;
    final canViewFinance = appState.hasPermission(AppPermission.financeBudgetView);

    String amount(DataSource source, double value) =>
        appState.has(source) ? formatInr(value) : '—';

    bool isMissing(String status, bool missing) => hasReports && missing;

    final filteredSites = scopedSites.where((s) {
      final status = metrics.normalizeStatus(s.status);
      if (_selectedSiteTab == 'Active') return status == 'active';
      if (_selectedSiteTab == 'Missing Reports') {
        return isMissing(status, metrics.isReportMissing(s, now));
      }
      if (_selectedSiteTab == 'Completed') return status == 'completed';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 2),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              IrisHeaderStrings.t(appState.languageCode, 'operations'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
            ),
            Text(
              '${appState.organizationName} • ${IrisHeaderStrings.t(appState.languageCode, 'operations')}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        backgroundColor: const Color(0xFF075B43),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: Colors.white),
            tooltip: 'Refresh Data',
            onPressed: () => appState.fetchLiveData(force: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => appState.fetchLiveData(force: true),
        color: const Color(0xFF075B43),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const OverviewStatusBanner(sources: {
                DataSource.projects,
                DataSource.sites,
                DataSource.issues,
                DataSource.rfis,
                DataSource.attendance,
                DataSource.activities,
              }),
              // 1. Header Rollup Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF075B43), Color(0xFF07211B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'All Authorized Zones (${appState.display(DataSource.projects, appState.totalProjectsCount)})',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (appState.projects.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            isExpanded: true,
                            value: appState.projects.any((p) => p.id == _selectedProjectId)
                                ? _selectedProjectId
                                : null,
                            dropdownColor: const Color(0xFF075B43),
                            iconEnabledColor: Colors.white,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All Authorized Zones'),
                              ),
                              ...appState.projects.map(
                                (p) => DropdownMenuItem<String?>(
                                  value: p.id,
                                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _selectedProjectId = v),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'Multi-Site Operational Rollup',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    const Divider(color: Colors.white24, height: 20),
                    Row(
                      children: [
                        Expanded(child: _buildMetaText('Last Synced', formatDateTime(appState.lastSyncedAt))),
                        Expanded(child: _buildMetaText('Role', appState.currentRole.displayName)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetaText(
                            'Latest Daily Report',
                            hasReports
                                ? formatDate(metrics.latestReportDate(appState.dailyReports), 'None')
                                : '—',
                          ),
                        ),
                        Expanded(
                          child: _buildMetaText(
                            'Latest Workforce Date',
                            appState.has(DataSource.attendance)
                                ? formatDate(attendance.latestDate, 'None')
                                : '—',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. The 4 Operational Rollup Cards
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildIntelligenceCard(
                      iconEmoji: '🏗',
                      title: 'Sites & Zones',
                      mainStat: appState.has(DataSource.sites)
                          ? '$activeSites / ${scopedSites.length} active sites'
                          : '—',
                      lines: [
                        'zones: ${appState.display(DataSource.projects, appState.activeProjectsCount)} active (${appState.display(DataSource.projects, appState.totalProjectsCount)} total)',
                        'Completed: ${appState.display(DataSource.projects, metrics.completedProjectCount(appState.projects))}',
                      ],
                      accentColor: const Color(0xFF1D5CE5),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildIntelligenceCard(
                      iconEmoji: '📋',
                      title: 'Report Freshness',
                      mainStat: appState.has(DataSource.sites) && hasReports
                          ? '$missingReports missing / stale'
                          : '—',
                      lines: const ['Active sites with no daily report in 2 days or more'],
                      accentColor: const Color(0xFFD97706),
                      isWarning: hasReports && missingReports > 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildIntelligenceCard(
                      iconEmoji: '⚠',
                      title: 'Issues & RFIs',
                      mainStat: '${appState.display(DataSource.issues, scopedOpenIssues.length)} open issues',
                      lines: [
                        'Open RFIs: ${appState.display(DataSource.rfis, openRfis)}',
                        'Total issues: ${appState.display(DataSource.issues, scopedIssues.length)}',
                      ],
                      accentColor: const Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildIntelligenceCard(
                      iconEmoji: '👷',
                      title: 'Workforce Attendance',
                      mainStat: '${appState.display(DataSource.attendance, attendance.presentOnLatestDate)} present',
                      lines: [
                        'Latest date: ${formatDate(attendance.latestDate, 'None recorded')}',
                        'Records that day: ${appState.display(DataSource.attendance, attendance.recordsOnLatestDate)}',
                      ],
                      accentColor: const Color(0xFF7C3AED),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // 3. Financial Commitments & Actuals (company finance: RBAC-gated)
              if (canViewFinance) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Financial Commitments & Actuals',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Strictly separated accounting buckets — never double-counted or blended into completion %',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      const Divider(height: 20),
                      _buildFinanceBucketRow('Site Expenses (Approved/Settled)', amount(DataSource.siteExpenses, money.approvedSiteExpenses), const Color(0xFF1D5CE5)),
                      _buildFinanceBucketRow('Purchase Orders (Approved/Closed)', amount(DataSource.purchaseOrders, money.committedPurchaseOrders), const Color(0xFF059669)),
                      _buildFinanceBucketRow('Subcontractor Claims (Approved/Closed)', amount(DataSource.claims, money.certifiedClaims), const Color(0xFFD97706)),
                      _buildFinanceBucketRow(
                        'Subcontractor Invoices (Total)',
                        amount(DataSource.subcontractorInvoices, money.subcontractorInvoiced),
                        const Color(0xFF7C3AED),
                        extra: 'Paid: ${amount(DataSource.subcontractorInvoices, money.subcontractorPaid)} • Outstanding: ${amount(DataSource.subcontractorInvoices, money.subcontractorOutstanding)}',
                      ),
                      _buildFinanceBucketRow('Wage Payables (Approved/Settled)', amount(DataSource.wages, money.approvedWages), const Color(0xFF075B43), isLast: true),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // 4. Site Breakdown
              Text(
                'Site Breakdown (${appState.display(DataSource.sites, scopedSites.length)} sites)',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All (${scopedSites.length})', 'All'),
                    _buildFilterChip('Active ($activeSites)', 'Active'),
                    _buildFilterChip('Missing Reports (${hasReports ? missingReports : '—'})', 'Missing Reports'),
                    _buildFilterChip('Completed ($completedSites)', 'Completed'),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (filteredSites.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.location_off_outlined, size: 40, color: Color(0xFF94A3B8)),
                      SizedBox(height: 10),
                      Text('No data available.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                      SizedBox(height: 4),
                      Text('No construction sites match this view.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                )
              else
                ...filteredSites.map((site) {
                  final isWarning = hasReports && metrics.isReportMissing(site, now);
                  final siteActivities = appState.activities.where((a) => a.siteId == site.id);
                  final siteIssues = appState.openIssues.where((i) => i.siteId == site.id).length;
                  final siteExpenses = appState.siteExpenses.where((e) => e.siteId == site.id);
                  final spent = metrics.CommitmentSummary.from(
                    expenses: siteExpenses,
                    purchaseOrders: const [],
                    claims: const [],
                    subcontractorInvoices: const [],
                    wagePayables: const [],
                  ).approvedSiteExpenses;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isWarning ? const Color(0xFFFDE68A) : AppColors.border,
                        width: isWarning ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.domain_rounded, color: Color(0xFF075B43), size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(site.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary)),
                                  const SizedBox(height: 2),
                                  Text('Zone: ${site.projectName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1D5CE5))),
                                  const SizedBox(height: 2),
                                  Text(site.location, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            Text(
                              site.status.toUpperCase(),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        _buildSiteDetailRow(
                          'Daily Report',
                          site.lastUpdated,
                          isWarning: isWarning,
                          badgeColor: isWarning ? const Color(0xFFFFFBEB) : const Color(0xFFEFF6FF),
                          textColor: isWarning ? const Color(0xFFB45309) : const Color(0xFF1D5CE5),
                        ),
                        const SizedBox(height: 6),
                        _buildSiteDetailRow('Workers Present (latest)', appState.display(DataSource.attendance, site.activeWorkers)),
                        const SizedBox(height: 6),
                        _buildSiteDetailRow(
                          'Activities Completed',
                          appState.display(DataSource.activities, '${metrics.completedActivityCount(siteActivities)} / ${siteActivities.length}'),
                        ),
                        const SizedBox(height: 6),
                        _buildSiteDetailRow('Open Issues', appState.display(DataSource.issues, siteIssues)),
                        if (canViewFinance) ...[
                          const SizedBox(height: 6),
                          _buildSiteDetailRow('Approved Expenses', amount(DataSource.siteExpenses, spent)),
                        ],
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 16),

              // 5. Operational Activity Feed
              const Text(
                'Operational Task Activity Feed',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              OverviewRecordList(
                source: DataSource.activities,
                emptyText: 'No operational activities logged.',
                rows: (scopedActivities.toList()
                      ..sort((a, b) => (b.updatedAt ?? DateTime(1970)).compareTo(a.updatedAt ?? DateTime(1970))))
                    .map((a) {
                  final progress = metrics.latestProgressFor(a.id, appState.progressUpdates);
                  final siteName = appState.sites.where((s) => s.id == a.siteId).map((s) => s.name).join();
                  return OverviewRow(
                    a.name,
                    subtitle: [
                      if (siteName.isNotEmpty) siteName,
                      'Updated ${formatDate(a.updatedAt, 'date not recorded')}',
                      if (progress != null) '${progress.round()}% complete',
                    ].join(' • '),
                    trailing: titleCaseStatus(a.status),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaText(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white70), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildIntelligenceCard({
    required String iconEmoji,
    required String title,
    required String mainStat,
    required List<String> lines,
    required Color accentColor,
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isWarning ? const Color(0xFFFDE68A) : AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(iconEmoji, style: const TextStyle(fontSize: 18)),
              if (isWarning)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('ATTENTION', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFFB45309))),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            mainStat,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: accentColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          ...lines.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  l,
                  style: TextStyle(
                    fontSize: 10,
                    color: isWarning ? const Color(0xFFB45309) : AppColors.textSecondary,
                    fontWeight: isWarning ? FontWeight.w600 : FontWeight.normal,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildFinanceBucketRow(String label, String amount, Color color, {String? extra, bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                if (extra != null) ...[
                  const SizedBox(height: 2),
                  Text(extra, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String key) {
    final isSelected = _selectedSiteTab == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
        selected: isSelected,
        selectedColor: const Color(0xFF075B43),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: isSelected ? const Color(0xFF075B43) : AppColors.border),
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedSiteTab = key);
        },
      ),
    );
  }

  Widget _buildSiteDetailRow(String label, String value, {bool isWarning = false, Color? badgeColor, Color? textColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor ?? (isWarning ? const Color(0xFFFFFBEB) : const Color(0xFFF1F5F9)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: textColor ?? (isWarning ? const Color(0xFFB45309) : AppColors.textPrimary),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}
