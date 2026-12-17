import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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

/// Monthly Calendar-Boundary Reporting Workflow with Historical Comparison.
class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({
    super.key,
    required this.persona,
    this.existingReport,
    this.api,
  });

  final LitePersona persona;
  final Map<String, dynamic>? existingReport;
  final LiteApi? api;

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  late final ReportingService _service = ReportingService(api: _api);

  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _correctiveCtrl = TextEditingController();
  final _nextMonthCtrl = TextEditingController();
  final _complianceCtrl = TextEditingController();

  String? _projectId;
  String? _siteId;
  late int _year;
  late int _month;
  bool _loadingData = false;
  bool _saving = false;
  String? _error;
  AggregatedReportData? _aggregated;

  DateTimeRange get _monthRange =>
      ReportingDateUtils.monthlyRange(_year, _month);

  String get _monthName =>
      DateFormat('MMMM yyyy').format(DateTime(_year, _month, 1));

  @override
  void initState() {
    super.initState();
    final ex = widget.existingReport;
    final state = context.read<AppState>();
    final now = DateTime.now();
    if (ex != null) {
      _projectId =
          '${ex['project_id'] ?? ex['projectId'] ?? state.selectedProject?.id ?? ''}';
      _siteId = '${ex['site_id'] ?? ex['siteId'] ?? ''}';
      _titleCtrl.text = '${ex['title'] ?? 'Monthly Report'}';
      _summaryCtrl.text = '${ex['summary'] ?? ''}';
      final start = ReportingDateUtils.tryParseDate(
        ex['weekStartDate'] ?? ex['week_start'] ?? ex['start_date'],
      );
      _year = start?.year ?? now.year;
      _month = start?.month ?? now.month;
      final sec = ex['sections'];
      if (sec is Map) {
        _correctiveCtrl.text = '${sec['correctiveActions'] ?? ''}';
        _nextMonthCtrl.text = '${sec['nextMonthPlan'] ?? ''}';
        _complianceCtrl.text = '${sec['complianceSummary'] ?? ''}';
      }
    } else {
      final p =
          state.selectedProject ??
          (state.projects.isNotEmpty ? state.projects.first : null);
      _projectId = p?.id;
      final sites = state.sites
          .where((s) => s.projectId == _projectId)
          .toList();
      _siteId = sites.isNotEmpty ? sites.first.id : null;
      _year = now.year;
      _month = now.month;
      _titleCtrl.text = 'Monthly Report - $_monthName';
      _restoreDraft();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAggregated());
  }

  Future<void> _restoreDraft() async {
    final draft = await ReportingService.restoreLocalDraft(
      ReportingType.monthly,
      '${_projectId ?? 'none'}_${_year}_$_month',
    );
    if (draft == null || !mounted) return;
    setState(() {
      if ('${draft['title'] ?? ''}'.isNotEmpty) {
        _titleCtrl.text = '${draft['title']}';
      }
      _summaryCtrl.text = '${draft['summary'] ?? ''}';
      _correctiveCtrl.text = '${draft['correctiveActions'] ?? ''}';
      _nextMonthCtrl.text = '${draft['nextMonthPlan'] ?? ''}';
      _complianceCtrl.text = '${draft['complianceSummary'] ?? ''}';
    });
  }

  Future<void> _persistDraft() async {
    await ReportingService.persistLocalDraft(
      ReportingType.monthly,
      '${_projectId ?? 'none'}_${_year}_$_month',
      {
        'title': _titleCtrl.text,
        'summary': _summaryCtrl.text,
        'correctiveActions': _correctiveCtrl.text,
        'nextMonthPlan': _nextMonthCtrl.text,
        'complianceSummary': _complianceCtrl.text,
      },
    );
  }

  Future<void> _loadAggregated() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);
    final range = _monthRange;
    setState(() {
      _loadingData = true;
      _error = null;
    });
    try {
      final data = await _service.aggregatePeriod(
        state: state,
        perms: perms,
        startDate: range.start,
        endDate: range.end,
        projectId: _projectId,
        siteId: _siteId,
        includePreviousMonthComparison: true,
      );
      if (!mounted) return;
      setState(() {
        _aggregated = data;
        _loadingData = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingData = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _saveOrSubmit({required bool submit}) async {
    if (_saving) return;
    final projectId = _projectId ?? '';
    final siteId = _siteId ?? '';
    if (projectId.isEmpty || siteId.isEmpty) {
      setState(() => _error = 'Select both Zone and Site before saving.');
      return;
    }
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Report title is required.');
      return;
    }
    if ((_aggregated?.cementClosing ?? 0) < 0) {
      setState(() => _error = 'Cement closing stock cannot be negative.');
      return;
    }
    if (submit && _summaryCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter a Monthly Summary before submitting.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final range = _monthRange;
      final agg = _aggregated;
      final existingId =
          '${widget.existingReport?['id'] ?? widget.existingReport?['report_id'] ?? ''}';
      await _service.saveOrSubmitReport(
        type: ReportingType.monthly,
        projectId: projectId,
        siteId: siteId,
        title: title,
        summary: _summaryCtrl.text.trim(),
        startDate: range.start,
        endDate: range.end,
        existingReportId: existingId.isNotEmpty ? existingId : null,
        submit: submit,
        sections: {
          'month': _month,
          'year': _year,
          'calendarDays': ReportingDateUtils.inclusiveCalendarDays(
            range.start,
            range.end,
          ),
          'workingDays': agg?.workingDaysRepresented ?? 0,
          'plannedProgressPct': agg?.plannedProgressPct ?? 0,
          'actualProgressPct': agg?.actualProgressPct ?? 0,
          'cement': {
            'opening': agg?.cementOpening ?? 0,
            'received': agg?.cementReceived ?? 0,
            'used': agg?.cementUsed ?? 0,
            'closing': agg?.cementClosing ?? 0,
          },
          'totalManDays': agg?.totalManDays ?? 0,
          'qualityTotal': agg?.qualityTotal ?? 0,
          'safetyObservations': agg?.safetyObservations ?? 0,
          'openIssues': agg?.openIssues ?? 0,
          'pendingApprovals': agg?.pendingApprovalsCount ?? 0,
          'correctiveActions': _correctiveCtrl.text.trim(),
          'nextMonthPlan': _nextMonthCtrl.text.trim(),
          'complianceSummary': _complianceCtrl.text.trim(),
        },
      );
      await ReportingService.clearLocalDraft(
        ReportingType.monthly,
        '${projectId}_${_year}_$_month',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            submit
                ? 'Monthly Report submitted to backend.'
                : 'Monthly Report draft saved.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  void _openPreview(AppState state, ReportingPermissions perms) {
    final agg = _aggregated;
    if (agg == null) return;
    final range = _monthRange;
    final projectName =
        state.projects
            .where((p) => p.id == _projectId)
            .map((p) => p.name)
            .firstOrNull ??
        'Unassigned Zone';
    final siteName =
        state.sites
            .where((s) => s.id == _siteId)
            .map((s) => s.name)
            .firstOrNull ??
        'All Sites';
    ReportPreviewSheet.show(
      context,
      canExport: perms.canExport,
      payload: ReportExportPayload(
        organizationName: state.organizationName,
        reportType: ReportingType.monthly,
        title: _titleCtrl.text.trim(),
        periodLabel:
            '$_monthName (${ReportingDateUtils.isoDate(range.start)} to ${ReportingDateUtils.isoDate(range.end)})',
        projectName: projectName,
        siteName: siteName,
        preparedBy: state.user?.fullName ?? widget.persona.title,
        status: '${widget.existingReport?['status'] ?? 'draft'}',
        summary: _summaryCtrl.text.trim(),
        aggregated: agg,
        canViewLabour: perms.canViewLabour,
        extraRows: [
          ['Pending Approvals', '${agg.pendingApprovalsCount}'],
          if (_correctiveCtrl.text.trim().isNotEmpty)
            ['Corrective Action Status', _correctiveCtrl.text.trim()],
          if (_nextMonthCtrl.text.trim().isNotEmpty)
            ['Next Month Plan', _nextMonthCtrl.text.trim()],
          if (_complianceCtrl.text.trim().isNotEmpty)
            ['Compliance Summary', _complianceCtrl.text.trim()],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _correctiveCtrl.dispose();
    _nextMonthCtrl.dispose();
    _complianceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);
    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();
    final range = _monthRange;
    final daysInMonth = ReportingDateUtils.inclusiveCalendarDays(
      range.start,
      range.end,
    );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Monthly Report',
      actions: [
        if (_aggregated != null)
          IconButton(
            tooltip: 'Preview & Export',
            onPressed: () => _openPreview(state, perms),
            icon: const Icon(Icons.preview_outlined),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          IrisPageHeader(
            eyebrow: 'Site Reporting',
            title: 'Monthly Report',
            description:
                'Full calendar-month report with historical comparison · $_monthName',
          ),
          const SizedBox(height: 12),
          ReportingSectionCard(
            title: 'A. Calendar Month Selection',
            subtitle:
                '${ReportingDateUtils.isoDate(range.start)} → ${ReportingDateUtils.isoDate(range.end)} ($daysInMonth days)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: projects.any((p) => p.id == _projectId)
                      ? _projectId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Zone *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final p in projects)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    final nextSites = state.sites
                        .where((s) => s.projectId == v)
                        .toList();
                    setState(() {
                      _projectId = v;
                      _siteId = nextSites.isNotEmpty
                          ? nextSites.first.id
                          : null;
                    });
                    _loadAggregated();
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: sites.any((s) => s.id == _siteId)
                      ? _siteId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Site *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (final s in sites)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    setState(() => _siteId = v);
                    _loadAggregated();
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: DropdownButtonFormField<int>(
                        initialValue: _month,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Month',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (var m = 1; m <= 12; m++)
                            DropdownMenuItem(
                              value: m,
                              child: Text(
                                DateFormat('MMMM').format(DateTime(2026, m, 1)),
                              ),
                            ),
                        ],
                        onChanged: (m) {
                          if (m == null) return;
                          setState(() {
                            _month = m;
                            _titleCtrl.text = 'Monthly Report - $_monthName';
                          });
                          _loadAggregated();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: DropdownButtonFormField<int>(
                        initialValue: _year,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Year',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (var y = 2023; y <= 2030; y++)
                            DropdownMenuItem(value: y, child: Text('$y')),
                        ],
                        onChanged: (y) {
                          if (y == null) return;
                          setState(() {
                            _year = y;
                            _titleCtrl.text = 'Monthly Report - $_monthName';
                          });
                          _loadAggregated();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleCtrl,
                  onChanged: (_) => _persistDraft(),
                  decoration: const InputDecoration(
                    labelText: 'Report Title *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingData)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_aggregated != null) ...[
            _MonthlyAggregatedCard(
              data: _aggregated!,
              canViewLabour: perms.canViewLabour,
            ),
            const SizedBox(height: 12),
            _MonthlyComparisonCard(comparison: _aggregated!.comparison),
            const SizedBox(height: 12),
            ReportingSectionCard(
              title: 'D. Monthly Summary, Corrective Actions & Next Plan',
              child: Column(
                children: [
                  TextField(
                    controller: _summaryCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Monthly Overview & Work Completed *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _correctiveCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Corrective Action Status',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nextMonthCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Next Month Work Plan',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _complianceCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Compliance Summary',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_aggregated != null)
                IrisSecondaryButton(
                  label: 'Preview & Export',
                  icon: Icons.picture_as_pdf_outlined,
                  onPressed: () => _openPreview(state, perms),
                ),
              if (perms.canCreateOrEdit)
                IrisSecondaryButton(
                  label: 'Save Draft',
                  onPressed: _saving
                      ? null
                      : () => _saveOrSubmit(submit: false),
                ),
              if (perms.canSubmit)
                IrisPrimaryButton(
                  label: _saving ? 'Submitting…' : 'Submit Monthly Report',
                  onPressed: _saving ? null : () => _saveOrSubmit(submit: true),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthlyAggregatedCard extends StatelessWidget {
  const _MonthlyAggregatedCard({
    required this.data,
    required this.canViewLabour,
  });

  final AggregatedReportData data;
  final bool canViewLabour;

  @override
  Widget build(BuildContext context) {
    return ReportingSectionCard(
      title: 'B. Monthly Aggregated Metrics',
      subtitle:
          '${data.calendarDays} calendar days · ${data.workingDaysRepresented} working day(s)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IrisStatRow(
            children: [
              IrisStatCard(
                label: 'Planned %',
                value: data.plannedProgressPct.toStringAsFixed(0),
                icon: Icons.flag_outlined,
                background: AppColors.kpiProgressBg,
                foreground: AppColors.kpiProgress,
              ),
              IrisStatCard(
                label: 'Actual %',
                value: data.actualProgressPct.toStringAsFixed(0),
                icon: Icons.trending_up_rounded,
                background: AppColors.kpiActualBg,
                foreground: AppColors.kpiActual,
              ),
              IrisStatCard(
                label: 'Open Issues',
                value: '${data.openIssues}',
                icon: Icons.warning_amber_outlined,
                background: AppColors.kpiWorkforceBg,
                foreground: AppColors.kpiWorkforce,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Completed activities: ${data.completedActivities.length} · Pending: ${data.pendingActivities.length}',
            style: AppTokens.body,
          ),
          const SizedBox(height: 4),
          Text(
            'Cement Register (bags): Open ${data.cementOpening.toStringAsFixed(1)} · Rec ${data.cementReceived.toStringAsFixed(1)} · Used ${data.cementUsed.toStringAsFixed(1)} · Close ${data.cementClosing.toStringAsFixed(1)}',
            style: AppTokens.body,
          ),
          const SizedBox(height: 4),
          Text(
            canViewLabour
                ? 'Manpower Summary: ${data.totalManDays} man-days'
                : 'Manpower Summary: Restricted by role permissions',
            style: AppTokens.body,
          ),
          const SizedBox(height: 4),
          Text(
            'Quality Inspections: ${data.qualityTotal} (${data.qualityPassed} passed, ${data.qualityFailed} failed) · Safety: ${data.safetyObservations}',
            style: AppTokens.body,
          ),
          const SizedBox(height: 4),
          Text(
            'Issues: ${data.openIssues} open / ${data.resolvedIssues} resolved · Pending Approvals: ${data.pendingApprovalsCount}',
            style: AppTokens.body,
          ),
          const SizedBox(height: 4),
          Text(
            'Site Photos: ${data.photoCount} · Documents: ${data.documentsCount}',
            style: AppTokens.caption,
          ),
        ],
      ),
    );
  }
}

class _MonthlyComparisonCard extends StatelessWidget {
  const _MonthlyComparisonCard({required this.comparison});

  final MonthlyComparisonData? comparison;

  @override
  Widget build(BuildContext context) {
    final c = comparison;
    return ReportingSectionCard(
      title: 'C. Monthly Comparison (Previous vs Current)',
      child: c == null
          ? const Text(
              'Historical comparison data unavailable for the previous month.',
              style: AppTokens.caption,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comparing ${c.previousLabel} → ${c.currentLabel}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Reports: ${c.previousReportsCount} → ${c.currentReportsCount}',
                  style: AppTokens.body,
                ),
                Text(
                  'Cement Used (bags): ${c.previousCementUsed.toStringAsFixed(1)} → ${c.currentCementUsed.toStringAsFixed(1)}',
                  style: AppTokens.body,
                ),
                Text(
                  'Issues Reported: ${c.previousIssuesCount} → ${c.currentIssuesCount}',
                  style: AppTokens.body,
                ),
                Text(
                  'Inspections: ${c.previousInspectionsCount} → ${c.currentInspectionsCount}',
                  style: AppTokens.body,
                ),
              ],
            ),
    );
  }
}
