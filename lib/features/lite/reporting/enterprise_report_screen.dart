import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'report_export_service.dart';
import 'report_preview_sheet.dart';
import 'reporting_models.dart';

/// Consolidated Organization-Level Enterprise Reporting Workflow.
class EnterpriseReportScreen extends StatefulWidget {
  const EnterpriseReportScreen({super.key, required this.persona, this.api});

  final LitePersona persona;
  final LiteApi? api;

  @override
  State<EnterpriseReportScreen> createState() => _EnterpriseReportScreenState();
}

class _EnterpriseReportScreenState extends State<EnterpriseReportScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  late final ReportingService _service = ReportingService(api: _api);

  String _frequency = 'monthly';
  String? _selectedProjectId; // null = All authorized zones
  String? _selectedSiteId; // null = All authorized sites
  String _categoryFilter = 'all';
  String _statusFilter = 'all';
  String _preparedByFilter = '';
  late DateTime _startDate;
  late DateTime _endDate;

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _allReports = const [];
  AggregatedReportData? _consolidated;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final range = ReportingDateUtils.monthlyRange(now.year, now.month);
    _startDate = range.start;
    _endDate = range.end;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _applyFrequencyPreset(String freq) {
    final now = DateTime.now();
    final range = switch (freq) {
      'weekly' => ReportingDateUtils.weeklyRangeFor(now),
      '14_day' => ReportingDateUtils.fourteenDayRangeFrom(
        now.subtract(const Duration(days: 13)),
      ),
      'monthly' => ReportingDateUtils.monthlyRange(now.year, now.month),
      _ => DateTimeRange(start: _startDate, end: _endDate),
    };
    setState(() {
      _frequency = freq;
      _startDate = range.start;
      _endDate = range.end;
    });
    _load();
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _frequency = 'custom';
      _startDate = ReportingDateUtils.dateOnly(picked.start);
      _endDate = ReportingDateUtils.dateOnly(picked.end);
    });
    await _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final authorizedProjects = state.projects;
      final scopeProjects = _selectedProjectId == null
          ? authorizedProjects
          : authorizedProjects
                .where((p) => p.id == _selectedProjectId)
                .toList();

      final fetched = <Map<String, dynamic>>[];
      for (final p in scopeProjects.take(12)) {
        final rows = await _api.weeklyReports(p.id);
        for (final r in rows) {
          fetched.add({
            ...r,
            'project_id': r['project_id'] ?? p.id,
            'project_name': r['project_name'] ?? p.name,
          });
        }
      }

      final consolidated = await _service.aggregatePeriod(
        state: state,
        perms: perms,
        startDate: _startDate,
        endDate: _endDate,
        projectId: _selectedProjectId,
        siteId: _selectedSiteId,
      );

      if (!mounted) return;
      setState(() {
        _allReports = fetched;
        _consolidated = consolidated;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredReports {
    return _allReports.where((r) {
      if (_selectedSiteId != null &&
          '${r['site_id'] ?? r['siteId'] ?? ''}' != _selectedSiteId) {
        return false;
      }
      if (_categoryFilter != 'all' &&
          ReportingType.fromReport(r).key != _categoryFilter) {
        return false;
      }
      if (_statusFilter != 'all' &&
          '${r['status'] ?? 'draft'}'.toLowerCase() != _statusFilter) {
        return false;
      }
      if (_preparedByFilter.trim().isNotEmpty) {
        final by =
            '${r['prepared_by'] ?? r['preparedBy'] ?? r['created_by_name'] ?? ''}'
                .toLowerCase();
        if (!by.contains(_preparedByFilter.trim().toLowerCase())) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _openPreview(AppState state, ReportingPermissions perms) {
    final agg = _consolidated;
    if (agg == null) return;
    final filtered = _filteredReports;
    final summaryCounts = ReportStatusSummary.fromReports(filtered);
    final orgName = state.organizationName;
    final projName = _selectedProjectId == null
        ? 'All Authorized Zones (${state.projects.length})'
        : state.projects
                  .where((p) => p.id == _selectedProjectId)
                  .map((p) => p.name)
                  .firstOrNull ??
              'Selected Zone';
    final siteName = _selectedSiteId == null
        ? 'All Authorized Sites (${state.sites.length})'
        : state.sites
                  .where((s) => s.id == _selectedSiteId)
                  .map((s) => s.name)
                  .firstOrNull ??
              'Selected Site';

    ReportPreviewSheet.show(
      context,
      canExport: perms.canExport,
      payload: ReportExportPayload(
        organizationName: orgName,
        reportType: ReportingType.enterprise,
        title: 'Enterprise Consolidated Report',
        periodLabel:
            '${ReportingDateUtils.isoDate(_startDate)} to ${ReportingDateUtils.isoDate(_endDate)}',
        projectName: projName,
        siteName: siteName,
        preparedBy: state.user?.fullName ?? widget.persona.title,
        status: 'consolidated',
        summary:
            'Consolidated across ${state.projects.length} authorized zone(s) and ${state.sites.length} site(s). Total reports in scope: ${summaryCounts.total} (Draft ${summaryCounts.draft}, Submitted ${summaryCounts.submitted}, Pending ${summaryCounts.pendingReview}, Acknowledged ${summaryCounts.acknowledged}).',
        aggregated: agg,
        canViewLabour: perms.canViewLabour,
        extraRows: [
          ['Authorized Zones', '${state.projects.length}'],
          ['Authorized Sites', '${state.sites.length}'],
          ['Reports in Scope', '${summaryCounts.total}'],
          ['Pending Review', '${summaryCounts.pendingReview}'],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);

    if (!perms.canViewEnterprise) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Enterprise Report',
        body: const LiteStateView.error(
          'Enterprise consolidated reporting is restricted for your current role.',
        ),
      );
    }

    final projects = state.projects;
    final sites = _selectedProjectId == null
        ? state.sites
        : state.sites.where((s) => s.projectId == _selectedProjectId).toList();
    final filtered = _filteredReports;
    final statusCounts = ReportStatusSummary.fromReports(filtered);
    final weeklyCount = filtered
        .where((r) => ReportingType.fromReport(r) == ReportingType.weekly)
        .length;
    final fourteenDayCount = filtered
        .where((r) => ReportingType.fromReport(r) == ReportingType.fourteenDay)
        .length;
    final monthlyCount = filtered
        .where((r) => ReportingType.fromReport(r) == ReportingType.monthly)
        .length;

    return LiteScaffold(
      persona: widget.persona,
      title: 'Enterprise Report',
      onRefresh: _load,
      actions: [
        if (_consolidated != null)
          IconButton(
            tooltip: 'Preview & Export Consolidated Report',
            onPressed: () => _openPreview(state, perms),
            icon: const Icon(Icons.preview_outlined),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Organization Reporting',
            title: 'Enterprise Report',
            description:
                'Consolidate weekly, 14-day, and monthly reports across authorized zones and sites.',
          ),
          const SizedBox(height: 12),
          ReportingSectionCard(
            title: 'A. Enterprise Scope & Filters',
            subtitle:
                'Organization: ${state.organizationName} · Scoped to your authorized zones & sites',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final entry in const [
                      ('weekly', 'Weekly'),
                      ('14_day', '14 Days'),
                      ('monthly', 'Monthly'),
                      ('custom', 'Custom'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _frequency == entry.$1,
                        onSelected: (_) => entry.$1 == 'custom'
                            ? _pickCustomRange()
                            : _applyFrequencyPreset(entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Range: ${ReportingDateUtils.isoDate(_startDate)} → ${ReportingDateUtils.isoDate(_endDate)}',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedProjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Zone Filter',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Authorized Zones'),
                    ),
                    for (final p in projects)
                      DropdownMenuItem<String?>(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _selectedProjectId = v;
                      _selectedSiteId = null;
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedSiteId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Site Filter',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Authorized Sites'),
                    ),
                    for (final s in sites)
                      DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedSiteId = v);
                    _load();
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _categoryFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(
                            value: 'weekly',
                            child: Text('Weekly'),
                          ),
                          DropdownMenuItem(
                            value: 'fourteen_day',
                            child: Text('14 Days'),
                          ),
                          DropdownMenuItem(
                            value: 'monthly',
                            child: Text('Monthly'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _categoryFilter = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(
                            value: 'draft',
                            child: Text('Draft'),
                          ),
                          DropdownMenuItem(
                            value: 'submitted',
                            child: Text('Submitted'),
                          ),
                          DropdownMenuItem(
                            value: 'pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'acknowledged',
                            child: Text('Acknowledged'),
                          ),
                          DropdownMenuItem(
                            value: 'rejected',
                            child: Text('Rejected'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _statusFilter = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Prepared By (optional filter)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _preparedByFilter = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            LiteStateView.error(_error!, onRetry: _load)
          else ...[
            ReportingSectionCard(
              title: 'B. Consolidated Enterprise Summary',
              subtitle:
                  'Zones: ${projects.length} · Sites: ${sites.length} · Reports: ${statusCounts.total}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IrisStatRow(
                    children: [
                      IrisStatCard(
                        label: 'Weekly',
                        value: '$weeklyCount',
                        icon: Icons.calendar_view_week_outlined,
                        background: AppColors.kpiProgressBg,
                        foreground: AppColors.kpiProgress,
                      ),
                      IrisStatCard(
                        label: '14-Day',
                        value: '$fourteenDayCount',
                        icon: Icons.date_range_outlined,
                        background: AppColors.kpiActualBg,
                        foreground: AppColors.kpiActual,
                      ),
                      IrisStatCard(
                        label: 'Monthly',
                        value: '$monthlyCount',
                        icon: Icons.calendar_month_outlined,
                        background: AppColors.kpiWorkforceBg,
                        foreground: AppColors.kpiWorkforce,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'By Status — Draft: ${statusCounts.draft} · Submitted: ${statusCounts.submitted} · Pending: ${statusCounts.pendingReview} · Acknowledged: ${statusCounts.acknowledged} · Rejected: ${statusCounts.rejected}',
                    style: AppTokens.body,
                  ),
                  if (_consolidated != null) ...[
                    const Divider(height: 16),
                    Text(
                      'Planned vs Actual: ${_consolidated!.plannedProgressPct.toStringAsFixed(1)}% vs ${_consolidated!.actualProgressPct.toStringAsFixed(1)}%',
                      style: AppTokens.body,
                    ),
                    Text(
                      'Cement Stock (bags): Open ${_consolidated!.cementOpening.toStringAsFixed(1)} · Rec ${_consolidated!.cementReceived.toStringAsFixed(1)} · Used ${_consolidated!.cementUsed.toStringAsFixed(1)} · Close ${_consolidated!.cementClosing.toStringAsFixed(1)}',
                      style: AppTokens.body,
                    ),
                    Text(
                      perms.canViewLabour
                          ? 'Manpower: ${_consolidated!.totalManDays} man-days'
                          : 'Manpower: Restricted by role permissions',
                      style: AppTokens.body,
                    ),
                    Text(
                      'Quality: ${_consolidated!.qualityTotal} inspections (${_consolidated!.qualityPassed} passed) · Safety: ${_consolidated!.safetyObservations} · Open Issues: ${_consolidated!.openIssues}',
                      style: AppTokens.body,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            ReportingSectionCard(
              title: 'C. Zone-wise & Site-wise Performance',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in projects)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Zone: ${p.name}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${(p.progress * 100).toStringAsFixed(0)}% · ${p.status}',
                            style: AppTokens.caption,
                          ),
                        ],
                      ),
                    ),
                  if (sites.isNotEmpty) const Divider(height: 14),
                  for (final s in sites.take(15))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Site: ${s.name}',
                              style: AppTokens.caption,
                            ),
                          ),
                          Text(
                            '${s.progressPercent}% · ${s.status}',
                            style: AppTokens.caption,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_consolidated != null)
              IrisPrimaryButton(
                label: 'Preview & Export Consolidated Report',
                icon: Icons.picture_as_pdf_outlined,
                expanded: true,
                onPressed: () => _openPreview(state, perms),
              ),
          ],
        ],
      ),
    );
  }
}
