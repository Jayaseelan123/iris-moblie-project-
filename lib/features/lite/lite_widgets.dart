import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../shared/design_system/app_tokens.dart';
import 'design_system/iris_lite_ui.dart';
import 'guided_tour/contextual_help_button.dart';
import 'guided_tour/guided_tour_targets.dart';
import 'lite_modules.dart';
import 'lite_navigator.dart';
import 'lite_persona.dart';
import 'lite_sidebar_drawer.dart';

class LiteScaffold extends StatelessWidget {
  const LiteScaffold({
    super.key,
    required this.persona,
    required this.title,
    required this.body,
    this.activeModule,
    this.showBackButton = false,
    this.actions,
    this.floatingActionButton,
    this.onRefresh,
    this.helpId,
    this.showModuleGuide = true,
  });

  final LitePersona persona;
  final String title;
  final Widget body;
  final LiteModule? activeModule;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;
  final String? helpId;
  final bool showModuleGuide;

  static LiteModule _inferActiveModule(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('zone') || lower.contains('project')) {
      return LiteModule.projects;
    }
    if (lower.contains('drawing')) return LiteModule.drawings;
    if (lower.contains('daily')) return LiteModule.dailyLogs;
    if (lower.contains('weekly')) return LiteModule.weeklyReports;
    if (lower.contains('trade bill') || lower.contains('bill')) {
      return LiteModule.tradeBills;
    }
    if (lower.contains('calculator') || lower.contains('tool')) {
      return LiteModule.calculators;
    }
    if (lower.contains('learning') || lower.contains('is-code')) {
      return LiteModule.learning;
    }
    if (lower.contains('team')) return LiteModule.team;
    if (lower.contains('storage')) return LiteModule.storageManagement;
    if (lower.contains('plan') || lower.contains('profile')) {
      return LiteModule.settings;
    }
    return LiteModule.overview;
  }

  @override
  Widget build(BuildContext context) {
    final content = onRefresh == null
        ? body
        : RefreshIndicator(onRefresh: onRefresh!, child: body);

    final resolvedActive = activeModule ?? _inferActiveModule(title);
    final isWidePersistent =
        !showBackButton && MediaQuery.of(context).size.width >= 900;

    final bodyContent = SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppTokens.maxContentWidth,
          ),
          child: content,
        ),
      ),
    );

    final guideAction = showModuleGuide
        ? ContextualHelpButton(
            helpId: helpId,
            module: resolvedActive,
          )
        : null;

    final showLearningAction =
        !showBackButton &&
        resolvedActive != LiteModule.learning &&
        LiteModuleCatalog.allows(persona, LiteModule.learning);

    final headerSubtitle = persona.title;

    final attachHeaderTourKey =
        !showBackButton &&
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: (showBackButton || isWidePersistent)
          ? null
          : LiteSidebarDrawer(
              persona: persona,
              activeModule: resolvedActive,
            ),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(61),
        child: KeyedSubtree(
          key: attachHeaderTourKey
              ? GuidedTourTargets.screenHeader(resolvedActive)
              : null,
          child: IrisAppHeader(
            title: title,
            subtitle: headerSubtitle,
            leading: showBackButton
                ? const BackButton(color: AppColors.textPrimary)
                : isWidePersistent
                ? null
                : Builder(
                    builder: (ctx) => IconButton(
                      tooltip: 'Open navigation menu',
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                      icon: const Icon(
                        Icons.menu_rounded,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
            automaticallyImplyLeading: false,
            actions: [
              if (showLearningAction)
                IconButton(
                  tooltip: 'Learning & IS Codes',
                  onPressed: () => LiteNavigator.open(
                    context,
                    persona: persona,
                    module: LiteModule.learning,
                  ),
                  icon: const Icon(
                    Icons.school_outlined,
                    size: 21,
                    color: AppColors.textSecondary,
                  ),
                ),
              ?guideAction,
              ...?actions,
            ],
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
      body: isWidePersistent
          ? Row(
              children: [
                LiteSidebarDrawer(
                  persona: persona,
                  activeModule: resolvedActive,
                  isPersistent: true,
                ),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
    );
  }
}

class LiteStateView extends StatelessWidget {
  const LiteStateView.loading({super.key})
      : message = 'Loading…',
        icon = Icons.sync_rounded,
        onRetry = null,
        _isLoading = true;

  const LiteStateView.empty(this.message, {super.key, this.onRetry})
      : icon = Icons.inbox_outlined,
        _isLoading = false;

  const LiteStateView.error(this.message, {super.key, this.onRetry})
      : icon = Icons.error_outline_rounded,
        _isLoading = false;

  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  final bool _isLoading;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasBoundedHeight = constraints.maxHeight.isFinite;
        final physics = hasBoundedHeight
            ? const AlwaysScrollableScrollPhysics()
            : const NeverScrollableScrollPhysics();

        if (_isLoading) {
          return ListView(
            shrinkWrap: !hasBoundedHeight,
            physics: physics,
            padding: const EdgeInsets.all(AppTokens.md),
            children: [
              for (var i = 0; i < 4; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: IrisCardDecoration.surface(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 14,
                        width: i.isEven ? 160 : 210,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 11,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        }

        final lower = message.toLowerCase();
        final isAiDisabled = lower.contains('ai features are disabled');
        final isUnauthorized =
            !_isLoading &&
            (lower.contains('session has expired') ||
                lower.contains('unauthorized'));
        final isNotFound =
            !_isLoading &&
            (lower.contains('not found') || lower.contains('404'));
        final isAccessDenied =
            !_isLoading &&
            !isAiDisabled &&
            !isUnauthorized &&
            (lower.contains('access denied') ||
                lower.contains('do not have permission') ||
                lower.contains('do not have access') ||
                lower.contains('not available for your role') ||
                lower.contains('access restricted') ||
                lower.contains('forbidden'));

        if (isAccessDenied) {
          LitePersona? resolvedPersona;
          try {
            resolvedPersona = LitePersonaResolver.resolve(
              context.read<AppState>(),
            );
          } catch (_) {
            resolvedPersona = null;
          }
          final safeReason = message.replaceAll(
            RegExp(
              r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
            ),
            'selected item',
          );
          return _AccessDeniedBody(
            roleTitle: resolvedPersona?.title,
            reason: safeReason,
            onRetry: onRetry,
            hasBoundedHeight: hasBoundedHeight,
            physics: physics,
          );
        }

        final displayIcon = isUnauthorized
            ? Icons.lock_clock_outlined
            : isNotFound
            ? Icons.search_off_rounded
            : isAiDisabled
            ? Icons.info_outline_rounded
            : icon;

        return ListView(
          shrinkWrap: !hasBoundedHeight,
          physics: physics,
          padding: const EdgeInsets.all(AppTokens.lg),
          children: [
            SizedBox(height: hasBoundedHeight ? 80 : 24),
            Icon(displayIcon, size: 42, color: AppColors.textMuted),
            const SizedBox(height: 12),
            if (isUnauthorized) ...[
              Text(
                'Session Expired',
                textAlign: TextAlign.center,
                style: AppTokens.h2,
              ),
              const SizedBox(height: 6),
            ] else if (isNotFound) ...[
              Text(
                'Resource Not Found',
                textAlign: TextAlign.center,
                style: AppTokens.h2,
              ),
              const SizedBox(height: 6),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTokens.body.copyWith(color: AppColors.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              Center(
                child: IrisPrimaryButton(
                  label: isUnauthorized ? 'Refresh Session' : 'Retry',
                  onPressed: onRetry,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _AccessDeniedBody extends StatelessWidget {
  const _AccessDeniedBody({
    this.moduleLabel,
    this.roleTitle,
    required this.reason,
    this.onRetry,
    required this.hasBoundedHeight,
    required this.physics,
  });

  final String? moduleLabel;
  final String? roleTitle;
  final String reason;
  final VoidCallback? onRetry;
  final bool hasBoundedHeight;
  final ScrollPhysics physics;

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    final canPop = nav.canPop();
    return ListView(
      shrinkWrap: !hasBoundedHeight,
      physics: physics,
      padding: const EdgeInsets.all(AppTokens.lg),
      children: [
        SizedBox(height: hasBoundedHeight ? 36 : 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: IrisCardDecoration.surface(elevated: true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.lock_outline_rounded,
                        size: 28,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Access Restricted',
                    textAlign: TextAlign.center,
                    style: AppTokens.h2,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "You don't have permission to access this module with your current role.",
                    textAlign: TextAlign.center,
                    style: AppTokens.body.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if ((moduleLabel != null && moduleLabel!.isNotEmpty) ||
                      (roleTitle != null && roleTitle!.isNotEmpty)) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (moduleLabel != null && moduleLabel!.isNotEmpty)
                            Text(
                              'Module: $moduleLabel',
                              style: AppTokens.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          if (roleTitle != null && roleTitle!.isNotEmpty) ...[
                            if (moduleLabel != null && moduleLabel!.isNotEmpty)
                              const SizedBox(height: 4),
                            Text(
                              'Current role: $roleTitle',
                              style: AppTokens.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                          if (reason.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              reason.trim(),
                              style: AppTokens.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () {
                      if (canPop) {
                        nav.popUntil((route) => route.isFirst);
                      } else if (onRetry != null) {
                        onRetry!();
                      }
                    },
                    icon: const Icon(Icons.dashboard_outlined, size: 18),
                    label: const Text('Go to Overview'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  if (canPop) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => nav.maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Go Back'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dedicated Access Denied screen for restricted routes in IRIS Lite.
class LiteAccessDeniedScreen extends StatelessWidget {
  const LiteAccessDeniedScreen({
    super.key,
    required this.persona,
    required this.module,
    this.reason =
        'Your current role or subscription does not include access to this module.',
  });

  final LitePersona persona;
  final LiteModule module;
  final String reason;

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: persona,
      title: module.label,
      activeModule: module,
      showBackButton: true,
      showModuleGuide: false,
      body: _AccessDeniedBody(
        moduleLabel: module.label,
        roleTitle: persona.title,
        reason: reason,
        hasBoundedHeight: true,
        physics: const AlwaysScrollableScrollPhysics(),
      ),
    );
  }
}

class LiteModuleGrid extends StatelessWidget {
  const LiteModuleGrid({
    super.key,
    required this.persona,
    required this.onOpen,
    this.exclude = const {},
  });

  final LitePersona persona;
  final void Function(LiteModule module) onOpen;
  final Set<LiteModule> exclude;

  static const _tileColors = [
    (AppColors.kpiProgressBg, AppColors.kpiProgress),
    (AppColors.kpiActualBg, AppColors.kpiActual),
    (AppColors.kpiWorkforceBg, AppColors.kpiWorkforce),
    (AppColors.primaryLight, AppColors.primary),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final financeAuthorized = state.hasPermission(AppPermission.financeBudgetView) ||
        state.hasPermission(AppPermission.financeInvoiceReview) ||
        state.hasPermission(AppPermission.financeInvoiceApprove);
    final modules = LiteModuleCatalog.authorizedModules(
      persona,
      financeAuthorized: financeAuthorized || persona == LitePersona.accountsManager || persona == LitePersona.organizationAdmin,
    ).where((m) => !exclude.contains(m)).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: modules.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        final module = modules[index];
        final colors = _tileColors[index % _tileColors.length];
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            onTap: () => onOpen(module),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: IrisCardDecoration.surface(elevated: true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.$1,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(module.icon, color: colors.$2, size: 20),
                  ),
                  Flexible(
                    child: Text(
                      module.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class LiteKpiChip extends StatelessWidget {
  const LiteKpiChip({
    super.key,
    required this.label,
    required this.value,
    this.color = AppColors.primary,
    this.background,
    this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = background ??
        (color == AppColors.kpiActual
            ? AppColors.kpiActualBg
            : color == AppColors.kpiWorkforce || color == AppColors.amber
                ? AppColors.kpiWorkforceBg
                : color == AppColors.info || color == AppColors.inProgress
                    ? AppColors.kpiActualBg
                    : AppColors.kpiProgressBg);
    return IrisStatCard(
      label: label,
      value: value,
      icon: icon,
      background: bg,
      foreground: color,
    );
  }
}

class LiteSupersededBanner extends StatelessWidget {
  const LiteSupersededBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: const Text(
        'SUPERSEDED — DO NOT USE FOR EXECUTION',
        style: TextStyle(
          color: AppColors.danger,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
