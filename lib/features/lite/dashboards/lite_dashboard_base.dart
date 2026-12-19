import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/components/iris_brand_logo.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../guided_tour/guided_tour_targets.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_sidebar_drawer.dart';
import '../lite_widgets.dart';

/// Shared data bootstrapping for role dashboards — each role still owns layout.
abstract class LiteDashboardBaseState<T extends StatefulWidget>
    extends State<T> {
  final liteApi = LiteApi();
  bool loading = true;
  String? error;
  Map<String, dynamic> overview = const {};

  LitePersona get persona;
  Map<String, dynamic>? get initialOverview => null;

  String get heroTitle;
  String get heroSubtitle;
  List<Widget> buildRoleSections(BuildContext context, AppState state);

  @override
  void initState() {
    super.initState();
    final seeded = initialOverview;
    if (seeded != null) {
      overview = seeded;
      loading = false;
    } else {
      load();
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final appState = context.read<AppState>();
      final orgId = appState.user?.organizationId;
      final pmHasFinance =
          appState.hasPermission(AppPermission.financeInvoiceCreate) ||
          appState.hasPermission(AppPermission.financeInvoiceReview) ||
          appState.hasPermission(AppPermission.financeInvoiceApprove) ||
          appState.hasPermission(AppPermission.financeBudgetView) ||
          appState.hasPermission(AppPermission.procurementRequestCreate) ||
          appState.hasPermission(AppPermission.procurementRequestReview) ||
          appState.hasPermission(AppPermission.procurementPoCreate);
      final canSeeFinanceData = persona == LitePersona.projectManager
          ? pmHasFinance
          : persona.canAccessFinance;
      // Seeded / offline sessions have no org — render KPIs from AppState only.
      if (orgId == null || orgId.isEmpty) {
        if (!mounted) return;
        setState(() {
          overview = const {};
          loading = false;
        });
        return;
      }
      final data = await liteApi.overview(organizationId: orgId);
      if (!mounted) return;
      setState(() {
        // Never surface cached/financial summary fields to non-finance personas.
        overview = canSeeFinanceData
            ? data
            : Map<String, dynamic>.from(data)
          ..removeWhere((key, _) {
                final k = key.toLowerCase();
                return k.contains('bill') ||
                    k.contains('finance') ||
                    k.contains('invoice') ||
                    k.contains('payment') ||
                    k.contains('amount') ||
                    k.contains('budget') ||
                    k.contains('receipt');
              });
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Soft-fail: keep role sections visible from AppState (offline / lab).
      setState(() {
        loading = false;
        overview = const {};
        error = null;
      });
    }
  }

  String metric(List<String> keys, [String fallback = '—']) {
    for (final key in keys) {
      final value = overview[key];
      if (value != null && '$value'.trim().isNotEmpty) return '$value';
    }
    return fallback;
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  List<_QuickActionItem> _quickActions(AppState state) {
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
    ).toSet();

    final candidates = <_QuickActionItem>[
      if (allowed.contains(LiteModule.dailySummary))
        const _QuickActionItem(
          module: LiteModule.dailySummary,
          label: 'Daily Log',
          icon: Icons.summarize_outlined,
        ),
      if (allowed.contains(LiteModule.dailyLogs))
        const _QuickActionItem(
          module: LiteModule.dailyLogs,
          label: 'Daily Logs',
          icon: Icons.menu_book_outlined,
        ),
      if (allowed.contains(LiteModule.headcount))
        const _QuickActionItem(
          module: LiteModule.headcount,
          label: 'Add Headcount',
          icon: Icons.groups_2_outlined,
        ),
      if (allowed.contains(LiteModule.cementRegister))
        const _QuickActionItem(
          module: LiteModule.cementRegister,
          label: 'Cement Stock',
          icon: Icons.inventory_2_outlined,
        ),
      if (allowed.contains(LiteModule.drawings))
        const _QuickActionItem(
          module: LiteModule.drawings,
          label: 'Drawings',
          icon: Icons.architecture_outlined,
        ),
      if (allowed.contains(LiteModule.weeklyReports))
        const _QuickActionItem(
          module: LiteModule.weeklyReports,
          label: 'Reports',
          icon: Icons.calendar_view_week_outlined,
        ),
      if (allowed.contains(LiteModule.tradeBills))
        const _QuickActionItem(
          module: LiteModule.tradeBills,
          label: 'Trade Bills',
          icon: Icons.receipt_long_outlined,
        ),
    ];
    return candidates.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final userName = (state.user?.fullName.trim().isNotEmpty ?? false)
        ? state.user!.fullName.trim()
        : persona.title;
    final initials = userName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final quickActions = _quickActions(state);
    final previewSites = state.sites.take(3).toList();

    final orgName = state.organizationName.trim();
    final headerSubtitle =
        (orgName.isNotEmpty && orgName.toLowerCase() != 'workspace')
        ? orgName
        : 'IRIS Construction';

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: LiteSidebarDrawer(persona: persona),
      body: Column(
        children: [
          // 1. Fixed Enterprise Top Header
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTokens.maxContentWidth,
                    ),
                    child: Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            key: GuidedTourTargets.menuButton,
                            tooltip: 'Open navigation menu',
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(
                              Icons.menu_rounded,
                              size: 22,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const IrisBrandLogo(size: 24),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                persona.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                headerSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: GuidedTourTargets.homeNotifications,
                          tooltip: 'Notifications',
                          onPressed: () => LiteNavigator.open(
                            context,
                            persona: persona,
                            module: LiteModule.notifications,
                          ),
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            size: 22,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        InkWell(
                          key: GuidedTourTargets.profileAvatar,
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => LiteNavigator.open(
                            context,
                            persona: persona,
                            module: LiteModule.settings,
                          ),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primary,
                            child: Text(
                              initials.isEmpty ? 'IR' : initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 2. Scrollable Dashboard Body
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await state.fetchLiveData(force: true);
                await load();
              },
              child: loading
                  ? const LiteStateView.loading()
                  : error != null
                  ? LiteStateView.error(error!, onRetry: load)
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppTokens.maxContentWidth,
                        ),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                          children: [
                            // Greeting card
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusMd,
                                ),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: KeyedSubtree(
                                key: GuidedTourTargets.homeGreeting,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_greeting()}, $userName',
                                        style: AppTokens.h1.copyWith(
                                          fontSize: 18,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        state.organizationName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        const SizedBox(height: 14),

                        // 2. Workspace Information Card (IRIS Lite)
                        IrisModuleCard(
                          key: GuidedTourTargets.homeSummary,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'IRIS Lite • ${LitePlan.monthlyLabel}/mo',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  heroTitle,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(heroSubtitle, style: AppTokens.caption),
                        const SizedBox(height: 16),

                        // 3. Role-Specific KPI Cards
                        ...buildRoleSections(context, state),

                        // 4. Permitted Quick Actions
                        if (quickActions.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text('Quick actions', style: AppTokens.h2),
                          const SizedBox(height: 10),
                          KeyedSubtree(
                            key: GuidedTourTargets.homeQuickActions,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final action in quickActions)
                                  ActionChip(
                                    avatar: Icon(
                                      action.icon,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    label: Text(
                                      action.label,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    backgroundColor: AppColors.surface,
                                    side: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    onPressed: () => LiteNavigator.open(
                                      context,
                                      persona: persona,
                                      module: action.module,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],

                        // 5. Assigned Sites / Projects Preview
                        if (previewSites.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          KeyedSubtree(
                            key: GuidedTourTargets.homeSites,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Active sites', style: AppTokens.h2),
                                TextButton(
                                  onPressed: () => LiteNavigator.open(
                                    context,
                                    persona: persona,
                                    module: LiteModule.sites,
                                  ),
                                  child: const Text('View all'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final site in previewSites) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: IrisModuleCard(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.domain_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            site.name,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (site.location.isNotEmpty)
                                            Text(
                                              site.location,
                                              style: AppTokens.caption,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                    ),
                                    IrisStatusBadge(
                                      label: site.status.isEmpty
                                          ? 'active'
                                          : site.status,
                                      tone: IrisStatusBadge.toneForStatus(
                                        site.status.isEmpty
                                            ? 'active'
                                            : site.status,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.module,
    required this.label,
    required this.icon,
  });

  final LiteModule module;
  final String label;
  final IconData icon;
}
