import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/offline/lite_offline_models.dart';
import '../../core/offline/lite_offline_store.dart';
import '../../core/offline/lite_sync_service.dart';
import '../../core/providers/app_state.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/projects/projects_screen.dart';
import '../../features/sites/sites_screen.dart';
import '../../features/users/users_screen.dart';
import '../../shared/design_system/app_tokens.dart';
import 'dashboards/lite_accounts_dashboard.dart';
import 'dashboards/lite_design_dashboard.dart';
import 'dashboards/lite_org_admin_dashboard.dart';
import 'dashboards/lite_project_manager_dashboard.dart';
import 'dashboards/lite_site_engineer_dashboard.dart';
import 'lite_modules.dart';
import 'lite_persona.dart';
import 'purchase_storage/lite_purchase_screens.dart';
import 'purchase_storage/lite_storage_screens.dart';
import 'screens/lite_calculators_screen.dart';
import 'screens/lite_team_roles_screen.dart';
import 'screens/lite_projects_sites_screen.dart';
import 'screens/lite_cement_screen.dart';
import 'screens/lite_daily_log_screen.dart';
import 'screens/lite_drawings_screen.dart';
import 'screens/lite_headcount_screen.dart';
import 'screens/lite_learning_screen.dart';
import 'screens/lite_notifications_screen.dart';
import 'screens/lite_plan_billing_screen.dart';
import 'screens/lite_trade_bills_screen.dart';
import 'screens/lite_weekly_reports_screen.dart';

/// Picks one of five distinct Lite shells. Not a shared ERP dashboard.
class LiteRoleHome extends StatelessWidget {
  const LiteRoleHome({super.key, required this.persona});

  final LitePersona persona;

  @override
  Widget build(BuildContext context) {
    if (persona.mobileOnly && kIsWeb) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.phone_android_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                Text('Site Engineer is mobile-only', style: AppTokens.h2),
                const SizedBox(height: 8),
                const Text(
                  'Open the IRIS mobile app on a phone or tablet to continue. Web access is not provided for this role.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return LiteRoleShell(persona: persona);
  }
}

class LiteRoleShell extends StatefulWidget {
  const LiteRoleShell({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteRoleShell> createState() => _LiteRoleShellState();
}

class _LiteRoleShellState extends State<LiteRoleShell> {
  int _index = 0;
  final _sync = LiteSyncService();
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = context.read<AppState>();
      final userId = state.user?.id ?? '';
      final orgId = state.user?.organizationId ?? '';
      await LiteOfflineStore.instance.bindOwner(userId, orgId);
      await state.fetchLiveData(silent: true, liteOnly: true);
      await LiteOfflineStore.instance.cacheProjects([
        for (final p in state.projects)
          {'id': p.id, 'name': p.name, 'status': p.status},
      ]);
      await LiteOfflineStore.instance.cacheSites([
        for (final s in state.sites)
          {'id': s.id, 'name': s.name, 'projectId': s.projectId},
      ]);
      await _sync.start();
      await _refreshPending();
    });
  }

