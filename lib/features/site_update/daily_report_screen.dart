import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/overview_records.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/overview_widgets.dart';

/// Daily reports filed for one site (or all sites), from `daily_reports`.
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key, this.siteId});

  final String? siteId;

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppState>().fetchLiveData(silent: true, force: true);
    });
  }

  void _showReportDetails(
    BuildContext context,
    DailyReportRecord r, {
    required String siteLabel,
    required String projectLabel,
    required String preparedByLabel,
    required int? workforceCount,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daily Report • ${formatDate(r.reportDate, 'Date not recorded')}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (projectLabel.isNotEmpty) _detail('Zone', projectLabel),
              if (siteLabel.isNotEmpty) _detail('Site', siteLabel),
              if (preparedByLabel.isNotEmpty) _detail('Prepared By', preparedByLabel),
              _detail('Status', titleCaseStatus(r.status)),
              if (workforceCount != null) _detail('Workforce Present', '$workforceCount'),
              if (r.summary.isNotEmpty) _detail('Summary', r.summary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final siteId = widget.siteId;
    bool mine(String id) => siteId == null || id == siteId;
    String siteName(String id) =>
        state.sites.where((s) => s.id == id).map((s) => s.name).join();
    String ProjectNameForSite(String id) =>
        state.sites.where((s) => s.id == id).map((s) => s.projectName).join();
    String memberName(String id) =>
        state.employees.where((e) => e.id == id).map((e) => e.name).join();

    final reports = state.dailyReports.where((r) => mine(r.siteId)).toList()
      ..sort((a, b) => (b.reportDate ?? DateTime(1970))
          .compareTo(a.reportDate ?? DateTime(1970)));
    final attendance = state.attendance.where((a) => mine(a.siteId)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Daily Site Report',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.isFetchingLive ? null : () => state.fetchLiveData(force: true),
            icon: state.isFetchingLive
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            const OverviewStatusBanner(sources: {
              DataSource.dailyReports,
              DataSource.attendance,
              DataSource.activities,
              DataSource.progress,
              DataSource.siteExpenses,
              DataSource.issues,
            }),
            Text(
              'Filed Reports (${state.display(DataSource.dailyReports, reports.length)})',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 10),
            OverviewRecordList(
              source: DataSource.dailyReports,
              emptyText: 'No daily reports have been filed.',
              maxRows: 60,
              rows: [
                for (final r in reports)
                  () {
                    final siteLabel = r.siteName.isNotEmpty ? r.siteName : siteName(r.siteId);
                    final projLabel =
                        r.projectName.isNotEmpty ? r.projectName : ProjectNameForSite(r.siteId);
                    final prepLabel =
                        r.preparedByName.isNotEmpty ? r.preparedByName : memberName(r.submittedBy);
                    final wfCount = r.workforceCount ??
                        (state.has(DataSource.attendance) && r.reportDate != null
                            ? metrics.presentOnDay(
                                state.attendance.where((a) => a.siteId == r.siteId),
                                r.reportDate!,
                              )
                            : null);
                    return OverviewRow(
                      formatDate(r.reportDate, 'Date not recorded'),
                      subtitle: [
                        if (projLabel.isNotEmpty) projLabel,
                        if (siteLabel.isNotEmpty) siteLabel,
                        if (prepLabel.isNotEmpty) prepLabel,
                        if (wfCount != null) '$wfCount present',
                      ].join(' • '),
                      trailing: titleCaseStatus(r.status),
                      onTap: () => _showReportDetails(
                        context,
                        r,
                        siteLabel: siteLabel,
                        projectLabel: projLabel,
                        preparedByLabel: prepLabel,
                        workforceCount: wfCount,
                      ),
                    );
                  }(),
              ],
            ),
            const SizedBox(height: 18),
            const Text('Workforce Onsite',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            Builder(builder: (_) {
              final summary = metrics.AttendanceSummary.from(attendance);
              return OverviewRecordList(
                source: DataSource.attendance,
                emptyText: 'No attendance has been recorded.',
                rows: [
                  if (summary.latestDate != null)
                    OverviewRow(
                      formatDate(summary.latestDate),
                      subtitle:
                          '${summary.recordsOnLatestDate} attendance records',
                      trailing: '${summary.presentOnLatestDate} present',
                    ),
                ],
              );
            }),
            const SizedBox(height: 18),
            const Text('Work Progress',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            OverviewRecordList(
              source: DataSource.activities,
              emptyText: 'No site activities logged.',
              rows: state.activities
                  .where((a) => mine(a.siteId))
                  .map((a) {
                    final pct = metrics.latestProgressFor(a.id, state.progressUpdates);
                    return OverviewRow(
                      a.name,
                      subtitle: siteName(a.siteId),
                      trailing: pct == null ? titleCaseStatus(a.status) : '${pct.round()}%',
                    );
                  })
                  .toList(),
            ),
            const SizedBox(height: 18),
            const Text('Field Expenses',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            OverviewRecordList(
              source: DataSource.siteExpenses,
              emptyText: 'No field expenses recorded.',
              rows: state.siteExpenses
                  .where((e) => mine(e.siteId))
                  .map((e) => OverviewRow(
                        e.description.isNotEmpty ? e.description : titleCaseStatus(e.category),
                        subtitle: titleCaseStatus(e.status),
                        trailing: formatInr(e.amount),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            const Text('Safety & Issues',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 10),
            OverviewRecordList(
              source: DataSource.issues,
              emptyText: 'No open safety or site issues.',
              rows: state.openIssues
                  .where((i) => mine(i.siteId))
                  .map((i) => OverviewRow(
                        i.title,
                        subtitle: i.description,
                        trailing: titleCaseStatus(i.severity.isEmpty ? i.status : i.severity),
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
