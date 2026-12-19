import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/providers/app_state.dart';
import '../../features/operations/operations_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/projects/projects_screen.dart';
import '../../features/sites/sites_screen.dart';
import '../../features/users/users_screen.dart';
import 'lite_modules.dart';
import 'lite_persona.dart';
import 'lite_widgets.dart';
import 'screens/lite_calculators_screen.dart';
import 'screens/lite_cement_screen.dart';
import 'screens/lite_daily_log_screen.dart';
import 'screens/lite_drawings_screen.dart';
import 'screens/lite_headcount_screen.dart';
import 'screens/lite_learning_screen.dart';
import 'screens/lite_notifications_screen.dart';
import 'screens/lite_overview_screen.dart';
import 'screens/lite_plan_billing_screen.dart';
import 'screens/lite_projects_sites_screen.dart';
import 'screens/lite_team_roles_screen.dart';
import 'screens/lite_trade_bills_screen.dart';
import 'screens/lite_weekly_reports_screen.dart';
import 'learning/civil_site_checks_screens.dart';
import 'purchase_storage/lite_purchase_screens.dart';
import 'purchase_storage/lite_storage_screens.dart';
import '../../core/messaging/iris_messages.dart';
import '../../core/messaging/iris_messenger.dart';

class LiteNavigator {
  LiteNavigator._();

  static void open(
    BuildContext context, {
    required LitePersona persona,
    required LiteModule module,
    bool replace = false,
    String? initialTab,
    bool fromDeepLink = false,
  }) {
    final state = context.read<AppState>();
    final invoiceAuthorized =
        state.hasPermission(AppPermission.financeInvoiceCreate) ||
        state.hasPermission(AppPermission.financeInvoiceReview) ||
        state.hasPermission(AppPermission.financeInvoiceApprove) ||
        persona == LitePersona.accountsManager ||
        persona == LitePersona.organizationAdmin;
    final budgetAuthorized =
        state.hasPermission(AppPermission.financeBudgetView) ||
        state.hasPermission(AppPermission.procurementRequestCreate) ||
        state.hasPermission(AppPermission.procurementRequestReview) ||
        state.hasPermission(AppPermission.procurementPoCreate) ||
        persona == LitePersona.accountsManager ||
        persona == LitePersona.organizationAdmin;
    final allowed = LiteModuleCatalog.authorizedModules(
      persona,
      financeAuthorized: invoiceAuthorized || budgetAuthorized,
      invoiceAuthorized: invoiceAuthorized,
      budgetAuthorized: budgetAuthorized,
    ).contains(module);
    if (!allowed || !LiteModuleCatalog.allows(persona, module)) {
      if (fromDeepLink) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LiteAccessDeniedScreen(
              persona: persona,
              module: module,
              reason: IrisMessages.moduleUnavailable,
            ),
          ),
        );
      } else {
        IrisMessenger.info(context, IrisMessages.moduleUnavailable);
      }
      return;
    }

    final Widget screen = switch (module) {
      LiteModule.overview => LiteOverviewScreen(persona: persona),
      LiteModule.operations => const OperationsScreen(),
      LiteModule.projects || LiteModule.sites =>
        (persona == LitePersona.organizationAdmin ||
                (persona == LitePersona.projectManager &&
                    module == LiteModule.projects))
            ? LiteProjectsSitesScreen(persona: persona)
            : (module == LiteModule.projects
                  ? const ProjectsScreen()
                  : const SitesScreen()),
      LiteModule.team =>
        persona == LitePersona.organizationAdmin
            ? LiteTeamRolesScreen(persona: persona)
            : const UsersScreen(),
      LiteModule.drawings => LiteDrawingsScreen(persona: persona),
      LiteModule.dailyLogs ||
      LiteModule.dailySummary => LiteDailyLogScreen(persona: persona),
      LiteModule.weeklyReports => LiteWeeklyReportsScreen(persona: persona),
      LiteModule.tradeBills => LiteTradeBillsScreen(persona: persona),
      LiteModule.headcount => LiteHeadcountScreen(persona: persona),
      LiteModule.cementRegister => LiteCementScreen(persona: persona),
      LiteModule.siteChecks => CivilSiteChecksHubScreen(persona: persona),
      LiteModule.learning => LiteLearningScreen(persona: persona),
      LiteModule.calculators => LiteCalculatorsScreen(persona: persona),
      LiteModule.notifications => LiteNotificationsScreen(persona: persona),
      LiteModule.settings =>
        persona == LitePersona.organizationAdmin
            ? LitePlanBillingScreen(persona: persona)
            : const ProfileScreen(),
      LiteModule.purchaseManagement => LitePurchaseScreen(
        persona: persona,
        initialTab: initialTab,
      ),
      LiteModule.storageManagement => LiteStorageScreen(persona: persona),
      LiteModule.purchaseWeeklyReports => LitePurchaseWeeklyReportScreen(
        persona: persona,
      ),
      LiteModule.purchaseMonthlyReports => LitePurchaseMonthlyReportScreen(
        persona: persona,
      ),
      LiteModule.storageWeeklyReports => LiteStorageWeeklyReportScreen(
        persona: persona,
      ),
      LiteModule.storageMonthlyReports => LiteStorageMonthlyReportScreen(
        persona: persona,
      ),
    };

    final route = MaterialPageRoute<void>(builder: (_) => screen);
    final nav = Navigator.of(context);
    if (replace && nav.canPop()) {
      nav.pushReplacement(route);
    } else {
      nav.push(route);
    }
  }
}
