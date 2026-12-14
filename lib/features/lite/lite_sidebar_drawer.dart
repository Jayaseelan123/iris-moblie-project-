import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../features/organization/select_organization_screen.dart';
import '../../shared/components/iris_brand_logo.dart';
import '../../shared/components/sign_out_dialog.dart';
import 'lite_modules.dart';
import 'lite_navigator.dart';
import 'lite_persona.dart';

enum LiteSidebarStatus { loading, error, empty, ready }

class LiteSidebarItem {
  const LiteSidebarItem({
    required this.module,
    required this.label,
    required this.icon,
    required this.requiredAnyPermissions,
  });

  final LiteModule module;
  final String label;
  final IconData icon;
  final List<String> requiredAnyPermissions;
}

class LiteSidebarGroup {
  const LiteSidebarGroup({
    required this.id,
    required this.title,
    required this.icon,
    required this.items,
  });

  final String id;
  final String title;
  final IconData icon;
  final List<LiteSidebarItem> items;
}

class LiteSidebarState {
  const LiteSidebarState({
    required this.status,
    this.groups = const [],
    this.errorMessage,
  });

  final LiteSidebarStatus status;
  final List<LiteSidebarGroup> groups;
  final String? errorMessage;
}

/// Pure, deterministic sidebar builder driven by backend [RbacContext]
/// permissions and [LiteModuleCatalog] role rules. Never falls back to showing
/// unauthorized modules on loading, empty, or error states.
class LiteSidebarBuilder {
  LiteSidebarBuilder._();

