import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/models/overview_records.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

typedef RecordInspectionFn = Future<bool> Function(
  String siteId, {
  required String category,
  required String result,
  required String observations,
  String correctiveAction,
  String? projectId,
  String area,
  String inspector,
});

typedef UpdateInspectionFn = Future<bool> Function(
  String siteId,
  String inspectionId, {
  required String category,
  required String result,
  required String observations,
  String correctiveAction,
  String area,
});

/// Manual Check & Field Verification Workflow backed by `/sites/:siteId/inspections`.
/// Operates independently of AI (`lite_500` has 0 AI credits).
class ManualCheckScreen extends StatefulWidget {
  const ManualCheckScreen({
    super.key,
    required this.persona,
    this.initialCategory,
    @visibleForTesting this.onRecordInspection,
    @visibleForTesting this.onUpdateInspection,
    @visibleForTesting this.onRefreshInspections,
  });

  final LitePersona persona;
  final String? initialCategory;
  final RecordInspectionFn? onRecordInspection;
  final UpdateInspectionFn? onUpdateInspection;
  final Future<void> Function()? onRefreshInspections;

  @override
  State<ManualCheckScreen> createState() => _ManualCheckScreenState();
}

class _ManualCheckScreenState extends State<ManualCheckScreen> {
  static const List<String> _categories = [
    'Quality / Concrete',
    'Reinforcement & Cover',
    'Formwork & Shuttering',
    'Safety & HSE',
    'Electrical',
    'Plumbing',
    'Waterproofing',
    'Masonry & Plastering',
    'Drawings & Revisions',
    'Material Quality',
    'Quantity / Measurement Check',
    'Other Manual Check',
  ];

  static const List<({String value, String label})> _results = [
    (value: 'passed', label: 'Pass (Verified)'),
    (value: 'conditional', label: 'Conditional / Pending'),
    (value: 'failed', label: 'Fail (Non-Compliant)'),
  ];

  String? _projectId;
  String? _siteId;
  late String _category = _categories.contains(widget.initialCategory)
      ? widget.initialCategory!
      : _categories.first;
  String _result = 'conditional';
  String? _editingInspectionId;

  final _areaCtrl = TextEditingController();
  final _observationsCtrl = TextEditingController();
  final _correctiveCtrl = TextEditingController();

  bool _loadingScope = false;
  bool _submitting = false;
  String? _error;

  bool _canView(AppState state) {
    final rbac = state.rbac;
    if (rbac.explicitPermissions.isNotEmpty) {
      return rbac.canAny(const [
        AppPermission.qaqcNcrView,
        AppPermission.qaqcInspectionCreate,
        AppPermission.safetyAuditView,
        AppPermission.safetyAuditCreate,
      ]);
    }
    return widget.persona != LitePersona.accountsManager;
  }

