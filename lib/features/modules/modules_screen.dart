import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../shared/components/erp_module_access.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/module_ai_sheet.dart';
import '../../shared/design_system/app_tokens.dart';
import '../approvals/approvals_screen.dart';
import '../audit_logs/audit_logs_screen.dart';
import '../claims/claims_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../finance/finance_screen.dart';
import '../operations/operations_screen.dart';
import '../procurement/procurement_screen.dart';
import '../projects/projects_screen.dart';
import '../sites/sites_screen.dart';
import '../users/users_screen.dart';
import '../workforce/workforce_screen.dart';

/// Authorised ERP modules grid — same RBAC rules as [MainAppDrawer].
class ModulesScreen extends StatelessWidget {
  const ModulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final modules = <_ModuleCard>[
      _ModuleCard(
        module: ErpModule.dashboard,
        index: '1',
        title: 'Dashboard',
        desc: 'Organisation overview, KPIs and activity.',
        icon: Icons.dashboard_rounded,
        color: AppColors.primary,
        bg: AppColors.primaryLight,
        badge: 'Overview',
        suggestedAi: const [
          'Summarise organisation status',
          'What needs attention today?',
        ],
        builder: (_) => const DashboardScreen(),
      ),
      _ModuleCard(
        module: ErpModule.operations,
        index: '2',
        title: 'Operations',
        desc: 'Operational updates and activity monitoring.',
        icon: Icons.run_circle_outlined,
        color: const Color(0xFF1D5CE5),
        bg: const Color(0xFFEFF6FF),
        badge:
            '${state.display(DataSource.activities, state.activities.length)} Activities',
        suggestedAi: const [
          'Which activities are in progress?',
          'What operational risks stand out?',
        ],
        builder: (_) => const OperationsScreen(),
      ),
      _ModuleCard(
        module: ErpModule.projects,
        index: '3',
        title: 'Zone',
        desc: 'Zones, progress, assignments and timelines.',
        icon: Icons.business_center_outlined,
        color: const Color(0xFF059669),
        bg: const Color(0xFFECFDF5),
        badge:
            '${state.display(DataSource.projects, state.activeProjectsCount)} Active',
        suggestedAi: const [
          'Help me set up a new zone',
          'Which zones are missing information?',
        ],
        builder: (_) => const ProjectsScreen(),
      ),
      _ModuleCard(
        module: ErpModule.sites,
        index: '4',
        title: 'Sites',
        desc: 'Construction sites, supervisors and tracking.',
        icon: Icons.domain_rounded,
        color: const Color(0xFF7C3AED),
        bg: const Color(0xFFEDE9FE),
        badge: '${state.display(DataSource.sites, state.sites.length)} Sites',
        suggestedAi: const [
          'Guide site setup checklist',
          'Which sites have open issues?',
        ],
        builder: (_) => const SitesScreen(),
      ),
      _ModuleCard(
        module: ErpModule.finance,
        index: '5',
        title: 'Finance',
        desc: 'Ledger, budgets and financial reports.',
        icon: Icons.account_balance_wallet_outlined,
        color: AppColors.primary,
        bg: const Color(0xFFEBF7F0),
        badge: 'Ledger',
        suggestedAi: const [
          'Summarise financial status',
          'What invoices need review?',
        ],
        builder: (_) => const FinanceScreen(),
      ),
      _ModuleCard(
        module: ErpModule.procurement,
        index: '6',
        title: 'Procurement',
        desc: 'Purchase orders, suppliers and deliveries.',
        icon: Icons.inventory_2_outlined,
        color: const Color(0xFFD97706),
        bg: const Color(0xFFFEF3C7),
        badge:
            '${state.display(DataSource.purchaseOrders, state.procurements.length)} POs',
        suggestedAi: const [
          'Explain purchase order statuses',
          'Flag inconsistent stock information',
        ],
        builder: (_) => const ProcurementScreen(),
      ),
      _ModuleCard(
        module: ErpModule.workforce,
        index: '7',
        title: 'Workforce',
        desc: 'Employees, attendance and allocations.',
        icon: Icons.groups_outlined,
        color: const Color(0xFF2563EB),
        bg: const Color(0xFFDBEAFE),
        badge:
            '${state.display(DataSource.members, state.employees.length)} People',
        suggestedAi: const [
          'Explain workforce roles',
          'Summarise latest attendance',
        ],
        builder: (_) => const WorkforceScreen(),
      ),
      _ModuleCard(
        module: ErpModule.claims,
        index: '8',
        title: 'Claims',
        desc: 'Submitted claims, verification and settlement.',
        icon: Icons.receipt_long_outlined,
        color: const Color(0xFFEA580C),
        bg: const Color(0xFFFFEDD5),
        badge:
            '${state.display(DataSource.claims, state.pendingClaimsCount)} Pending',
        suggestedAi: const [
          'What claims are pending verification?',
          'Explain required claim fields',
        ],
        builder: (_) => const ClaimsScreen(),
      ),
      _ModuleCard(
        module: ErpModule.approvals,
        index: '9',
        title: 'Approvals',
        desc: 'Pending sign-offs. Decisions remain in the web console.',
        icon: Icons.rule_folder_outlined,
        color: AppColors.danger,
        bg: const Color(0xFFFEE2E2),
        badge: 'Monitor',
        suggestedAi: const [
          'What is waiting for approval?',
          'Explain approval statuses',
        ],
        builder: (_) => const ApprovalsScreen(),
      ),
      _ModuleCard(
        module: ErpModule.team,
        index: '10',
        title: 'Team',
        desc: 'Member roster, roles and invitations.',
        icon: Icons.people_outline_rounded,
        color: const Color(0xFF4F46E5),
        bg: const Color(0xFFEEF2FF),
        badge:
            '${state.display(DataSource.members, state.teamMembersCount)} Members',
        suggestedAi: const [
          'Explain roles and permissions',
          'Who still has a pending invitation?',
        ],
        builder: (_) => const UsersScreen(),
      ),
      _ModuleCard(
        module: ErpModule.auditLogs,
        index: '11',
        title: 'Audit Logs',
        desc: 'Security and activity history (read-only).',
        icon: Icons.history_toggle_off_rounded,
        color: const Color(0xFF475569),
        bg: const Color(0xFFF1F5F9),
        badge: 'Read-Only',
        suggestedAi: const [
          'Summarise recent audit activity',
          'What security events stand out?',
        ],
        builder: (_) => const AuditLogsScreen(),
      ),
    ].where((m) => ErpModuleAccess.canView(state, m.module)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const MainAppDrawer(),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Modules',
              style: AppTokens.h2.copyWith(color: Colors.white, fontSize: 18),
            ),
            Text(
              '${modules.length} authorised · IRIS ERP',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IrisModuleAiAction(
            moduleName: 'Modules',
            suggestedQuestions: const [
              'Which module should I open next?',
              'Summarise organisation module status',
            ],
            iconColor: Colors.white,
          ),
        ],
      ),
      body: modules.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No modules are authorised for your role. Contact your organisation admin.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                Text(
                  'Open a module to continue your work. Only authorised modules are listed.',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 14),
                for (final m in modules) ...[
                  _ModuleTile(card: m),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _ModuleCard {
  const _ModuleCard({
    required this.module,
    required this.index,
    required this.title,
    required this.desc,
    required this.icon,
    required this.color,
    required this.bg,
    required this.badge,
    required this.suggestedAi,
    required this.builder,
  });

  final ErpModule module;
  final String index;
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final Color bg;
  final String badge;
  final List<String> suggestedAi;
  final WidgetBuilder builder;
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.card});

  final _ModuleCard card;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: card.builder),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: card.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(card.icon, color: card.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${card.index}. ${card.title}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: card.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            card.badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: card.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(card.desc, style: AppTokens.caption),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Module guidance',
                onPressed: () => showModuleAiSheet(
                  context,
                  moduleName: card.title,
                  suggestedQuestions: card.suggestedAi,
                ),
                icon: Icon(
                  Icons.auto_awesome_rounded,
                  color: card.color,
                  size: 20,
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
