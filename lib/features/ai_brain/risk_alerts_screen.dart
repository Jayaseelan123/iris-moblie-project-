import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/overview_widgets.dart';

/// Alerts derived from real records: open issues and active sites that have
/// stopped filing daily reports.
class RiskAlertsScreen extends StatefulWidget {
  const RiskAlertsScreen({super.key});

  @override
  State<RiskAlertsScreen> createState() => _RiskAlertsScreenState();
}

class _RiskAlertsScreenState extends State<RiskAlertsScreen> {
  String _severity = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().fetchLiveData(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final open = state.openIssues;

    // Severity chips reflect the values actually present in the data.
    final severities = <String>{
      'All',
      for (final i in open)
        if (i.severity.isNotEmpty) titleCaseStatus(i.severity),
    }.toList();
    final selected = severities.contains(_severity) ? _severity : 'All';

    final issues = open
        .where((i) =>
            selected == 'All' || titleCaseStatus(i.severity) == selected)
        .toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(1970))
          .compareTo(a.createdAt ?? DateTime(1970)));
    final staleSites = state.has(DataSource.dailyReports)
        ? state.sites
            .where((s) => metrics.isReportMissing(s, DateTime.now()))
            .toList()
        : const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Risk & Alerts',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const OverviewStatusBanner(sources: {
              DataSource.issues,
              DataSource.sites,
            }),
            Wrap(
              spacing: 8,
              children: [
                for (final s in severities)
                  FilterChip(
                    selected: s == selected,
                    label: Text(
                        '$s (${s == 'All' ? open.length : open.where((i) => titleCaseStatus(i.severity) == s).length})'),
                    onSelected: (_) => setState(() => _severity = s),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Open Issues (${state.display(DataSource.issues, issues.length)})',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.issues,
              emptyText: 'No open issues.',
              maxRows: 100,
              rows: issues
                  .map((i) => OverviewRow(
                        i.title,
                        subtitle: [
                          i.description,
                          if (i.dueDate != null)
                            'Due ${formatDate(i.dueDate)}',
                        ].where((s) => s.isNotEmpty).join(' • '),
                        trailing: titleCaseStatus(
                            i.severity.isEmpty ? i.status : i.severity),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            Text(
                'Sites Missing Daily Reports (${state.display(DataSource.dailyReports, staleSites.length)})',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 14)),
            const SizedBox(height: 8),
            OverviewRecordList(
              source: DataSource.dailyReports,
              emptyText: 'Every active site has a recent daily report.',
              maxRows: 100,
              rows: [
                for (final s in staleSites)
                  OverviewRow(s.name,
                      subtitle: s.projectName,
                      trailing: formatDate(s.lastReportDate, 'No reports')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
