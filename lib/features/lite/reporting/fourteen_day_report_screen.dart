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

/// Complete 14-Calendar-Day Reporting Workflow.
class FourteenDayReportScreen extends StatefulWidget {
  const FourteenDayReportScreen({
    super.key,
    required this.persona,
    this.existingReport,
    this.api,
  });

  final LitePersona persona;
  final Map<String, dynamic>? existingReport;
  final LiteApi? api;

  @override
  State<FourteenDayReportScreen> createState() =>
      _FourteenDayReportScreenState();
}

class _FourteenDayReportScreenState extends State<FourteenDayReportScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  late final ReportingService _service = ReportingService(api: _api);

  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _correctiveCtrl = TextEditingController();
  final _nextPlanCtrl = TextEditingController();
  final _complianceCtrl = TextEditingController();

  String? _projectId;
  String? _siteId;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _loadingData = false;
  bool _saving = false;
  String? _error;
  AggregatedReportData? _aggregated;

  @override
  void initState() {
    super.initState();
    final ex = widget.existingReport;
    final state = context.read<AppState>();
    if (ex != null) {
      _projectId =
          '${ex['project_id'] ?? ex['projectId'] ?? state.selectedProject?.id ?? ''}';
      _siteId = '${ex['site_id'] ?? ex['siteId'] ?? ''}';
      _titleCtrl.text = '${ex['title'] ?? '14-Day Site Report'}';
      _summaryCtrl.text = '${ex['summary'] ?? ''}';
      final parsedStart = ReportingDateUtils.tryParseDate(
        ex['weekStartDate'] ?? ex['week_start'] ?? ex['start_date'],
      );
      _startDate =
          parsedStart ??
          ReportingDateUtils.dateOnly(
            DateTime.now().subtract(const Duration(days: 13)),
          );
      _endDate = ReportingDateUtils.fourteenDayRangeFrom(_startDate).end;
      final sec = ex['sections'];
      if (sec is Map) {
        _correctiveCtrl.text = '${sec['correctiveActions'] ?? ''}';
        _nextPlanCtrl.text = '${sec['nextPeriodPlan'] ?? ''}';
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
      _startDate = ReportingDateUtils.dateOnly(
        DateTime.now().subtract(const Duration(days: 13)),
      );
      _endDate = ReportingDateUtils.fourteenDayRangeFrom(_startDate).end;
      _titleCtrl.text =
          '14-Day Report (${ReportingDateUtils.isoDate(_startDate)})';
      _restoreDraft();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAggregated());
  }

  Future<void> _restoreDraft() async {
    final draft = await ReportingService.restoreLocalDraft(
      ReportingType.fourteenDay,
      _projectId ?? 'none',
    );
    if (draft == null || !mounted) return;
    setState(() {
      if ('${draft['title'] ?? ''}'.isNotEmpty) {
        _titleCtrl.text = '${draft['title']}';
      }
      _summaryCtrl.text = '${draft['summary'] ?? ''}';
      _correctiveCtrl.text = '${draft['correctiveActions'] ?? ''}';
      _nextPlanCtrl.text = '${draft['nextPeriodPlan'] ?? ''}';
      _complianceCtrl.text = '${draft['complianceSummary'] ?? ''}';
      final ds = ReportingDateUtils.tryParseDate(draft['startDate']);
      if (ds != null) {
        _startDate = ds;
        _endDate = ReportingDateUtils.fourteenDayRangeFrom(ds).end;
      }
    });
  }

  Future<void> _persistDraft() async {
    await ReportingService.persistLocalDraft(
      ReportingType.fourteenDay,
      _projectId ?? 'none',
      {
        'title': _titleCtrl.text,
        'summary': _summaryCtrl.text,
        'correctiveActions': _correctiveCtrl.text,
        'nextPeriodPlan': _nextPlanCtrl.text,
        'complianceSummary': _complianceCtrl.text,
        'startDate': ReportingDateUtils.isoDate(_startDate),
      },
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    final range = ReportingDateUtils.fourteenDayRangeFrom(picked);
    setState(() {
      _startDate = range.start;
      _endDate = range.end;
      _titleCtrl.text =
          '14-Day Report (${ReportingDateUtils.isoDate(_startDate)})';
    });
    await _persistDraft();
    await _loadAggregated();
  }

  Future<void> _loadAggregated() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);
    setState(() {
      _loadingData = true;
      _error = null;
    });
    try {
      final data = await _service.aggregatePeriod(
        state: state,
        perms: perms,
        startDate: _startDate,
        endDate: _endDate,
        projectId: _projectId,
        siteId: _siteId,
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
    if (!ReportingDateUtils.isValidFourteenDayRange(_startDate, _endDate)) {
      setState(
        () => _error = '14-Day Report must cover strictly 14 calendar days.',
      );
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
      setState(
        () => _error = 'Enter a Work Progress Summary before submitting.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final agg = _aggregated;
      final existingId =
          '${widget.existingReport?['id'] ?? widget.existingReport?['report_id'] ?? ''}';
      await _service.saveOrSubmitReport(
        type: ReportingType.fourteenDay,
        projectId: projectId,
        siteId: siteId,
        title: title,
        summary: _summaryCtrl.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        existingReportId: existingId.isNotEmpty ? existingId : null,
        submit: submit,
        sections: {
          'calendarDays': 14,
          'workingDays': agg?.workingDaysRepresented ?? 0,
          'plannedProgressPct': agg?.plannedProgressPct ?? 0,
          'actualProgressPct': agg?.actualProgressPct ?? 0,
          'completedActivities': agg?.completedActivities ?? const [],
          'pendingActivities': agg?.pendingActivities ?? const [],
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
          'correctiveActions': _correctiveCtrl.text.trim(),
          'nextPeriodPlan': _nextPlanCtrl.text.trim(),
          'complianceSummary': _complianceCtrl.text.trim(),
        },
      );
      await ReportingService.clearLocalDraft(
        ReportingType.fourteenDay,
        projectId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            submit
                ? '14-Day Report submitted to backend.'
                : '14-Day Report draft saved.',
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
        reportType: ReportingType.fourteenDay,
        title: _titleCtrl.text.trim(),
        periodLabel:
            '${ReportingDateUtils.isoDate(_startDate)} to ${ReportingDateUtils.isoDate(_endDate)}',
        projectName: projectName,
        siteName: siteName,
        preparedBy: state.user?.fullName ?? widget.persona.title,
        status: '${widget.existingReport?['status'] ?? 'draft'}',
        summary: _summaryCtrl.text.trim(),
        aggregated: agg,
        canViewLabour: perms.canViewLabour,
        extraRows: [
          if (_correctiveCtrl.text.trim().isNotEmpty)
            ['Corrective Actions', _correctiveCtrl.text.trim()],
          if (_nextPlanCtrl.text.trim().isNotEmpty)
            ['Next Period Plan', _nextPlanCtrl.text.trim()],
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
    _nextPlanCtrl.dispose();
    _complianceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final perms = ReportingPermissions.resolve(state, widget.persona);
    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();
    final days = ReportingDateUtils.inclusiveCalendarDays(_startDate, _endDate);
    final orgName = state.organizationName;

    return LiteScaffold(
      persona: widget.persona,
      title: '14 Days Report',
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
            title: '14 Days Report',
            description:
                'Organization: $orgName · Continuous 14-calendar-day site report workflow.',
          ),
          const SizedBox(height: 12),
          ReportingSectionCard(
            title: 'A. 14-Day Period & Scope',
            subtitle:
                'Organization: $orgName · Prepared by: ${state.user?.fullName ?? widget.persona.title}',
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
                TextField(
                  controller: _titleCtrl,
                  onChanged: (_) => _persistDraft(),
                  decoration: const InputDecoration(
                    labelText: 'Report Title *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                IrisSecondaryButton(
                  label:
                      'Period: ${ReportingDateUtils.isoDate(_startDate)} → ${ReportingDateUtils.isoDate(_endDate)} ($days calendar days)',
                  icon: Icons.date_range_outlined,
                  expanded: true,
                  onPressed: _pickStartDate,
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
            _FourteenDayAggregatedSections(
              data: _aggregated!,
              canViewLabour: perms.canViewLabour,
            ),
            const SizedBox(height: 12),
            ReportingSectionCard(
              title: 'B. Remarks, Corrective Actions & Next Plan',
              child: Column(
                children: [
                  TextField(
                    controller: _summaryCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Work Progress Summary *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _correctiveCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Corrective Actions',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nextPlanCtrl,
                    onChanged: (_) => _persistDraft(),
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Next 14-Day Work Plan',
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
                  label: _saving ? 'Submitting…' : 'Submit 14-Day Report',
                  onPressed: _saving ? null : () => _saveOrSubmit(submit: true),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FourteenDayAggregatedSections extends StatelessWidget {
  const _FourteenDayAggregatedSections({
    required this.data,
    required this.canViewLabour,
  });

  final AggregatedReportData data;
  final bool canViewLabour;

  @override
  Widget build(BuildContext context) {
    return ReportingSectionCard(
      title: 'C. Aggregated 14-Day Backend Summary',
      subtitle:
          '${data.calendarDays} calendar days · ${data.workingDaysRepresented} working day(s) with records',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kv(
            'Planned vs Actual Progress',
            '${data.plannedProgressPct.toStringAsFixed(1)}% vs ${data.actualProgressPct.toStringAsFixed(1)}%',
          ),
          _kv('Completed Activities', '${data.completedActivities.length}'),
          _kv('Pending Activities', '${data.pendingActivities.length}'),
          _kv(
            'Cement Stock (bags)',
            'Open ${data.cementOpening.toStringAsFixed(1)} · Rec ${data.cementReceived.toStringAsFixed(1)} · Used ${data.cementUsed.toStringAsFixed(1)} · Close ${data.cementClosing.toStringAsFixed(1)}',
          ),
          _kv('Catalogue Materials', '${data.materialsCount}'),
          if (canViewLabour)
            _kv('Manpower Summary', '${data.totalManDays} man-days')
          else
            _kv('Manpower Summary', 'Restricted by role permissions'),
          _kv(
            'Quality Inspections',
            '${data.qualityTotal} (${data.qualityPassed} passed, ${data.qualityFailed} failed)',
          ),
          _kv('Safety Observations', '${data.safetyObservations}'),
          _kv(
            'Issues & Delays',
            '${data.openIssues} open · ${data.resolvedIssues} resolved',
          ),
          _kv(
            'Site Photos & Documents',
            '${data.photoCount} photo(s) · ${data.documentsCount} doc(s)',
          ),
          if (data.dailySummaries.isNotEmpty) ...[
            const Divider(height: 16),
            const Text(
              'Daily Log Coverage',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            for (final entry in data.dailySummaries.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '${entry.key}: ${entry.value}',
                  style: AppTokens.caption,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 4, child: Text(k, style: AppTokens.caption)),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Text(
            v,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
