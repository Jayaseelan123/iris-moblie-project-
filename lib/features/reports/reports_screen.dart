import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/overview_widgets.dart';

/// Live summaries computed from the organization's records.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  List<_Report> _reports(AppState state) {
    final now = DateTime.now();
    final attendance = state.attendanceSummary;
    final money = state.receivables;
    final commitments = state.commitments;

    String count(DataSource s, Object v) => state.display(s, v);
    String amount(DataSource s, double v) =>
        state.has(s) ? formatInr(v) : '—';

    return [
      _Report(
        'Zone Progress Report',
        'Zone, activity and issue status',
        Icons.trending_up_rounded,
        AppColors.inProgress,
        {
          'Projects': count(DataSource.projects, state.totalProjectsCount),
          'Active Zones':
              count(DataSource.projects, state.activeProjectsCount),
          'Activities':
              count(DataSource.activities, state.activities.length),
          'Activities completed': count(DataSource.activities,
              metrics.completedActivityCount(state.activities)),
          'Open issues': count(DataSource.issues, state.openIssues.length),
        },
      ),
      _Report(
        'Daily Site Activity Report',
        'Daily report coverage across sites',
        Icons.assignment_outlined,
        AppColors.primary,
        {
          'Sites': count(DataSource.sites, state.sites.length),
          'Daily reports':
              count(DataSource.dailyReports, state.dailyReports.length),
          'Latest report': state.has(DataSource.dailyReports)
              ? formatDate(
                  metrics.latestReportDate(state.dailyReports), 'None')
              : '—',
          'Active sites missing a report': count(DataSource.dailyReports,
              metrics.missingReportCount(state.sites, now)),
        },
      ),
      _Report(
        'Workforce & Attendance Report',
        'Latest roll call and man-days',
        Icons.groups_outlined,
        AppColors.irisPurple,
        {
          'Team members':
              count(DataSource.members, state.teamMembersCount),
          'Latest attendance date': state.has(DataSource.attendance)
              ? formatDate(attendance.latestDate, 'None')
              : '—',
          'Present that day': count(
              DataSource.attendance, attendance.presentOnLatestDate),
          'Man-days to date':
              count(DataSource.attendance, attendance.manDays),
        },
      ),
      _Report(
        'Material & Procurement',
        'Catalogue and purchase orders',
        Icons.inventory_2_outlined,
        AppColors.warning,
        {
          'Materials in catalogue':
              count(DataSource.materials, state.materials.length),
          'Purchase orders':
              count(DataSource.purchaseOrders, state.procurements.length),
          'Committed PO value': amount(DataSource.purchaseOrders,
              commitments.committedPurchaseOrders),
        },
      ),
      if (state.isOrgAdmin)
        _Report(
          'Financial Summary',
          'Receivables and approved costs',
          Icons.account_balance_wallet_outlined,
          AppColors.success,
          {
            'Total invoiced': amount(DataSource.invoices, money.invoiced),
            'Collected': amount(DataSource.invoices, money.collected),
            'Outstanding': amount(DataSource.invoices, money.outstanding),
            'Overdue invoices':
                count(DataSource.invoices, money.overdueCount),
            'Approved site expenses': amount(DataSource.siteExpenses,
                commitments.approvedSiteExpenses),
          },
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const MainAppDrawer(),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: const Text('Reports & Analytics',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            const OverviewStatusBanner(),
            const Text(
              'Operational & Field Reports',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
            for (final report in _reports(state))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    leading: Icon(report.icon, color: report.color, size: 24),
                    title: Text(report.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(report.subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded,
                        size: 14, color: AppColors.textSecondary),
                    onTap: () => _show(context, state, report),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _show(BuildContext context, AppState state, _Report report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text(
                '${state.organizationName} • Data as of ${formatDateTime(state.lastSyncedAt, 'not synced')}',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary),
              ),
              const Divider(height: 24),
              for (final row in report.rows.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(row.key,
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary)),
                      ),
                      Text(row.value,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy as CSV'),
                  onPressed: () {
                    final csv = [
                      'Metric,Value',
                      for (final r in report.rows.entries)
                        '"${r.key}","${r.value}"',
                    ].join('\n');
                    Clipboard.setData(ClipboardData(text: csv));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('${report.title} copied as CSV.')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Report {
  const _Report(
      this.title, this.subtitle, this.icon, this.color, this.rows);

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Map<String, String> rows;
}
