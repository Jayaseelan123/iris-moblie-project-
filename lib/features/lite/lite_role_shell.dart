import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/offline/lite_offline_models.dart';
import '../../core/offline/lite_offline_store.dart';
import '../../core/offline/lite_sync_service.dart';
import '../../core/providers/app_state.dart';
import '../../features/operations/operations_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/projects/projects_screen.dart';
import '../../features/sites/sites_screen.dart';
import '../../features/users/users_screen.dart';
import '../../shared/components/sign_out_dialog.dart';
import '../../shared/design_system/app_tokens.dart';
import 'dashboards/lite_accounts_dashboard.dart';
import 'dashboards/lite_design_dashboard.dart';
import 'dashboards/lite_org_admin_dashboard.dart';
import 'dashboards/lite_project_manager_dashboard.dart';
import 'dashboards/lite_site_engineer_dashboard.dart';
import 'guided_tour/guided_tour_controller.dart';
import 'guided_tour/guided_tour_scope.dart';
import 'guided_tour/guided_tour_targets.dart';
import 'lite_modules.dart';
import 'lite_navigator.dart';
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
import 'learning/civil_site_checks_screens.dart';
import '../../core/messaging/iris_messages.dart';

/// Picks one of five distinct Lite shells. Not a shared ERP dashboard.
class LiteRoleHome extends StatelessWidget {
  const LiteRoleHome({
    super.key,
    required this.persona,
    @visibleForTesting this.isWebOverride,
  });

  final LitePersona persona;
  final bool? isWebOverride;

  @override
  Widget build(BuildContext context) {
    final runningOnWeb = isWebOverride ?? kIsWeb;
    if (persona.mobileOnly && runningOnWeb) {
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
                Text('Mobile app required', style: AppTokens.h2),
                const SizedBox(height: 8),
                const Text(
                  IrisMessages.webAccessBlocked,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => confirmAndSignOut(context),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign Out'),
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
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  GuidedTourController? _tour;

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
      if (!mounted) return;
      _ensureTourController(state);
      await _tour?.maybeShowWelcome();
    });
  }

  ({bool financeAuthorized, bool invoiceAuthorized, bool budgetAuthorized})
  _financeAccessFlags(AppState state) {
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
    return (
      financeAuthorized: invoiceAuthorized || budgetAuthorized,
      invoiceAuthorized: invoiceAuthorized,
      budgetAuthorized: budgetAuthorized,
    );
  }

  void _ensureTourController(AppState state) {
    if (_tour != null) return;
    final access = _financeAccessFlags(state);
    final allowed = LiteModuleCatalog.authorizedModules(
      widget.persona,
      financeAuthorized: access.financeAuthorized,
      invoiceAuthorized: access.invoiceAuthorized,
      budgetAuthorized: access.budgetAuthorized,
    ).toSet();
    _tour = GuidedTourController(
      persona: widget.persona,
      userId: state.user?.id,
      allowedModules: allowed,
      selectTab: (module) async {
        final tabs = LiteModuleCatalog.authorizedPrimaryTabs(
          widget.persona,
          financeAuthorized: access.financeAuthorized,
        );
        final i = tabs.indexOf(module);
        if (i >= 0 && mounted) {
          setState(() => _index = i);
          return;
        }
        // Module not on bottom tabs — open via navigator.
        if (mounted) {
          LiteNavigator.open(context, persona: widget.persona, module: module);
        }
      },
      openDrawer: () async {
        _scaffoldKey.currentState?.openDrawer();
      },
      navigatorContext: () => context,
    );
    GuidedTourHost.active = _tour;
  }

  @override
  void dispose() {
    if (GuidedTourHost.active == _tour) {
      GuidedTourHost.active = null;
    }
    _tour?.dispose();
    super.dispose();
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
    final access = _financeAccessFlags(state);
    final tabs = LiteModuleCatalog.authorizedPrimaryTabs(
      widget.persona,
      financeAuthorized: access.financeAuthorized,
    );
    final safeIndex = tabs.isEmpty ? 0 : _index.clamp(0, tabs.length - 1);
    final screens = [for (final m in tabs) _screenFor(m)];
    _ensureTourController(state);

    final shell = Scaffold(
      key: _scaffoldKey,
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
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  overflow: TextOverflow.ellipsis,
                );
              }),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: 22,
                  color: selected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                );
              }),
            ),
            child: NavigationBar(
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              height: 66,
              indicatorColor: AppColors.primaryLight,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: safeIndex,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final module in tabs)
                  NavigationDestination(
                    // Single keyed icon (no selectedIcon) so the GlobalKey stays mounted.
                    icon: KeyedSubtree(
                      key: GuidedTourTargets.tab(module),
                      child: Icon(module.icon),
                    ),
                    label: module.tabLabel,
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (_tour == null) return shell;
    return GuidedTourScope(controller: _tour!, child: shell);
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
      LiteModule.operations => const OperationsScreen(),
      LiteModule.projects || LiteModule.sites =>
        (widget.persona == LitePersona.organizationAdmin ||
                (widget.persona == LitePersona.projectManager &&
                    module == LiteModule.projects))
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
      LiteModule.siteChecks => CivilSiteChecksHubScreen(
        persona: widget.persona,
      ),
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