  Future<void> _refreshPending() async {
    final entries = await _sync.pendingEntries();
    if (!mounted) return;
    setState(() {
      _pendingCount = entries
          .where(
            (e) =>
                e.status == LiteOutboxStatus.pending ||
                e.status == LiteOutboxStatus.syncing ||
                e.status == LiteOutboxStatus.failed ||
                e.status == LiteOutboxStatus.conflict,
          )
          .length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final financeAuthorized =
        state.hasPermission(AppPermission.financeBudgetView) ||
        state.hasPermission(AppPermission.financeInvoiceReview) ||
        state.hasPermission(AppPermission.financeInvoiceApprove) ||
        widget.persona == LitePersona.accountsManager ||
        widget.persona == LitePersona.organizationAdmin;
    final tabs = LiteModuleCatalog.authorizedPrimaryTabs(
      widget.persona,
      financeAuthorized: financeAuthorized,
    );
    final safeIndex = tabs.isEmpty ? 0 : _index.clamp(0, tabs.length - 1);
    final screens = [for (final m in tabs) _screenFor(m)];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          if (_pendingCount > 0)
            Material(
              color: AppColors.infoBg,
              child: SafeArea(
                bottom: false,
                child: ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.sync_outlined,
                    color: AppColors.info,
                  ),
                  title: Text(
                    '$_pendingCount offline item(s) pending/syncing',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await _sync.flush();
                      await _refreshPending();
                    },
                    child: const Text('Sync now'),
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(index: safeIndex, children: screens),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primaryLight,
          selectedIndex: safeIndex,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final module in tabs)
              NavigationDestination(
                icon: Icon(module.icon),
                selectedIcon: Icon(module.icon, color: AppColors.primary),
                label: module.tabLabel,
              ),
          ],
        ),
      ),
    );
  }

  Widget _screenFor(LiteModule module) {
    if (module == LiteModule.overview) {
      return switch (widget.persona) {
        LitePersona.organizationAdmin => LiteOrgAdminDashboard(
          persona: widget.persona,
        ),
        LitePersona.designTeam => LiteDesignDashboard(persona: widget.persona),
        LitePersona.projectManager => LiteProjectManagerDashboard(
          persona: widget.persona,
        ),
        LitePersona.accountsManager => LiteAccountsDashboard(
          persona: widget.persona,
        ),
        LitePersona.siteEngineer => LiteSiteEngineerDashboard(
          persona: widget.persona,
        ),
      };
    }

    return switch (module) {
      LiteModule.projects || LiteModule.sites =>
        widget.persona == LitePersona.organizationAdmin
            ? LiteProjectsSitesScreen(persona: widget.persona)
            : (module == LiteModule.projects
                  ? const ProjectsScreen()
                  : const SitesScreen()),
      LiteModule.team =>
        widget.persona == LitePersona.organizationAdmin
            ? LiteTeamRolesScreen(persona: widget.persona)
            : const UsersScreen(),
      LiteModule.drawings => LiteDrawingsScreen(persona: widget.persona),
      LiteModule.dailyLogs ||
      LiteModule.dailySummary => LiteDailyLogScreen(persona: widget.persona),
      LiteModule.weeklyReports => LiteWeeklyReportsScreen(
        persona: widget.persona,
      ),
      LiteModule.tradeBills => LiteTradeBillsScreen(persona: widget.persona),
      LiteModule.headcount => LiteHeadcountScreen(persona: widget.persona),
      LiteModule.cementRegister => LiteCementScreen(persona: widget.persona),
      LiteModule.learning => LiteLearningScreen(persona: widget.persona),
      LiteModule.calculators => LiteCalculatorsScreen(persona: widget.persona),
      LiteModule.notifications => LiteNotificationsScreen(
        persona: widget.persona,
      ),
      LiteModule.settings =>
        widget.persona == LitePersona.organizationAdmin
            ? LitePlanBillingScreen(persona: widget.persona)
            : const ProfileScreen(),
      LiteModule.purchaseManagement => LitePurchaseScreen(
        persona: widget.persona,
      ),
      LiteModule.storageManagement => LiteStorageScreen(
        persona: widget.persona,
      ),
      LiteModule.purchaseWeeklyReports => LitePurchaseWeeklyReportScreen(
        persona: widget.persona,
      ),
      LiteModule.purchaseMonthlyReports => LitePurchaseMonthlyReportScreen(
        persona: widget.persona,
      ),
      LiteModule.storageWeeklyReports => LiteStorageWeeklyReportScreen(
        persona: widget.persona,
      ),
      LiteModule.storageMonthlyReports => LiteStorageMonthlyReportScreen(
        persona: widget.persona,
      ),
      LiteModule.overview => switch (widget.persona) {
        LitePersona.organizationAdmin => LiteOrgAdminDashboard(
          persona: widget.persona,
        ),
        LitePersona.designTeam => LiteDesignDashboard(persona: widget.persona),
        LitePersona.projectManager => LiteProjectManagerDashboard(
          persona: widget.persona,
        ),
        LitePersona.accountsManager => LiteAccountsDashboard(
          persona: widget.persona,
        ),
        LitePersona.siteEngineer => LiteSiteEngineerDashboard(
          persona: widget.persona,
        ),
      },
    };
  }
}
