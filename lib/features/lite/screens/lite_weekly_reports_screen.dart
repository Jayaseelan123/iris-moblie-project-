import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../reporting/enterprise_report_screen.dart';
import '../reporting/fourteen_day_report_screen.dart';
import '../reporting/monthly_report_screen.dart';
import '../reporting/reporting_models.dart';
import '../weekly_reports/weekly_report_wizard_screen.dart';

class LiteWeeklyReportsScreen extends StatefulWidget {
  const LiteWeeklyReportsScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialReports,
    @visibleForTesting this.api,
    @visibleForTesting this.isOnlineOverride,
  });

  final LitePersona persona;
  final List<Map<String, dynamic>>? initialReports;
  final LiteApi? api;
  final bool? isOnlineOverride;

  @override
  State<LiteWeeklyReportsScreen> createState() =>
      _LiteWeeklyReportsScreenState();
}

class _LiteWeeklyReportsScreenState extends State<LiteWeeklyReportsScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _actionError;
  List<Map<String, dynamic>> _reports = const [];
  Map<String, dynamic>? _selectedReport;
  String? _lastProjectId;

  bool get _isOrgAdmin => widget.persona == LitePersona.organizationAdmin;

  bool get _canEdit =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.projectManager;

  bool get _canAcknowledge =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.accountsManager ||
      widget.persona == LitePersona.projectManager;

  @override
  void initState() {
    super.initState();
    if (widget.initialReports != null) {
      _reports = List<Map<String, dynamic>>.from(widget.initialReports!);
      _loading = false;
    } else {
      _load();
    }
  }

  Project? _activeProject(AppState state) {
    if (state.projects.isEmpty) return null;
    final selected = state.selectedProject;
    if (selected != null && state.projects.any((p) => p.id == selected.id)) {
      return selected;
    }
    return state.projects.first;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _actionError = null;
    });
    try {
      final state = context.read<AppState>();
      final projects = state.projects;
      final all = <Map<String, dynamic>>[];

      if (_isOrgAdmin) {
        final activeProj = _activeProject(state);
        if (activeProj != null) {
          _lastProjectId = activeProj.id;
          final rows = await _api.weeklyReports(activeProj.id);
          for (final row in rows) {
            all.add({
              ...row,
              'project_id': row['project_id'] ?? activeProj.id,
              'project_name': row['project_name'] ?? activeProj.name,
            });
          }
        }
      } else {
        for (final project in projects.take(8)) {
          final rows = await _api.weeklyReports(project.id);
          for (final row in rows) {
            all.add({
              ...row,
              'project_id': row['project_id'] ?? project.id,
              'project_name': row['project_name'] ?? project.name,
            });
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _reports = all;
        if (_selectedReport != null) {
          final selId =
              '${_selectedReport!['id'] ?? _selectedReport!['report_id'] ?? ''}';
          final match = all
              .where((r) => '${r['id'] ?? r['report_id'] ?? ''}' == selId)
              .toList();
          _selectedReport = match.isNotEmpty ? match.first : null;
        }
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

  Future<void> _compileWeeklyReport() async {
    if (_busy || !_canEdit) return;
    final state = context.read<AppState>();
    final project = _activeProject(state);
    if (project == null) {
      setState(() => _actionError = 'No Zone available for compilation.');
      return;
    }

    final projectSites = state.sites
        .where((s) => s.projectId == project.id)
        .toList();
    if (projectSites.isEmpty) {
      setState(() {
        _actionError =
            'No site found under "${project.name}". Add a site in Zones & Sites before compiling a weekly report.';
      });
      return;
    }

    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final weekStartStr = monday.toIso8601String().split('T').first;
    final weekEndStr = sunday.toIso8601String().split('T').first;

    final result = await showDialog<({String siteId, String summary})>(
      context: context,
      builder: (_) => _CompileWeeklyReportDialog(
        projectName: project.name,
        weekStartStr: weekStartStr,
        weekEndStr: weekEndStr,
        sites: projectSites,
      ),
    );
    if (result == null) return;

    final online =
        widget.isOnlineOverride ?? await NetworkMonitor().checkOnline();
    if (!online) {
      if (!mounted) return;
      setState(() {
        _actionError =
            'Offline — cannot compile or submit a weekly report while offline.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      await _api.createWeeklyReport(project.id, {
        'siteId': result.siteId,
        'title': 'Weekly Report ($weekStartStr – $weekEndStr)',
        'summary': result.summary,
        'status': 'draft',
        'weekStartDate': weekStartStr,
        'weekEndDate': weekEndStr,
      }, clientEventId: eventId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weekly report compiled from backend.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionError = AppFailure.fromAny(e).userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createDraft() async {
    final state = context.read<AppState>();
    final project = _activeProject(state);
    if (project == null) {
      setState(() => _error = 'No Zone available for a weekly report.');
      return;
    }
    final projectSites = state.sites
        .where((s) => s.projectId == project.id)
        .toList();
    if (projectSites.isEmpty) {
      setState(() {
        _actionError =
            'No site found under "${project.name}". Add a site in zones & Sites first.';
      });
      return;
    }
    final titleController = TextEditingController(
      text:
          'Weekly report ${DateTime.now().toIso8601String().split('T').first}',
    );
    final summaryController = TextEditingController();
    final draft = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Draft weekly report'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: summaryController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Summary'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (titleController.text.trim().isEmpty) return;
              Navigator.pop(ctx, {
                'projectId': project.id,
                'siteId': projectSites.first.id,
                'title': titleController.text.trim(),
                'summary': summaryController.text.trim(),
                'status': 'draft',
              });
            },
            child: const Text('Create draft'),
          ),
        ],
      ),
    );
    if (draft == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      final weekStartStr = monday.toIso8601String().split('T').first;
      final weekEndStr = sunday.toIso8601String().split('T').first;
      final eventId = LiteOfflineStore.instance.newClientEventId();
      await _api.createWeeklyReport('${draft['projectId']}', {
        'siteId': draft['siteId'],
        'title': draft['title'],
        'summary': draft['summary'],
        'status': 'draft',
        'weekStartDate': weekStartStr,
        'weekEndDate': weekEndStr,
      }, clientEventId: eventId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft weekly report created.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = AppFailure.fromAny(e).userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openWizard({Map<String, dynamic>? existingReport}) async {
    final type = existingReport != null
        ? ReportingType.fromReport(existingReport)
        : ReportingType.weekly;
    final Widget target = switch (type) {
      ReportingType.fourteenDay => FourteenDayReportScreen(
        persona: widget.persona,
        existingReport: existingReport,
        api: _api,
      ),
      ReportingType.monthly => MonthlyReportScreen(
        persona: widget.persona,
        existingReport: existingReport,
        api: _api,
      ),
      _ => WeeklyReportWizardScreen(
        persona: widget.persona,
        existingReport: existingReport,
        existingReports: _reports,
        api: _api,
      ),
    };
    final result = await Navigator.of(context)
        .push<bool>(MaterialPageRoute<bool>(builder: (_) => target));
    if (result == true && mounted) {
      await _load();
    }
  }

  Future<void> _openFourteenDayReport() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            FourteenDayReportScreen(persona: widget.persona, api: _api),
      ),
    );
    if (result == true && mounted) await _load();
  }

  Future<void> _openMonthlyReport() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MonthlyReportScreen(persona: widget.persona, api: _api),
      ),
    );
    if (result == true && mounted) await _load();
  }

  Future<void> _openEnterpriseReport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            EnterpriseReportScreen(persona: widget.persona, api: _api),
      ),
    );
  }

  Future<void> _transition(Map<String, dynamic> report, String action) async {
    if (action == 'edit') {
      await _openWizard(existingReport: report);
      return;
    }
    if (_busy) return;
    final selectedProjectId = context.read<AppState>().selectedProject?.id;
    final projectId =
        '${report['project_id'] ?? report['projectId'] ?? selectedProjectId ?? ''}';
    final reportId = '${report['id'] ?? report['report_id'] ?? ''}';
    if (projectId.isEmpty || reportId.isEmpty) {
      setState(() {
        _actionError = 'Report identifiers missing from server payload.';
        if (!_isOrgAdmin) _error = _actionError;
      });
      return;
    }
    setState(() {
      _busy = true;
      _actionError = null;
      if (!_isOrgAdmin) _error = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      if (action == 'submit') {
        await _api.submitWeeklyReport(
          projectId,
          reportId,
          clientEventId: eventId,
        );
      } else if (action == 'acknowledge') {
        await _api.acknowledgeWeeklyReport(
          projectId,
          reportId,
          clientEventId: eventId,
        );
      } else {
        await _api.updateWeeklyReport(projectId, reportId, {
          'action': action,
          'status': action,
        }, clientEventId: eventId);
      }
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Report $action confirmed.')));
    } catch (e) {
      if (!mounted) return;
      final msg = AppFailure.fromAny(e).userMessage;
      setState(() {
        _actionError = msg;
        if (!_isOrgAdmin) _error = msg;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _selectReport(Map<String, dynamic> report, bool isWide) {
    setState(() => _selectedReport = report);
    if (!isWide) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.82,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Reports'),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _OrgAdminReportDetailPanel(
                      report: report,
                      busy: _busy,
                      canEdit: _canEdit,
                      canAcknowledge: _canAcknowledge,
                      onTransition: (action) {
                        Navigator.of(ctx).pop();
                        _transition(report, action);
                      },
                      onEditDraft: () {
                        Navigator.of(ctx).pop();
                        _openWizard(existingReport: report);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOrgAdmin) {
      return _buildOrgAdminWeeklyReports(context);
    }
    return _buildStandardWeeklyReports(context);
  }

  Widget _buildOrgAdminWeeklyReports(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final activeProject = _activeProject(state);

    if (widget.initialReports == null &&
        activeProject != null &&
        _lastProjectId != null &&
        _lastProjectId != activeProject.id &&
        !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return LiteScaffold(
      persona: widget.persona,
      title: 'Weekly Site Reports',
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _reports.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                return ListView(
                  padding: const EdgeInsets.all(AppTokens.md),
                  children: [
                    // 2. Page Header
                    const Text(
                      'PM → Accounts Handoff · Zero Currency',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Weekly Site Reports',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Auto-summed 7-day 14-trade man-days, cement reconciliation, and site photo totals.',
                      style: AppTokens.caption,
                    ),
                    const SizedBox(height: 14),

                    // 3. Project Selection & 4. Compile Weekly Report Action
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        if (projects.isEmpty)
                          const Text(
                            'No active Zone selected',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          )
                        else if (projects.length == 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.folder_outlined,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    activeProject!.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          SizedBox(
                            width: isWide ? 280 : double.infinity,
                            child: DropdownButtonFormField<String>(
                              initialValue: activeProject?.id,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Zone',
                                border: OutlineInputBorder(),
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              items: [
                                for (final p in projects)
                                  DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      p.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (projId) {
                                if (projId == null) return;
                                final target = projects.firstWhere(
                                  (p) => p.id == projId,
                                );
                                state.selectProject(target);
                                setState(() => _selectedReport = null);
                                _load();
                              },
                            ),
                          ),
                        if (_canEdit)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _busy || activeProject == null
                                    ? null
                                    : () => _openWizard(),
                                icon: const Icon(Icons.post_add_outlined),
                                label: const Text('+ Step-by-Step Report'),
                              ),
                              FilledButton.icon(
                                onPressed: _busy || activeProject == null
                                    ? null
                                    : _compileWeeklyReport,
                                icon: const Icon(Icons.note_add_outlined),
                                label: Text(
                                  _busy
                                      ? 'Compiling…'
                                      : '+ Compile Weekly Report',
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    if (_actionError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Text(
                          _actionError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ReportingWorkflowHub(
                      canEdit: _canEdit,
                      canViewEnterprise: ReportingPermissions.resolve(
                        state,
                        widget.persona,
                      ).canViewEnterprise,
                      onWeekly: () => _openWizard(),
                      onFourteenDay: _openFourteenDayReport,
                      onMonthly: _openMonthlyReport,
                      onEnterprise: _openEnterpriseReport,
                    ),
                    const SizedBox(height: 16),

                    // 5. Reports Section & 6. Weekly Report Details
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildReportsSection(isWide: true),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: _selectedReport == null
                                ? const _EmptyReportSelectionCard()
                                : _OrgAdminReportDetailPanel(
                                    report: _selectedReport!,
                                    busy: _busy,
                                    canEdit: _canEdit,
                                    canAcknowledge: _canAcknowledge,
                                    onTransition: (action) =>
                                        _transition(_selectedReport!, action),
                                    onEditDraft: () => _openWizard(
                                      existingReport: _selectedReport!,
                                    ),
                                  ),
                          ),
                        ],
                      )
                    else ...[
                      _buildReportsSection(isWide: false),
                      const SizedBox(height: 14),
                      const _EmptyReportSelectionCard(),
                    ],
                  ],
                );
              },
            ),
    );
  }

  Widget _buildReportsSection({required bool isWide}) {
    final summary = ReportStatusSummary.fromReports(_reports);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reports (${_reports.length})', style: AppTokens.h2),
          const SizedBox(height: 4),
          const Text(
            'Sequential WR/YYYY-YY/NNNN register',
            style: AppTokens.caption,
          ),
          if (_reports.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatusSummaryChip(
                  label: 'Total: ${summary.total}',
                  color: AppColors.primary,
                ),
                _StatusSummaryChip(
                  label: 'Draft: ${summary.draft}',
                  color: AppColors.textSecondary,
                ),
                _StatusSummaryChip(
                  label: 'Submitted: ${summary.submitted}',
                  color: AppColors.warning,
                ),
                if (summary.pendingReview > 0)
                  _StatusSummaryChip(
                    label: 'Pending Review: ${summary.pendingReview}',
                    color: AppColors.inProgress,
                  ),
                _StatusSummaryChip(
                  label: 'Acknowledged: ${summary.acknowledged}',
                  color: AppColors.success,
                ),
                if (summary.rejected > 0)
                  _StatusSummaryChip(
                    label: 'Rejected: ${summary.rejected}',
                    color: AppColors.danger,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (_reports.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No weekly reports compiled for this zone yet.',
                textAlign: TextAlign.center,
                style: AppTokens.caption,
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < _reports.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _OrgAdminReportCard(
                    report: _reports[i],
                    selected:
                        _selectedReport != null &&
                        '${_selectedReport!['id'] ?? _selectedReport!['report_id']}' ==
                            '${_reports[i]['id'] ?? _reports[i]['report_id']}',
                    onTap: () => _selectReport(_reports[i], isWide),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStandardWeeklyReports(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Weekly Reports',
      onRefresh: _load,
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(
              heroTag: 'lite_weekly_reports_fab',
              onPressed: _busy ? null : _createDraft,
              icon: const Icon(Icons.note_add_outlined),
              label: const Text('Draft'),
            )
          : null,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _reports.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : _reports.isEmpty
          ? const LiteStateView.empty('No weekly reports returned.')
          : ListView.separated(
              padding: const EdgeInsets.all(AppTokens.md),
              itemCount: _reports.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final r = _reports[index];
                final title =
                    '${r['title'] ?? r['week_label'] ?? r['period'] ?? 'Weekly report'}';
                final status = '${r['status'] ?? '—'}'.toLowerCase();
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${r['project_name'] ?? ''} · $status',
                        style: AppTokens.caption,
                      ),
                      if (_error != null && index == 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (_canEdit && (status == 'draft' || status == '—'))
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _transition(r, 'submit'),
                              child: const Text('Submit'),
                            ),
                          if (_canEdit && status == 'draft')
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => _transition(r, 'edit'),
                              child: const Text('Edit'),
                            ),
                          if (_canAcknowledge &&
                              (status == 'submitted' || status == 'pending'))
                            FilledButton.tonal(
                              onPressed: _busy
                                  ? null
                                  : () => _transition(r, 'acknowledge'),
                              child: const Text('Acknowledge'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _OrgAdminReportCard extends StatelessWidget {
  const _OrgAdminReportCard({
    required this.report,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> report;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final registerNo =
        '${report['report_number'] ?? report['register_number'] ?? report['wr_number'] ?? report['reportNumber'] ?? report['code'] ?? ''}'
            .trim();
    final period =
        '${report['period'] ?? report['week_label'] ?? '${report['week_start'] ?? ''} – ${report['week_end'] ?? ''}'.trim()}';
    final status = '${report['status'] ?? 'DRAFT'}'.toUpperCase();
    final statusColor = status == 'ACKNOWLEDGED'
        ? AppColors.success
        : (status == 'SUBMITTED' || status == 'PENDING'
              ? AppColors.amberDark
              : AppColors.primary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.05)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    registerNo.isNotEmpty
                        ? registerNo
                        : '${report['title'] ?? 'Weekly Report'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            if (period.isNotEmpty && period != '–') ...[
              const SizedBox(height: 4),
              Text('Period: $period', style: AppTokens.caption),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyReportSelectionCard extends StatelessWidget {
  const _EmptyReportSelectionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.assignment_outlined, color: AppColors.textMuted, size: 28),
          SizedBox(height: 8),
          Text(
            'Select a weekly report to review trade man-days and cement totals.',
            textAlign: TextAlign.center,
            style: AppTokens.caption,
          ),
        ],
      ),
    );
  }
}

class _StatusSummaryChip extends StatelessWidget {
  const _StatusSummaryChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _OrgAdminReportDetailPanel extends StatelessWidget {
  const _OrgAdminReportDetailPanel({
    required this.report,
    required this.busy,
    required this.canEdit,
    required this.canAcknowledge,
    required this.onTransition,
    this.onEditDraft,
  });

  final Map<String, dynamic> report;
  final bool busy;
  final bool canEdit;
  final bool canAcknowledge;
  final ValueChanged<String> onTransition;
  final VoidCallback? onEditDraft;

  int _intVal(dynamic v) => (num.tryParse('${v ?? 0}') ?? 0).round();

  @override
  Widget build(BuildContext context) {
    final registerNo =
        '${report['report_number'] ?? report['register_number'] ?? report['wr_number'] ?? report['reportNumber'] ?? report['code'] ?? '—'}';
    final period =
        '${report['period'] ?? report['week_label'] ?? '${report['week_start'] ?? ''} to ${report['week_end'] ?? ''}'.trim()}';
    final status = '${report['status'] ?? 'draft'}'.toLowerCase();

    final tradesRaw =
        report['trades'] ??
        report['trade_man_days'] ??
        report['man_days'] ??
        const {};
    final tradesMap = tradesRaw is Map ? tradesRaw : const {};
    var totalManDays = 0;
    final tradeRows = <MapEntry<String, int>>[];
    for (final trade in LiteHeadcountTrades.trades) {
      final count = _intVal(
        tradesMap[trade] ??
            tradesMap[trade.toLowerCase()] ??
            tradesMap[trade.replaceAll(' ', '_').toLowerCase()],
      );
      totalManDays += count;
      tradeRows.add(MapEntry(trade, count));
    }

    final cementRaw = report['cement'] ?? report['cement_reconciliation'];
    final cementMap = cementRaw is Map ? cementRaw : report;
    final opening = _intVal(
      cementMap['opening'] ??
          cementMap['cement_opening'] ??
          cementMap['opening_balance'],
    );
    final received = _intVal(
      cementMap['received'] ??
          cementMap['cement_received'] ??
          cementMap['received_qty'],
    );
    final used = _intVal(
      cementMap['used'] ?? cementMap['cement_used'] ?? cementMap['used_qty'],
    );
    final closing = (opening + received - used).clamp(0, 1 << 30);

    final photoTotal = _intVal(
      report['verified_photo_count'] ??
          report['photo_count'] ??
          report['site_photos_count'] ??
          report['photos_count'],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(registerNo, style: AppTokens.h2),
          if (period.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('7-Day Period: $period', style: AppTokens.caption),
          ],
          const SizedBox(height: 12),

          // A. Seven-Day Trade Man-Days
          Row(
            children: [
              const Expanded(
                child: Text(
                  '7-Day 14-Trade Man-Days',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Total: $totalManDays',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final entry in tradeRows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(entry.key, style: AppTokens.caption),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),

          // B. Cement Reconciliation
          const Text(
            'Cement Reconciliation',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'Closing Stock = Opening Stock + Received − Used',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 6),
          Text(
            'Opening: $opening bags · Received: $received bags · Used: $used bags · Closing: $closing bags',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Divider(height: 20),

          // C. Site Photo Totals
          const Text(
            'Site Photo Totals',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '$photoTotal verified live-camera GPS photo(s)',
            style: AppTokens.body,
          ),
          const SizedBox(height: 14),

          // PM -> Accounts Handoff Actions
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canEdit &&
                  (status == 'draft' || status == '—') &&
                  onEditDraft != null)
                OutlinedButton.icon(
                  onPressed: busy ? null : onEditDraft,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit Draft'),
                ),
              if (canEdit && (status == 'draft' || status == '—'))
                FilledButton(
                  onPressed: busy ? null : () => onTransition('submit'),
                  child: const Text('Submit to Accounts'),
                ),
              if (canAcknowledge &&
                  (status == 'submitted' || status == 'pending'))
                FilledButton.tonal(
                  onPressed: busy ? null : () => onTransition('acknowledge'),
                  child: const Text('Acknowledge Handoff'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompileWeeklyReportDialog extends StatefulWidget {
  const _CompileWeeklyReportDialog({
    required this.projectName,
    required this.weekStartStr,
    required this.weekEndStr,
    required this.sites,
  });

  final String projectName;
  final String weekStartStr;
  final String weekEndStr;
  final List<SiteItem> sites;

  @override
  State<_CompileWeeklyReportDialog> createState() =>
      _CompileWeeklyReportDialogState();
}

class _CompileWeeklyReportDialogState
    extends State<_CompileWeeklyReportDialog> {
  final _summaryController = TextEditingController();
  late String _selectedSiteId = widget.sites.first.id;

  @override
  void dispose() {
    _summaryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Compile Weekly Report'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Zone: ${widget.projectName}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '7-day period: ${widget.weekStartStr} to ${widget.weekEndStr}',
              style: AppTokens.caption,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _selectedSiteId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Site *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final s in widget.sites)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _selectedSiteId = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _summaryController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Operational Summary (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((
            siteId: _selectedSiteId,
            summary: _summaryController.text.trim(),
          )),
          child: const Text('Compile Report'),
        ),
      ],
    );
  }
}

class _ReportingWorkflowHub extends StatelessWidget {
  const _ReportingWorkflowHub({
    required this.canEdit,
    required this.canViewEnterprise,
    required this.onWeekly,
    required this.onFourteenDay,
    required this.onMonthly,
    required this.onEnterprise,
  });

  final bool canEdit;
  final bool canViewEnterprise;
  final VoidCallback onWeekly;
  final VoidCallback onFourteenDay;
  final VoidCallback onMonthly;
  final VoidCallback onEnterprise;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reporting Workflows',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: onWeekly,
                  icon: const Icon(Icons.view_week_outlined, size: 18),
                  label: const Text('Weekly Report'),
                ),
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: onFourteenDay,
                  icon: const Icon(Icons.date_range_outlined, size: 18),
                  label: const Text('14 Days Report'),
                ),
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: onMonthly,
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: const Text('Monthly Report'),
                ),
              if (canViewEnterprise)
                FilledButton.tonalIcon(
                  onPressed: onEnterprise,
                  icon: const Icon(Icons.apartment_outlined, size: 18),
                  label: const Text('Enterprise Report'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
