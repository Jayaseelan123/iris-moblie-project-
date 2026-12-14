import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/lite/lite_plan.dart';
import '../../core/models/json_values.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../features/lite/lite_persona.dart';

/// Consistent, read-only contextual AI entry point for ERP modules.
/// Lite plan (`lite_500`) keeps AI disabled — never bypasses entitlements.
class IrisModuleAiAction extends StatelessWidget {
  const IrisModuleAiAction({
    super.key,
    required this.moduleName,
    required this.suggestedQuestions,
    this.projectId,
    this.siteId,
    this.iconColor,
  });

  final String moduleName;
  final List<String> suggestedQuestions;
  final String? projectId;
  final String? siteId;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lite = LitePersonaResolver.resolve(state);
    if (lite != null && !lite.showAi) {
      return IconButton(
        icon: Icon(
          Icons.auto_awesome_rounded,
          color: (iconColor ?? AppColors.primary).withValues(alpha: 0.35),
          size: 21,
        ),
        tooltip: 'AI disabled on IRIS Lite (${LitePlan.planId})',
        onPressed: () => showModuleAiSheet(
          context,
          moduleName: moduleName,
          suggestedQuestions: suggestedQuestions,
          projectId: projectId,
          siteId: siteId,
        ),
      );
    }
    return IconButton(
      icon: Icon(
        Icons.auto_awesome_rounded,
        color: iconColor ?? AppColors.primary,
        size: 21,
      ),
      tooltip: 'Ask IRIS AI ($moduleName)',
      onPressed: () => showModuleAiSheet(
        context,
        moduleName: moduleName,
        suggestedQuestions: suggestedQuestions,
        projectId: projectId,
        siteId: siteId,
      ),
    );
  }
}

