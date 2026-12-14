import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/models/overview_records.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_sidebar_drawer.dart';
import '../lite_widgets.dart';
import '../screens/lite_manual_check_screen.dart';

class LiteOrgAdminDashboard extends StatefulWidget {
  const LiteOrgAdminDashboard({
    super.key,
    required this.persona,
    @visibleForTesting this.initialOverview,
  });

  final LitePersona persona;
  final Map<String, dynamic>? initialOverview;

  @override
  State<LiteOrgAdminDashboard> createState() => _LiteOrgAdminDashboardState();
}

class _LiteOrgAdminDashboardState extends State<LiteOrgAdminDashboard> {
  final _liteApi = LiteApi();
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _overview = const {};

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

  @override
  void didUpdateWidget(covariant LiteOrgAdminDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialOverview != oldWidget.initialOverview &&
        widget.initialOverview != null) {
      _overview = widget.initialOverview!;
      _loading = false;
      _error = null;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final orgId = context.read<AppState>().user?.organizationId;
      final data = await _liteApi.overview(organizationId: orgId);
      if (!mounted) return;
      setState(() {
        _overview = data;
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

  Future<void> _refresh() async {
    await context.read<AppState>().fetchLiveData(force: true);
    await _load();
  }

  int? _intFromOverview(List<String> keys) {
    for (final k in keys) {
      final v = _overview[k];
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v != null) {
        final parsed = int.tryParse('$v');
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  num? _numFromOverview(List<String> keys) {
    for (final k in keys) {
      final v = _overview[k];
      if (v is num) return v;
      if (v != null) {
        final parsed = num.tryParse('$v');
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  String _formatInrCompact(num amount) {
    final f = NumberFormat.decimalPattern('en_IN');
    return '₹${f.format(amount.round())}';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final canFinance =
        state.hasPermission(AppPermission.financeBudgetView) ||
        state.hasPermission(AppPermission.financeInvoiceReview) ||
        state.hasPermission(AppPermission.financeInvoiceApprove) ||
        widget.persona == LitePersona.organizationAdmin;

    final activeProjectsCount =
        _intFromOverview(const [
          'active_projects',
          'active_projects_count',
          'project_count',
          'Projects_count',
        ]) ??
        state.projects.where((p) => p.status.toLowerCase() == 'active').length;
    final activeSitesCount =
        _intFromOverview(const [
          'active_sites',
          'active_sites_count',
          'site_count',
          'sites_count',
        ]) ??
        state.sites.where((s) => s.status.toLowerCase() == 'active').length;

    final activeDrawings = state.documents
        .where((d) => !d.status.toLowerCase().contains('superseded'))
        .toList();
    final currentDrawingsCount =
        _intFromOverview(const [
          'current_drawings',
          'active_drawings',
          'drawing_count',
          'documents_count',
        ]) ??
        activeDrawings.length;

    final todayHeadcount =
        _intFromOverview(const [
          'today_headcount',
          'headcount_today',
          'todays_headcount',
        ]) ??
        0;
    final sitesLoggedToday =
        _intFromOverview(const [
          'sites_logged_today',
          'sites_logged',
          'logged_sites_today',
        ]) ??
        0;
    final cementStockBags =
        _numFromOverview(const [
          'cement_stock_bags',
          'cement_closing_bags',
          'cement_stock',
        ]) ??
        0;

    final pendingBillsCount =
        _intFromOverview(const [
          'pending_trade_bills',
          'trade_bills_pending',
          'pending_bills',
        ]) ??
        0;
    final pendingBillsAmount =
        _numFromOverview(const [
          'pending_trade_bills_amount',
          'awaiting_accounts_amount',
          'trade_bills_pending_amount',
        ]) ??
        0;

    final pendingWeeklyReports =
        _intFromOverview(const [
          'pending_weekly_reports',
          'weekly_reports_pending',
        ]) ??
        0;

    final orgName = state.organizationName;
    final dateText = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());
    final activeSites = state.sites
        .where((s) => s.status.toLowerCase() == 'active')
        .toList();

    final summaryCards = <Widget>[
      _SummaryCard(
        title: 'Active Zones',
        value: '$activeProjectsCount',
        supportingText: '$activeSitesCount active sites · Unlimited plan',
        actionLabel: 'Open Active Zones',
        icon: Icons.business_center_outlined,
        accentColor: AppColors.kpiProgress,
        onTap: () => LiteNavigator.open(
          context,
          persona: widget.persona,
          module: LiteModule.projects,
        ),
      ),
      _SummaryCard(
        title: 'Current Drawings',
        value: '$currentDrawingsCount',
        supportingText: 'Auto-superseded revision control',
        actionLabel: 'Open Current Drawings',
        icon: Icons.architecture_outlined,
        accentColor: AppColors.info,
        onTap: () => LiteNavigator.open(
          context,
          persona: widget.persona,
          module: LiteModule.drawings,
        ),
      ),
      _SummaryCard(
        title: "Today's Headcount",
        value: '$todayHeadcount',
        supportingText:
            '$sitesLoggedToday site(s) logged · Cement stock ${cementStockBags.round()} bags',
        actionLabel: "Open Today's Headcount",
        icon: Icons.groups_2_outlined,
        accentColor: AppColors.kpiWorkforce,
        onTap: () => LiteNavigator.open(
          context,
          persona: widget.persona,
          module: LiteModule.dailyLogs,
        ),
      ),
      if (canFinance)
        _SummaryCard(
          title: 'Pending Trade Bills',
          value: '$pendingBillsCount',
          supportingText:
              '${_formatInrCompact(pendingBillsAmount)} awaiting Accounts',
          actionLabel: 'Open Pending Trade Bills',
          icon: Icons.receipt_long_outlined,
          accentColor: AppColors.amberDark,
          onTap: () => LiteNavigator.open(
            context,
            persona: widget.persona,
            module: LiteModule.tradeBills,
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isWidePersistent = width >= 900;
        final contentWidth = isWidePersistent ? width - 260 : width;
        final isNarrow = contentWidth < 360;
        final isTablet = contentWidth >= 680;
        final isDesktop = contentWidth >= 900;
        final hPad = isNarrow ? 12.0 : (isTablet ? 24.0 : 16.0);
        final displayName = (state.user?.fullName ?? '').trim();
        final initialsSource = displayName.isNotEmpty ? displayName : orgName;
        final parts = initialsSource
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .toList();
        final initials = parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : (initialsSource.length >= 2
                  ? initialsSource.substring(0, 2).toUpperCase()
                  : (initialsSource.isNotEmpty
                        ? initialsSource[0].toUpperCase()
                        : 'OA'));

        final mainArea = Column(
          children: [
            // 1. Fixed Top Application Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                isNarrow ? 6 : 12,
                8,
                isNarrow ? 6 : 12,
                8,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    children: [
                      if (!isWidePersistent)
                        Builder(
                          builder: (ctx) => IconButton(
                            tooltip: 'Open navigation menu',
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const Icon(
                              Icons.menu_rounded,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      Expanded(
                        child: isNarrow
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'IRIS Lite',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Organization Admin',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              )
                            : Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'IRIS Lite',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    'Organization Admin',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      IconButton(
                        tooltip: 'Notifications',
                        onPressed: () => LiteNavigator.open(
                          context,
                          persona: widget.persona,
                          module: LiteModule.notifications,
                        ),
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 2. Scrollable Dashboard Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 32),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Hero Welcome Banner (matching mockup UI structure with live org data)
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.border),
                                image: const DecorationImage(
                                  image: AssetImage(
                                    'assets/images/sites_hero_bg.jpg',
                                  ),
                                  fit: BoxFit.cover,
                                  opacity: 0.22,
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.94),
                                      Colors.white.withValues(alpha: 0.72),
                                    ],
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Welcome back, Admin!',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'IRIS Lite · ₹500/mo · Non-AI Workspace',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(orgName, style: AppTokens.h2),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Operations snapshot for $dateText',
                                      style: AppTokens.caption,
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: () => LiteNavigator.open(
                                            context,
                                            persona: widget.persona,
                                            module: LiteModule.drawings,
                                          ),
                                          child: const Text('Drawing Vault ↗'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () => LiteNavigator.open(
                                            context,
                                            persona: widget.persona,
                                            module: LiteModule.calculators,
                                          ),
                                          child: const Text(
                                            'Civil Calculators ↗',
                                          ),
                                        ),
                                        OutlinedButton(
                                          onPressed: () => Navigator.of(context)
                                              .push<void>(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      ManualCheckScreen(
                                                        persona: widget.persona,
                                                      ),
                                                ),
                                              ),
                                          child: const Text('Manual Check ↗'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (_loading)
                              const SizedBox(
                                height: 220,
                                child: LiteStateView.loading(),
                              )
                            else if (_error != null)
                              SizedBox(
                                height: 220,
                                child: LiteStateView.error(
                                  _error!,
                                  onRetry: _load,
                                ),
                              )
                            else ...[
                              // 3. Operations Summary Cards
                              if (isDesktop) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (
                                      var i = 0;
                                      i < summaryCards.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const SizedBox(width: 12),
                                      Expanded(child: summaryCards[i]),
                                    ],
                                  ],
                                ),
                              ] else if (!isTablet) ...[
                                for (
                                  var i = 0;
                                  i < summaryCards.length;
                                  i++
                                ) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  summaryCards[i],
                                ],
                              ] else ...[
                                for (
                                  var i = 0;
                                  i < summaryCards.length;
                                  i += 2
                                ) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: summaryCards[i]),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: i + 1 < summaryCards.length
                                            ? summaryCards[i + 1]
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                              const SizedBox(height: 18),

                              // 4. Site Schedule Progress
                              _SectionCard(
                                heading: 'Site Schedule Progress',
                                description: 'Start Date to End Date across active sites',
                                headerActionLabel: 'Zones & Sites',
                                onHeaderAction: () => LiteNavigator.open(
                                  context,
                                  persona: widget.persona,
                                  module: LiteModule.projects,
                                ),
                                child: activeSites.isEmpty
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'No sites added yet.',
                                            style: AppTokens.body,
                                          ),
                                          const SizedBox(height: 10),
                                          OutlinedButton(
                                            onPressed: () => LiteNavigator.open(
                                              context,
                                              persona: widget.persona,
                                              module: LiteModule.projects,
                                            ),
                                            child: const Text(
                                              'Open Zones & Sites',
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          for (final site in activeSites.take(
                                            5,
                                          ))
                                            _SiteScheduleRow(
                                              site: site,
                                              parentProject: state.projects
                                                  .where(
                                                    (p) =>
                                                        p.id == site.projectId,
                                                  )
                                                  .firstOrNull,
                                            ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 14),

                              // 5. Recent Working Drawings
                              _SectionCard(
                                heading: 'Recent Working Drawings',
                                description: 'Latest active revisions',
                                headerActionLabel: 'Drawings',
                                onHeaderAction: () => LiteNavigator.open(
                                  context,
                                  persona: widget.persona,
                                  module: LiteModule.drawings,
                                ),
                                child: activeDrawings.isEmpty
                                    ? const Text(
                                        'No drawings uploaded yet.',
                                        style: AppTokens.body,
                                      )
                                    : Column(
                                        children: [
                                          for (final doc in activeDrawings.take(
                                            5,
                                          ))
                                            _WorkingDrawingRow(doc: doc),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 14),

                              // 6. Quick Actions (Exact 3 actions)
                              _SectionCard(
                                heading: 'Quick Actions',
                                description: 'Role-scoped workflows',
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        alignment: Alignment.centerLeft,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                      ),
                                      onPressed: () => LiteNavigator.open(
                                        context,
                                        persona: widget.persona,
                                        module: LiteModule.weeklyReports,
                                      ),
                                      child: Text(
                                        'Weekly Site Reports ($pendingWeeklyReports pending) ↗',
                                      ),
                                    ),
                                    if (canFinance) ...[
                                      const SizedBox(height: 8),
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          alignment: Alignment.centerLeft,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                        ),
                                        onPressed: () => LiteNavigator.open(
                                          context,
                                          persona: widget.persona,
                                          module: LiteModule.tradeBills,
                                        ),
                                        child: Text(
                                          'Trade Bills ($pendingBillsCount pending · ${_formatInrCompact(pendingBillsAmount)}) ↗',
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        alignment: Alignment.centerLeft,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                      ),
                                      onPressed: () => LiteNavigator.open(
                                        context,
                                        persona: widget.persona,
                                        module: LiteModule.learning,
                                      ),
                                      child: const Text(
                                        'IS-Code Reference Tables & Site Videos ↗',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // 7. Purchase & Storage Operations (Org Admin)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusMd,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Purchase & Storage Operations',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    for (final mod in const [
                                      LiteModule.purchaseManagement,
                                      LiteModule.storageManagement,
                                      LiteModule.purchaseWeeklyReports,
                                      LiteModule.purchaseMonthlyReports,
                                      LiteModule.storageWeeklyReports,
                                      LiteModule.storageMonthlyReports,
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            alignment: Alignment.centerLeft,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 12,
                                            ),
                                          ),
                                          onPressed: () => LiteNavigator.open(
                                            context,
                                            persona: widget.persona,
                                            module: mod,
                                          ),
                                          icon: Icon(mod.icon, size: 18),
                                          label: Text('${mod.label} ↗'),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        return Scaffold(
          backgroundColor: AppColors.background,
          drawer: isWidePersistent
              ? null
              : LiteSidebarDrawer(
                  persona: widget.persona,
                  activeModule: LiteModule.overview,
                ),
          body: SafeArea(
            bottom: false,
            child: isWidePersistent
                ? Row(
                    children: [
                      LiteSidebarDrawer(
                        persona: widget.persona,
                        activeModule: LiteModule.overview,
                        isPersistent: true,
                      ),
                      Expanded(child: mainArea),
                    ],
                  )
                : mainArea,
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.value,
    required this.supportingText,
    required this.actionLabel,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String value;
  final String supportingText;
  final String actionLabel;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(supportingText, style: AppTokens.caption),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: onTap,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.heading,
    required this.description,
    required this.child,
    this.headerActionLabel,
    this.onHeaderAction,
  });

  final String heading;
  final String description;
  final Widget child;
  final String? headerActionLabel;
  final VoidCallback? onHeaderAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(heading, style: AppTokens.h2),
              if (headerActionLabel != null && onHeaderAction != null)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onHeaderAction,
                  child: Text(headerActionLabel!),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(description, style: AppTokens.caption),
          const Divider(height: 18),
          child,
        ],
      ),
    );
  }
}

class _SiteScheduleRow extends StatelessWidget {
  const _SiteScheduleRow({required this.site, required this.parentProject});

  final SiteItem site;
  final Project? parentProject;

  @override
  Widget build(BuildContext context) {
    final start = parentProject?.startDate.trim().isNotEmpty == true
        ? parentProject!.startDate
        : '—';
    final end = parentProject?.endDate.trim().isNotEmpty == true
        ? parentProject!.endDate
        : '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  site.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${site.progress.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('$start to $end', style: AppTokens.caption),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: (site.progress / 100).clamp(0.0, 1.0),
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.primary,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}

class _WorkingDrawingRow extends StatelessWidget {
  const _WorkingDrawingRow({required this.doc});
  final ProjectArtifact doc;

  @override
  Widget build(BuildContext context) {
    final rev = doc.revision.trim().isEmpty ? 'Rev 0' : doc.revision.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(
            Icons.description_outlined,
            size: 18,
            color: AppColors.info,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              doc.title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              rev,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