  bool _canCreateOrEdit(AppState state) {
    final rbac = state.rbac;
    if (rbac.explicitPermissions.isNotEmpty) {
      return rbac.canAny(const [
        AppPermission.qaqcInspectionCreate,
        AppPermission.safetyAuditCreate,
      ]);
    }
    return widget.persona == LitePersona.organizationAdmin ||
        widget.persona == LitePersona.projectManager ||
        widget.persona == LitePersona.siteEngineer;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initScope());
  }

  Future<void> _initScope() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    if (state.projects.isEmpty || state.sites.isEmpty) {
      setState(() => _loadingScope = true);
      try {
        if (widget.onRefreshInspections != null) {
          await widget.onRefreshInspections!();
        } else {
          await state.fetchLiveData(silent: true, liteOnly: true);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    final p =
        state.selectedProject ??
        (state.projects.isNotEmpty ? state.projects.first : null);
    final projId = p?.id;
    final sites = state.sites.where((s) => s.projectId == projId).toList();
    setState(() {
      _projectId = projId;
      _siteId = sites.isNotEmpty ? sites.first.id : null;
      _loadingScope = false;
    });
  }

  Future<void> _refresh() async {
    setState(() => _error = null);
    try {
      if (widget.onRefreshInspections != null) {
        await widget.onRefreshInspections!();
      } else {
        await context.read<AppState>().fetchLiveData(force: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to refresh checks: $e');
    }
  }

  void _startEdit(InspectionRecord rec) {
    setState(() {
      _editingInspectionId = rec.id;
      if (rec.projectId.isNotEmpty) _projectId = rec.projectId;
      if (rec.siteId.isNotEmpty) _siteId = rec.siteId;
      _category = _categories.contains(rec.category)
          ? rec.category
          : _categories.first;
      _result = ApiService.mapInspectionResult(rec.result);
      if (!_results.any((r) => r.value == _result)) {
        _result = 'conditional';
      }
      _areaCtrl.text = rec.area;
      _observationsCtrl.text = rec.observations;
      _correctiveCtrl.text = rec.correctiveAction;
      _error = null;
    });
  }

  void _clearForm() {
    setState(() {
      _editingInspectionId = null;
      _result = 'conditional';
      _areaCtrl.clear();
      _observationsCtrl.clear();
      _correctiveCtrl.clear();
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final state = context.read<AppState>();
    if (!_canCreateOrEdit(state)) {
      setState(() => _error = 'You do not have permission to record checks.');
      return;
    }
    final projectId = _projectId ?? '';
    final siteId = _siteId ?? '';
    if (projectId.isEmpty) {
      setState(() => _error = 'Select a Zone before saving a manual check.');
      return;
    }
    if (siteId.isEmpty) {
      setState(() => _error = 'Select a Site before saving a manual check.');
      return;
    }
    final observations = _observationsCtrl.text.trim();
    if (observations.isEmpty) {
      setState(() => _error = 'Manual observations are required.');
      return;
    }
    final corrective = _correctiveCtrl.text.trim();
    if (_result == 'failed' && corrective.isEmpty) {
      setState(
        () => _error =
            'Corrective action is required when marking a check as Fail.',
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final api = ApiService();
      bool ok;
      if (_editingInspectionId != null && _editingInspectionId!.isNotEmpty) {
        final updater = widget.onUpdateInspection ?? api.updateSiteInspection;
        ok = await updater(
          siteId,
          _editingInspectionId!,
          category: _category,
          result: _result,
          observations: observations,
          correctiveAction: corrective,
          area: _areaCtrl.text.trim(),
        );
      } else {
        final recorder = widget.onRecordInspection ?? api.recordSiteInspection;
        ok = await recorder(
          siteId,
          category: _category,
          result: _result,
          observations: observations,
          correctiveAction: corrective,
          projectId: projectId,
          area: _areaCtrl.text.trim(),
          inspector: state.user?.fullName ?? widget.persona.title,
        );
      }

      if (!ok) {
        final msg =
            api.lastMutationError ??
            'Backend refused or could not save the manual check.';
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _error = msg;
        });
        return;
      }

      await _refresh();
      if (!mounted) return;
      _clearForm();
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Manual check saved to backend.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Error saving manual check: $e';
      });
    }
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _observationsCtrl.dispose();
    _correctiveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_canView(state)) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Manual Check',
        showBackButton: true,
        body: const LiteStateView.error(
          'Manual Check is not available for your current role permissions.',
        ),
      );
    }

    final canEdit = _canCreateOrEdit(state);
    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();
    final scopedChecks = state.inspections.where((i) {
      if (_projectId != null &&
          _projectId!.isNotEmpty &&
          i.projectId.isNotEmpty &&
          i.projectId != _projectId) {
        return false;
      }
      if (_siteId != null &&
          _siteId!.isNotEmpty &&
          i.siteId.isNotEmpty &&
          i.siteId != _siteId) {
        return false;
      }
      return true;
    }).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Manual Check',
      showBackButton: true,
      onRefresh: _refresh,
      body: _loadingScope
          ? const LiteStateView.loading()
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Manual Verification (Non-AI · ${LitePlan.aiCredits} AI credits used · Persisted to Site Inspections)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (projects.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'No authorized zones loaded.',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                        TextButton(
                          onPressed: _initScope,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey('zone_${_projectId ?? 'none'}'),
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
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: ValueKey('site_${_siteId ?? 'none'}'),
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
                    onChanged: (v) => setState(() => _siteId = v),
                  ),
                ],
                if (canEdit) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editingInspectionId != null
                              ? 'Update Manual Check'
                              : 'New Manual Check',
                          style: AppTokens.h2,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('cat_$_category'),
                          initialValue: _category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Check Category *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final c in _categories)
                              DropdownMenuItem(value: c, child: Text(c)),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _category = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('res_$_result'),
                          initialValue: _result,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Verification Result *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final r in _results)
                              DropdownMenuItem(
                                value: r.value,
                                child: Text(r.label),
                              ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _result = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _areaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Location / Area (optional)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _observationsCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Manual Observations *',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _correctiveCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: _result == 'failed'
                                ? 'Corrective Action *'
                                : 'Corrective Action (optional)',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (_editingInspectionId != null)
                              OutlinedButton(
                                onPressed: _submitting ? null : _clearForm,
                                child: const Text('Cancel Edit'),
                              ),
                            FilledButton(
                              onPressed: _submitting ? null : _submit,
                              child: Text(
                                _submitting
                                    ? 'Saving…'
                                    : (_editingInspectionId != null
                                          ? 'Update Check'
                                          : 'Save Manual Check'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Saved Manual Checks (${scopedChecks.length})',
                  style: AppTokens.h2,
                ),
                const SizedBox(height: 8),
                if (scopedChecks.isEmpty)
                  const LiteStateView.empty(
                    'No manual checks recorded for this scope yet.',
                  )
                else
                  for (final rec in scopedChecks) ...[
                    _ManualCheckHistoryCard(
                      record: rec,
                      canEdit: canEdit,
                      onEdit: () => _startEdit(rec),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
    );
  }
}

class _ManualCheckHistoryCard extends StatelessWidget {
  const _ManualCheckHistoryCard({
    required this.record,
    required this.canEdit,
    required this.onEdit,
  });

  final InspectionRecord record;
  final bool canEdit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final norm = ApiService.mapInspectionResult(record.result);
    final Color color = switch (norm) {
      'passed' => AppColors.success,
      'failed' => AppColors.danger,
      _ => AppColors.warning,
    };
    final date = record.inspectedAt ?? record.createdAt;
    final dateStr = date == null
        ? '—'
        : DateFormat('dd MMM yyyy, HH:mm').format(date);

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
          Row(
            children: [
              Expanded(
                child: Text(
                  record.category.isEmpty ? 'Manual Check' : record.category,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: color),
                ),
                child: Text(
                  norm.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Source: Manual Verification · $dateStr${record.inspector.isNotEmpty ? ' · ${record.inspector}' : ''}',
            style: AppTokens.caption,
          ),
          if (record.observations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(record.observations, style: AppTokens.body),
          ],
          if (record.correctiveAction.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Action: ${record.correctiveAction}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (canEdit) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