void showModuleAiSheet(
  BuildContext context, {
  required String moduleName,
  required List<String> suggestedQuestions,
  String? projectId,
  String? siteId,
}) {
  final appState = Provider.of<AppState>(context, listen: false);
  final lite = LitePersonaResolver.resolve(appState);
  if (lite != null && !lite.showAi) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI unavailable on IRIS Lite',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                'Plan ${LitePlan.planId}: ${LitePlan.monthlyLabel}/mo, '
                '${LitePlan.annualLabel}/yr, ${LitePlan.aiCredits} AI credits.\n\n'
                'Module guidance still uses manual checklists and validation. '
                'Backend response for AI routes: 403 AI_DISABLED_ON_PLAN.',
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Continue without AI'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return;
  }

  final ctrl = TextEditingController();
  bool isLoading = false;
  String? error;
  String? answer;
  String? source;
  String lastQuery = '';

  String localSummary(AppState state) {
    final m = moduleName.toLowerCase();
    if (m.contains('finance')) {
      return 'Receivables billed: ${state.display(DataSource.invoices, formatInr(state.totalInvoiced))}.\n'
          'PO commitments: ${state.display(DataSource.purchaseOrders, formatInr(state.commitments.committedPurchaseOrders))}.\n'
          'Pending claims: ${state.display(DataSource.claims, state.pendingClaimsCount)}.';
    }
    if (m.contains('procurement')) {
      return 'Purchase orders: ${state.display(DataSource.purchaseOrders, state.procurements.length)}.\n'
          'Materials in catalogue: ${state.display(DataSource.materials, state.materials.length)}.\n'
          'Vendors: ${state.display(DataSource.vendors, state.vendors.length)}.';
    }
    if (m.contains('workforce')) {
      final a = state.attendanceSummary;
      final attLine = a.latestDate == null
          ? 'No attendance recorded.'
          : 'Present on ${formatDate(a.latestDate)}: ${a.presentOnLatestDate}/${a.recordsOnLatestDate}.';
      return 'Team members: ${state.display(DataSource.members, state.employees.length)}.\n'
          '$attLine\n'
          'Wage payables: ${state.display(DataSource.wages, state.wagePayables.length)}.';
    }
    if (m.contains('claim')) {
      return 'Total claims: ${state.display(DataSource.claims, state.claims.length)}.\n'
          'Pending verification: ${state.display(DataSource.claims, state.pendingClaimsCount)}.';
    }
    if (m.contains('approval')) {
      return 'Pending approvals: ${state.pendingApprovalsCount}.\n'
          'Pending POs: ${state.display(DataSource.purchaseOrders, metrics.countByStatus(state.procurements.map((p) => p.status), 'submitted'))}.\n'
          'Pending claims: ${state.display(DataSource.claims, state.pendingClaimsCount)}.';
    }
    if (m.contains('site')) {
      return 'Sites: ${state.display(DataSource.sites, state.sites.length)}.\n'
          'Open issues: ${state.display(DataSource.issues, state.openIssues.length)}.\n'
          'Activities in progress: ${state.display(DataSource.activities, state.inProgressActivitiesCount)}.';
    }
    if (m.contains('audit')) {
      return 'Audit log entries: ${state.auditLogsCount}.\n'
          'Recent loaded records: ${state.auditLogs.length}.';
    }
    if (m.contains('team')) {
      return 'Team members: ${state.display(DataSource.members, state.employees.length)}.\n'
          'Pending invitations: ${state.display(DataSource.invitations, state.invitations.length)}.';
    }
    return 'zones: ${state.display(DataSource.projects, state.projects.length)} (${state.activeProjectsCount} active).\n'
        'Sites: ${state.display(DataSource.sites, state.sites.length)}.\n'
        'Open issues: ${state.display(DataSource.issues, state.openIssues.length)}.\n'
        'Pending approvals: ${state.pendingApprovalsCount}.';
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final state = ctx.watch<AppState>();
        final effectiveProjectId = (projectId != null && projectId.isNotEmpty)
            ? projectId
            : (state.selectedProject?.id ??
                (state.projects.isNotEmpty ? state.projects.first.id : null));
        final effectiveSiteId = (siteId != null && siteId.isNotEmpty)
            ? siteId
            : (effectiveProjectId != null
                ? state.sites.where((s) => s.projectId == effectiveProjectId).firstOrNull?.id
                : (state.sites.isNotEmpty ? state.sites.first.id : null));

        Future<void> runQuery(String q) async {
          final clean = q.trim();
          if (clean.isEmpty || isLoading) return;
          setModalState(() {
            isLoading = true;
            error = null;
            lastQuery = clean;
          });
          final res = await ApiService().queryIrisAi(
            message: clean,
            projectId: effectiveProjectId,
            siteId: effectiveSiteId,
            module: moduleName,
          );
          if (!ctx.mounted) return;
          if (res.error == null && res.answer.isNotEmpty) {
            setModalState(() {
              isLoading = false;
              answer = res.answer;
              source = res.source;
              error = null;
            });
          } else {
            final err = res.error ?? 'IRIS AI could not complete that request.';
            final isAuthOrProviderFailure = err.toLowerCase().contains('authenticate') ||
                err.toLowerCase().contains('permission') ||
                err.toLowerCase().contains('unavailable');
            setModalState(() {
              isLoading = false;
              error = err;
              // Do not disguise AI auth/provider failures as successful answers.
              if (!isAuthOrProviderFailure && state.has(DataSource.projects)) {
                answer = localSummary(state);
                source = 'Loaded Organization Records (Read-Only)';
              } else {
                answer = null;
                source = null;
              }
            });
          }
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 18,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'IRIS AI • $moduleName',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Text(
                    'Read-only intelligence grounded in your authorized organization records.',
                    style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final q in suggestedQuestions)
                        ActionChip(
                          label: Text(q, style: const TextStyle(fontSize: 11.5)),
                          backgroundColor: const Color(0xFFF1F5F9),
                          onPressed: isLoading
                              ? null
                              : () {
                                  ctrl.text = q;
                                  runQuery(q);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          enabled: !isLoading,
                          onSubmitted: runQuery,
                          decoration: InputDecoration(
                            hintText: 'Ask about $moduleName...',
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E382F),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: isLoading ? null : () => runQuery(ctrl.text),
                        child: isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Ask'),
                      ),
                    ],
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              error!,
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF92400E)),
                            ),
                          ),
                          if (lastQuery.isNotEmpty)
                            TextButton(
                              onPressed: isLoading ? null : () => runQuery(lastQuery),
                              child: const Text('Retry', style: TextStyle(fontSize: 11.5)),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (answer != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            answer!,
                            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.45),
                          ),
                          if (source != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Source: $source',
                              style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
