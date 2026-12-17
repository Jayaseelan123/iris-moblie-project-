import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../../ai_brain/ask_iris_screen.dart';
import '../overview/all_modules_overview_catalog.dart';
import '../reporting/enterprise_report_screen.dart';
import '../reporting/fourteen_day_report_screen.dart';
import '../reporting/monthly_report_screen.dart';
import '../widgets/lite_module_assistant.dart';
import 'lite_manual_check_screen.dart';

class LiteOverviewScreen extends StatefulWidget {
  const LiteOverviewScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.api,
    @visibleForTesting this.initialOverview,
  });

  final LitePersona persona;
  final LiteApi? api;
  final Map<String, dynamic>? initialOverview;

  @override
  State<LiteOverviewScreen> createState() => _LiteOverviewScreenState();
}

class _LiteOverviewScreenState extends State<LiteOverviewScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _overview = const {};
  ModuleAuditStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    if (widget.initialOverview != null) {
      _overview = widget.initialOverview!;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final orgId = context.read<AppState>().user?.organizationId;
      final data = await _api.overview(organizationId: orgId);
      if (!mounted) return;
      final sanitized = widget.persona.canAccessFinance
          ? data
          : (Map<String, dynamic>.from(data)..removeWhere((key, _) {
              final k = key.toLowerCase();
              return k.contains('bill') ||
                  k.contains('finance') ||
                  k.contains('invoice') ||
                  k.contains('payment') ||
                  k.contains('amount') ||
                  k.contains('budget') ||
                  k.contains('receipt');
            }));
      setState(() {
        _overview = sanitized;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).message;
      });
    }
  }

  String _v(List<String> keys, [String fallback = '—']) {
    for (final key in keys) {
      final value = _overview[key];
      if (value != null && '$value'.trim().isNotEmpty) return '$value';
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final invoiceAuthorized =
        state.hasPermission(AppPermission.financeInvoiceCreate) ||
        state.hasPermission(AppPermission.financeInvoiceReview) ||
        state.hasPermission(AppPermission.financeInvoiceApprove) ||
        widget.persona == LitePersona.accountsManager ||
        widget.persona == LitePersona.organizationAdmin;
    final budgetAuthorized =
        state.hasPermission(AppPermission.financeBudgetView) ||
        state.hasPermission(AppPermission.procurementRequestCreate) ||
        state.hasPermission(AppPermission.procurementRequestReview) ||
        state.hasPermission(AppPermission.procurementPoCreate) ||
        widget.persona == LitePersona.accountsManager ||
        widget.persona == LitePersona.organizationAdmin;
    final modules =
        LiteModuleCatalog.authorizedModules(
              widget.persona,
              financeAuthorized: invoiceAuthorized || budgetAuthorized,
              invoiceAuthorized: invoiceAuthorized,
              budgetAuthorized: budgetAuthorized,
            )
            .where((m) => m != LiteModule.overview && m != LiteModule.settings)
            .toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Lite Overview',
      actions: [
        LiteModuleAssistantButton(
          persona: widget.persona,
          specId: 'overview_manual_check',
        ),
      ],
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                Text(state.organizationName, style: AppTokens.h2),
                const SizedBox(height: 4),
                Text(widget.persona.subtitle, style: AppTokens.caption),
                const SizedBox(height: 16),
                Row(
                  children: [
                    LiteKpiChip(
                      label: 'Zones',
                      value: _v(const [
                        'project_count',
                        'Projects_count',
                        'Zones',
                        'active_projects',
                      ], '${state.projects.length}'),
                      color: AppColors.kpiProgress,
                    ),
                    const SizedBox(width: 10),
                    LiteKpiChip(
                      label: 'Sites',
                      value: _v(const [
                        'site_count',
                        'sites_count',
                        'sites',
                        'active_sites',
                      ], '${state.sites.length}'),
                      color: AppColors.kpiActual,
                    ),
                  ],
                ),
                if (widget.persona.canAccessFinance) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      LiteKpiChip(
                        label: 'Pending bills',
                        value: _v(const [
                          'pending_trade_bills',
                          'trade_bills_pending',
                          'pending_bills',
                        ]),
                        color: AppColors.amberDark,
                      ),
                      const SizedBox(width: 10),
                      LiteKpiChip(
                        label: 'Reports',
                        value: _v(const [
                          'weekly_reports_count',
                          'reports_count',
                        ]),
                        color: AppColors.info,
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      LiteKpiChip(
                        label: 'Drawings',
                        value: _v(const [
                          'drawing_count',
                          'documents_count',
                          'drawings',
                        ]),
                        color: AppColors.info,
                      ),
                      const SizedBox(width: 10),
                      LiteKpiChip(
                        label: 'Alerts',
                        value: _v(const [
                          'notification_count',
                          'alerts_count',
                          'unread_notifications',
                        ], '0'),
                        color: AppColors.warning,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                _ManualCheckOverviewCard(
                  persona: widget.persona,
                  state: state,
                  onOpenManualCheck: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) =>
                            ManualCheckScreen(persona: widget.persona),
                      ),
                    );
                    if (mounted && widget.initialOverview == null) {
                      await _load();
                    }
                  },
                ),
                const SizedBox(height: 12),
                _OrganizationSummaryCard(
                  persona: widget.persona,
                  state: state,
                  overview: _overview,
                  planCode: _v(const [
                    'plan_code',
                    'planCode',
                  ], LitePlan.planId),
                  moduleCount: modules.length,
                ),
                const SizedBox(height: 12),
                _AiAvailabilityCard(
                  planCode: _v(const [
                    'plan_code',
                    'planCode',
                  ], LitePlan.planId),
                ),
                const SizedBox(height: 22),
                _AllModulesOverviewSection(
                  persona: widget.persona,
                  state: state,
                  overview: _overview,
                  statusFilter: _statusFilter,
                  onFilterChanged: (next) =>
                      setState(() => _statusFilter = next),
                  onOpenSpec: (spec) => _openModuleSpec(context, spec),
                  onVerifySpec: (spec) =>
                      _showManualVerificationSheet(context, spec),
                ),
                const SizedBox(height: 22),
                const Text('Quick Module Grid', style: AppTokens.h2),
                const SizedBox(height: 10),
                LiteModuleGrid(
                  persona: widget.persona,
                  exclude: {LiteModule.overview},
                  onOpen: (m) => LiteNavigator.open(
                    context,
                    persona: widget.persona,
                    module: m,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Showing ${modules.length} authorized modules for ${widget.persona.title}.',
                  style: AppTokens.caption,
                ),
              ],
            ),
    );
  }

  void _openModuleSpec(BuildContext context, LiteModuleOverviewSpec spec) {
    if (spec.module != null) {
      LiteNavigator.open(
        context,
        persona: widget.persona,
        module: spec.module!,
      );
      return;
    }
    final Widget? screen = switch (spec.id) {
      'fourteen_day_report' => FourteenDayReportScreen(persona: widget.persona),
      'monthly_report' => MonthlyReportScreen(persona: widget.persona),
      'enterprise_report' => EnterpriseReportScreen(persona: widget.persona),
      'compliance' => ManualCheckScreen(
        persona: widget.persona,
        initialCategory: spec.manualCheckCategory,
      ),
      'ask_iris_ai' => const AskIrisScreen(),
      _ => null,
    };
    if (screen != null) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));
    }
  }

  Future<void> _showManualVerificationSheet(
    BuildContext context,
    LiteModuleOverviewSpec spec,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Manual Verification — ${spec.name}',
                    style: AppTokens.h2,
                  ),
                ),
                Chip(
                  label: Text(
                    spec.defaultStatus.label,
                    style: TextStyle(
                      color: spec.defaultStatus.color,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Supported operations to inspect manually (independent of AI):',
              style: AppTokens.caption,
            ),
            const SizedBox(height: 10),
            for (final item in spec.checklistItems)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_box_outline_blank,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
            if (spec.blockerNote != null) ...[
              const SizedBox(height: 8),
              Text(
                'Note / Blocker: ${spec.blockerNote}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.amberDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ManualCheckScreen(
                        persona: widget.persona,
                        initialCategory: spec.manualCheckCategory,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Record Verification in Manual Check'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrganizationSummaryCard extends StatelessWidget {
  const _OrganizationSummaryCard({
    required this.persona,
    required this.state,
    required this.overview,
    required this.planCode,
    required this.moduleCount,
  });

  final LitePersona persona;
  final AppState state;
  final Map<String, dynamic> overview;
  final String planCode;
  final int moduleCount;

  @override
  Widget build(BuildContext context) {
    final specs = AllModulesOverviewCatalog.specsForPersona(persona);
    final workingCount = specs
        .where((s) => s.defaultStatus == ModuleAuditStatus.workingYes)
        .length;
    final partialCount = specs
        .where((s) => s.defaultStatus == ModuleAuditStatus.partiallyWorking)
        .length;
    final blockedCount = specs
        .where((s) => s.defaultStatus == ModuleAuditStatus.blocked)
        .length;
    final pendingActs = state.activities
        .where((a) => a.status.toLowerCase() != 'completed')
        .length;
    final orgName =
        (overview['organization_name'] ?? overview['organizationName'])
            ?.toString()
            .trim();
    final displayOrg = (orgName != null && orgName.isNotEmpty)
        ? orgName
        : state.organizationName;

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
          const Text('Organization Summary', style: AppTokens.h2),
          const SizedBox(height: 6),
          Text(
            '$displayOrg · Plan: $planCode (${LitePlan.monthlyLabel}/mo)',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                'Active Zones: ${state.projects.where((p) => p.status.toLowerCase() == 'active').length}',
                style: AppTokens.caption,
              ),
              Text(
                'Active Sites: ${state.sites.where((s) => s.status.toLowerCase() == 'active').length}',
                style: AppTokens.caption,
              ),
              Text(
                'Team: ${state.activeMembers.length}',
                style: AppTokens.caption,
              ),
              Text(
                'Pending Activities: $pendingActs',
                style: AppTokens.caption,
              ),
              Text(
                'Authorized Modules: $moduleCount',
                style: AppTokens.caption,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Audit Status: ${specs.length} tracked · $workingCount WORKING — YES · $partialCount PARTIALLY WORKING · $blockedCount BLOCKED',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _AllModulesOverviewSection extends StatelessWidget {
  const _AllModulesOverviewSection({
    required this.persona,
    required this.state,
    required this.overview,
    required this.statusFilter,
    required this.onFilterChanged,
    required this.onOpenSpec,
    required this.onVerifySpec,
  });

  final LitePersona persona;
  final AppState state;
  final Map<String, dynamic> overview;
  final ModuleAuditStatus? statusFilter;
  final ValueChanged<ModuleAuditStatus?> onFilterChanged;
  final ValueChanged<LiteModuleOverviewSpec> onOpenSpec;
  final ValueChanged<LiteModuleOverviewSpec> onVerifySpec;

  @override
  Widget build(BuildContext context) {
    final allSpecs = AllModulesOverviewCatalog.specsForPersona(persona);
    final filtered = statusFilter == null
        ? allSpecs
        : allSpecs.where((s) => s.defaultStatus == statusFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('All Modules Overview', style: AppTokens.h2),
        const SizedBox(height: 6),
        const Text(
          'Module-by-module workflow, working status, blockers, and manual verification.',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: Text('All (${allSpecs.length})'),
                selected: statusFilter == null,
                onSelected: (_) => onFilterChanged(null),
              ),
              const SizedBox(width: 6),
              for (final st in [
                ModuleAuditStatus.workingYes,
                ModuleAuditStatus.partiallyWorking,
                ModuleAuditStatus.blocked,
              ]) ...[
                FilterChip(
                  label: Text(st.label),
                  selected: statusFilter == st,
                  onSelected: (_) =>
                      onFilterChanged(statusFilter == st ? null : st),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final spec in filtered) ...[
          _ModuleOverviewCard(
            spec: spec,
            pendingCount: AllModulesOverviewCatalog.pendingCountFor(
              spec.id,
              state,
              overview,
            ),
            onOpen: () => onOpenSpec(spec),
            onVerify: () => onVerifySpec(spec),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ModuleOverviewCard extends StatelessWidget {
  const _ModuleOverviewCard({
    required this.spec,
    required this.pendingCount,
    required this.onOpen,
    required this.onVerify,
  });

  final LiteModuleOverviewSpec spec;
  final int? pendingCount;
  final VoidCallback onOpen;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final st = spec.defaultStatus;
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
          Row(
            children: [
              Expanded(
                child: Text(
                  spec.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: st.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  st.label,
                  style: TextStyle(
                    color: st.color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(spec.description, style: AppTokens.caption),
          const SizedBox(height: 6),
          Text(
            'Screens: ${spec.subScreens.join(' · ')}',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          if (pendingCount != null) ...[
            const SizedBox(height: 4),
            Text(
              'Pending / Flagged items: $pendingCount',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
          if (spec.blockerNote != null) ...[
            const SizedBox(height: 4),
            Text(
              'Blocker / Note: ${spec.blockerNote}',
              style: const TextStyle(fontSize: 12, color: AppColors.amberDark),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Process: ${spec.processSteps.join(' → ')}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: onVerify,
                icon: const Icon(Icons.fact_check_outlined, size: 16),
                label: const Text('Manual Check'),
              ),
              FilledButton.tonalIcon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Open Module'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ManualCheckOverviewCard extends StatelessWidget {
  const _ManualCheckOverviewCard({
    required this.persona,
    required this.state,
    required this.onOpenManualCheck,
  });

  final LitePersona persona;
  final AppState state;
  final VoidCallback onOpenManualCheck;

  @override
  Widget build(BuildContext context) {
    final checks = state.inspections;
    var passed = 0;
    var conditional = 0;
    var failed = 0;
    for (final c in checks) {
      final norm = ApiService.mapInspectionResult(c.result);
      if (norm == 'passed') {
        passed++;
      } else if (norm == 'failed') {
        failed++;
      } else {
        conditional++;
      }
    }
    final latest = checks.isNotEmpty ? checks.first : null;
    final completedActs = state.activities
        .where((a) => a.status.toLowerCase() == 'completed')
        .length;
    final pendingActs = state.activities.length - completedActs;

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
          Row(
            children: [
              const Expanded(
                child: Text('Manual Check & Verification', style: AppTokens.h2),
              ),
              FilledButton.icon(
                onPressed: onOpenManualCheck,
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Open Manual Check'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Activities: $completedActs completed · $pendingActs pending',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 8),
          Text(
            'Checks: ${checks.length} total · $passed passed · $conditional conditional · $failed failed',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            latest == null
                ? 'Source: Manual Verification · No manual checks recorded yet.'
                : 'Latest (Manual Verification): ${latest.category} — ${ApiService.mapInspectionResult(latest.result).toUpperCase()}',
            style: AppTokens.caption,
          ),
        ],
      ),
    );
  }
}

class _AiAvailabilityCard extends StatelessWidget {
  const _AiAvailabilityCard({required this.planCode});

  final String planCode;

  @override
  Widget build(BuildContext context) {
    final disabled = LitePlan.isAiDisabledOnPlan(
      planCode: planCode,
      aiCreditsRemaining: LitePlan.aiCredits,
      aiFeaturesEnabled: LitePlan.aiEnabled,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI Availability', style: AppTokens.h2),
          const SizedBox(height: 4),
          Text(
            disabled
                ? 'Plan $planCode: ${LitePlan.aiCredits} AI credits · AI Disabled (Non-AI Workspace). Manual Check runs independently without AI.'
                : 'AI Features Active ($planCode)',
            style: AppTokens.caption,
          ),
        ],
      ),
    );
  }
}
