import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../shared/design_system/app_tokens.dart';
import 'lite_modules.dart';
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
  });

  final LitePersona persona;
  final String title;
  final Widget body;
  final LiteModule? activeModule;
  final bool showBackButton;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Future<void> Function()? onRefresh;

  static LiteModule _inferActiveModule(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('Zone')) return LiteModule.projects;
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

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: (showBackButton || isWidePersistent)
          ? null
          : LiteSidebarDrawer(
              persona: persona,
              activeModule: resolvedActive,
            ),
      appBar: AppBar(
        leading: showBackButton ? const BackButton() : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w700)),
            Text(persona.title,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary)),
          ],
        ),
        actions: actions,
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
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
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

        return ListView(
          shrinkWrap: !hasBoundedHeight,
          physics: physics,
          padding: const EdgeInsets.all(AppTokens.lg),
          children: [
            SizedBox(height: hasBoundedHeight ? 80 : 24),
            Icon(icon, size: 42, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTokens.body.copyWith(color: AppColors.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              Center(
                child: FilledButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ),
            ],
          ],
        );
      },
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
        childAspectRatio: 1.25,
      ),
      itemBuilder: (context, index) {
        final module = modules[index];
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            onTap: () => onOpen(module),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(module.icon, color: AppColors.primary, size: 20),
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
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: AppTokens.caption.copyWith(fontSize: 11)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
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