  static const List<LiteSidebarGroup> _catalog = [
    LiteSidebarGroup(
      id: 'workspace',
      title: 'Workspace',
      icon: Icons.dashboard_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.overview,
          label: 'Overview',
          icon: Icons.dashboard_outlined,
          requiredAnyPermissions: [],
        ),
        LiteSidebarItem(
          module: LiteModule.notifications,
          label: 'Notifications',
          icon: Icons.notifications_outlined,
          requiredAnyPermissions: [],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'Projects_sites',
      title: 'Zones & Sites',
      icon: Icons.business_center_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.projects,
          label: 'Zones',
          icon: Icons.business_center_outlined,
          requiredAnyPermissions: [AppPermission.projectView],
        ),
        LiteSidebarItem(
          module: LiteModule.sites,
          label: 'Sites',
          icon: Icons.domain_rounded,
          requiredAnyPermissions: [
            AppPermission.projectView,
            AppPermission.executionView,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.team,
          label: 'Team',
          icon: Icons.groups_outlined,
          requiredAnyPermissions: [
            AppPermission.membershipView,
            AppPermission.organizationMemberManage,
          ],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'design_drawings',
      title: 'Design & Drawings',
      icon: Icons.architecture_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.drawings,
          label: 'Drawings',
          icon: Icons.architecture_outlined,
          requiredAnyPermissions: [
            AppPermission.designView,
            AppPermission.projectView,
          ],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'site_operations',
      title: 'Site Operations',
      icon: Icons.engineering_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.dailyLogs,
          label: 'Daily Logs',
          icon: Icons.event_available_outlined,
          requiredAnyPermissions: [
            AppPermission.executionView,
            AppPermission.executionDailyReportCreate,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.dailySummary,
          label: 'Daily Summary',
          icon: Icons.summarize_outlined,
          requiredAnyPermissions: [
            AppPermission.executionView,
            AppPermission.executionDailyReportCreate,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.headcount,
          label: 'Daily Headcount (14 Trades)',
          icon: Icons.groups_2_outlined,
          requiredAnyPermissions: [
            AppPermission.labourView,
            AppPermission.labourAttendanceMark,
            AppPermission.executionView,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.cementRegister,
          label: 'Cement Register',
          icon: Icons.inventory_2_outlined,
          requiredAnyPermissions: [
            AppPermission.executionView,
            AppPermission.executionDailyReportCreate,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.storageManagement,
          label: 'Storage Management',
          icon: Icons.cloud_outlined,
          requiredAnyPermissions: [
            AppPermission.executionView,
            AppPermission.projectView,
            AppPermission.designView,
          ],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'finance_reports',
      title: 'Finance & Reports',
      icon: Icons.receipt_long_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.weeklyReports,
          label: 'Weekly Reports',
          icon: Icons.bar_chart_rounded,
          requiredAnyPermissions: [
            AppPermission.reportView,
            AppPermission.executionView,
            AppPermission.financeBudgetView,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.tradeBills,
          label: 'Trade Bills',
          icon: Icons.receipt_long_outlined,
          requiredAnyPermissions: [
            AppPermission.financeBudgetView,
            AppPermission.financeInvoiceReview,
            AppPermission.financeInvoiceApprove,
            AppPermission.financeInvoiceCreate,
          ],
        ),
        LiteSidebarItem(
          module: LiteModule.purchaseManagement,
          label: 'Purchase Management',
          icon: Icons.shopping_bag_outlined,
          requiredAnyPermissions: [
            AppPermission.financeBudgetView,
            AppPermission.financeInvoiceReview,
            AppPermission.financeInvoiceApprove,
            AppPermission.financeInvoiceCreate,
          ],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'tools_resources',
      title: 'Tools & Resources',
      icon: Icons.menu_book_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.calculators,
          label: 'Tools',
          icon: Icons.calculate_outlined,
          requiredAnyPermissions: [],
        ),
        LiteSidebarItem(
          module: LiteModule.learning,
          label: 'Learning',
          icon: Icons.menu_book_outlined,
          requiredAnyPermissions: [],
        ),
      ],
    ),
    LiteSidebarGroup(
      id: 'account',
      title: 'Account',
      icon: Icons.credit_card_outlined,
      items: [
        LiteSidebarItem(
          module: LiteModule.settings,
          label: 'Plan',
          icon: Icons.credit_card_outlined,
          requiredAnyPermissions: [],
        ),
      ],
    ),
  ];

  static const List<LiteSidebarItem> _orderedTen = [
    LiteSidebarItem(
      module: LiteModule.overview,
      label: 'Overview',
      icon: Icons.dashboard_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.projects,
      label: 'Zones',
      icon: Icons.business_center_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.drawings,
      label: 'Drawings',
      icon: Icons.architecture_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.dailyLogs,
      label: 'Daily Logs',
      icon: Icons.event_available_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.weeklyReports,
      label: 'Weekly Reports',
      icon: Icons.bar_chart_rounded,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.tradeBills,
      label: 'Trade Bills',
      icon: Icons.receipt_long_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.calculators,
      label: 'Tools',
      icon: Icons.calculate_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.learning,
      label: 'Learning',
      icon: Icons.menu_book_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.team,
      label: 'Team',
      icon: Icons.groups_outlined,
      requiredAnyPermissions: [],
    ),
    LiteSidebarItem(
      module: LiteModule.settings,
      label: 'Plan',
      icon: Icons.credit_card_outlined,
      requiredAnyPermissions: [],
    ),
  ];

  /// Returns authorized items in the exact 10-item IRIS Lite sidebar order.
  static List<LiteSidebarItem> orderedFlatItems(LiteSidebarState state) {
    if (state.status != LiteSidebarStatus.ready) return const [];
    final authorizedModules = <LiteModule>{
      for (final g in state.groups)
        for (final item in g.items) item.module,
    };
    return [
      for (final item in _orderedTen)
        if (authorizedModules.contains(item.module)) item,
    ];
  }

  static LiteSidebarState build({
    required LitePersona persona,
    required RbacContext rbac,
    required bool isLoading,
    String? error,
    bool requireExplicitPermissions = true,
  }) {
    if (isLoading && rbac.explicitPermissions.isEmpty) {
      return const LiteSidebarState(status: LiteSidebarStatus.loading);
    }
    if (error != null &&
        error.trim().isNotEmpty &&
        rbac.explicitPermissions.isEmpty) {
      return LiteSidebarState(
        status: LiteSidebarStatus.error,
        errorMessage: error,
      );
    }
    if (requireExplicitPermissions && rbac.explicitPermissions.isEmpty) {
      return const LiteSidebarState(status: LiteSidebarStatus.empty);
    }

    final isOrgAdminRole =
        persona == LitePersona.organizationAdmin &&
        const {
          'organization_admin',
          'organization_owner',
          'platform_super_admin',
        }.contains(rbac.effectiveRoleId);
    final perms = isOrgAdminRole
        ? {
            ...rbac.effectivePermissions,
            ...RbacContext.permissionsForRole(rbac.effectiveRoleId),
          }
        : rbac.effectivePermissions;
    bool hasAny(List<String> required) {
      if (required.isEmpty) return true;
      if (perms.contains('*')) return true;
      return required.any(perms.contains);
    }

    final authorizedGroups = <LiteSidebarGroup>[];
    for (final group in _catalog) {
      final visibleItems = <LiteSidebarItem>[];
      for (final item in group.items) {
        if (!LiteModuleCatalog.allows(persona, item.module)) continue;
        if (!hasAny(item.requiredAnyPermissions)) continue;
        visibleItems.add(item);
      }
      if (visibleItems.isNotEmpty) {
        authorizedGroups.add(
          LiteSidebarGroup(
            id: group.id,
            title: group.title,
            icon: group.icon,
            items: visibleItems,
          ),
        );
      }
    }

    if (authorizedGroups.isEmpty) {
      return const LiteSidebarState(status: LiteSidebarStatus.empty);
    }
    return LiteSidebarState(
      status: LiteSidebarStatus.ready,
      groups: authorizedGroups,
    );
  }
}

class LiteSidebarDrawer extends StatelessWidget {
  const LiteSidebarDrawer({
    super.key,
    required this.persona,
    this.activeModule = LiteModule.overview,
    this.isPersistent = false,
  });

  final LitePersona persona;
  final LiteModule activeModule;
  final bool isPersistent;

  LiteModule get _normalizedActive {
    if (activeModule == LiteModule.sites) return LiteModule.projects;
    if (activeModule == LiteModule.dailySummary ||
        activeModule == LiteModule.headcount ||
        activeModule == LiteModule.cementRegister) {
      return LiteModule.dailyLogs;
    }
    return activeModule;
  }

  void _navigateTo(BuildContext context, LiteModule target) {
    final nav = Navigator.of(context);
    if (!isPersistent) {
      nav.pop(); // Close mobile drawer
    }
    if (target == _normalizedActive) return;
    if (target == LiteModule.overview && nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
      return;
    }
    LiteNavigator.open(
      context,
      persona: persona,
      module: target,
      replace: nav.canPop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final sidebarState = LiteSidebarBuilder.build(
      persona: persona,
      rbac: state.rbac,
      isLoading: state.isFetchingLive,
      error: state.membershipError,
      requireExplicitPermissions: state.isSignedIn,
    );
    final items = LiteSidebarBuilder.orderedFlatItems(sidebarState);
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = math.min(screenWidth * 0.82, 320.0);
    final orgName = state.organizationName.trim().isNotEmpty
        ? state.organizationName.trim()
        : (state.user?.organizationName.trim().isNotEmpty == true
              ? state.user!.organizationName.trim()
              : 'Workspace');
    final displayName = state.user?.fullName.trim() ?? '';

    final content = Column(
      children: [
        // 2. Compact 2-Line Sidebar Header
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 10,
            bottom: 10,
            left: 14,
            right: 14,
          ),
          decoration: const BoxDecoration(color: AppColors.primary),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IrisBrandLogo(
                    size: 24,
                    isDarkBackground: true,
                    showSubtitle: false,
                    isVertical: false,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        persona.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                displayName.isNotEmpty && displayName != orgName
                    ? '$orgName · $displayName'
                    : orgName,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Scrollable Navigation Items
        Expanded(
          child: switch (sidebarState.status) {
            LiteSidebarStatus.loading => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Loading authorized modules…'),
                  ],
                ),
              ),
            ),
            LiteSidebarStatus.error => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 36,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    sidebarState.errorMessage ?? 'Could not load permissions.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => state.fetchLiveData(force: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            LiteSidebarStatus.empty => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.business_outlined,
                    size: 36,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No authorized modules for this workspace.',
                    textAlign: TextAlign.center,
                  ),
                  if (state.memberships.length > 1) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SelectOrganizationScreen(),
                          ),
                        );
                      },
                      child: const Text('Select Organization'),
                    ),
                  ],
                ],
              ),
            ),
            LiteSidebarStatus.ready => ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = items[index];
                return _SidebarItemTile(
                  item: item,
                  selected: item.module == _normalizedActive,
                  onTap: () => _navigateTo(context, item.module),
                );
              },
            ),
          },
        ),

        // 7. Fixed Sidebar Footer (Sign out only)
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () =>
                  confirmAndSignOut(context, closeDrawerFirst: !isPersistent),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 17,
                      color: AppColors.danger,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Sign out',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (isPersistent) {
      return Container(
        width: 260,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(right: BorderSide(color: AppColors.border)),
        ),
        child: content,
      );
    }

    return Drawer(
      width: drawerWidth,
      backgroundColor: AppColors.surface,
      child: content,
    );
  }
}

class _SidebarItemTile extends StatelessWidget {
  const _SidebarItemTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final LiteSidebarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(
                item.icon,
                size: 17,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
