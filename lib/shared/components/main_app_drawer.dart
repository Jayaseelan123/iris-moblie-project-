import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../features/approvals/approvals_screen.dart';
import '../../features/audit_logs/audit_logs_screen.dart';
import '../../features/claims/claims_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/finance/finance_screen.dart';
import '../../features/organization/select_organization_screen.dart';
import '../../features/operations/operations_screen.dart';
import '../../features/procurement/procurement_screen.dart';
import '../../features/projects/projects_screen.dart';
import '../../features/sites/sites_screen.dart';
import '../../features/users/users_screen.dart';
import '../../features/workforce/workforce_screen.dart';
import 'erp_module_access.dart';
import 'iris_brand_logo.dart';
import 'sign_out_dialog.dart';

/// Organisation Admin Drawer
/// Strictly presents ONLY the 11 official modules defined in the specification:
/// 1. Dashboard
/// 2. Operations
/// 3. Project
/// 4. Sites
/// 5. Finance
/// 6. Procurement
/// 7. Workforce
/// 8. Claims
/// 9. Approvals
/// 10. Team
/// 11. Audit Logs
class MainAppDrawer extends StatelessWidget {
  final int activeModuleIndex;
  final void Function(int index)? onTabSelected;

  const MainAppDrawer({
    super.key,
    this.activeModuleIndex = 0,
    this.onTabSelected,
  });

  void _navigateToModule(BuildContext context, Widget screen, int drawerIndex) {
    Navigator.pop(context); // Close drawer
    // Prefer shell tab switch using official drawer module index (1–5).
    if (onTabSelected != null && drawerIndex >= 1 && drawerIndex <= 5) {
      onTabSelected!(drawerIndex);
      return;
    }
    final target = screen is SizedBox ? const DashboardScreen() : screen;
    Navigator.push(context, MaterialPageRoute(builder: (_) => target));
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.user;
    final activeOrg = state.organizationName;
    final isOrgAdmin = state.isOrgAdmin;

    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          // 1. Header with Emerald Gradient & IRIS Brand Logo
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 18,
              bottom: 18,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF075B43), Color(0xFF08231D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IrisBrandLogo(
                  size: 34,
                  isDarkBackground: true,
                  showSubtitle: true,
                  isVertical: false,
                ),
                const SizedBox(height: 16),
                Text(
                  user?.fullName ?? 'Not signed in',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOrgAdmin
                      ? 'Organisation Admin • $activeOrg'
                      : '${state.currentRole.displayName} • $activeOrg',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // 2. All 11 modules available to every signed-in member
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                  _buildDrawerItem(
                    context,
                    index: 1,
                    icon: Icons.dashboard_rounded,
                    title: '1. Dashboard',
                    subtitle: 'Organisation Overview & KPIs',
                    onTap: () => _navigateToModule(context, const SizedBox(), 1),
                    isSelected: activeModuleIndex == 1,
                  ),
                  if (ErpModuleAccess.canView(state, ErpModule.operations))
                    _buildDrawerItem(
                      context,
                      index: 2,
                      icon: Icons.run_circle_outlined,
                      title: '2. Operations',
                      subtitle: 'Operational Updates & Tasks',
                      badge: state.display(DataSource.activities, state.inProgressActivitiesCount),
                      onTap: () => _navigateToModule(context, const OperationsScreen(), 2),
                      isSelected: activeModuleIndex == 2,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.projects))
                    _buildDrawerItem(
                      context,
                      index: 3,
                      icon: Icons.business_center_outlined,
                      title: '3. Zone',
                      subtitle: 'All Zones & Progress',
                      badge: state.display(DataSource.projects, state.projects.length),
                      onTap: () => _navigateToModule(context, const ProjectsScreen(), 3),
                      isSelected: activeModuleIndex == 3,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.sites))
                    _buildDrawerItem(
                      context,
                      index: 4,
                      icon: Icons.domain_rounded,
                      title: '4. Sites',
                      subtitle: 'Tracked Construction Sites',
                      badge: state.display(DataSource.sites, state.sites.length),
                      onTap: () => _navigateToModule(context, const SitesScreen(), 4),
                      isSelected: activeModuleIndex == 4,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.finance))
                    _buildDrawerItem(
                      context,
                      index: 5,
                      icon: Icons.account_balance_wallet_outlined,
                      title: '5. Finance',
                      subtitle: 'Income, Expenses & Budget',
                      onTap: () => _navigateToModule(context, const FinanceScreen(), 5),
                      isSelected: activeModuleIndex == 5,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.procurement))
                    _buildDrawerItem(
                      context,
                      index: 6,
                      icon: Icons.inventory_2_outlined,
                      title: '6. Procurement',
                      subtitle: 'Purchase Orders & Suppliers',
                      badge: state.display(DataSource.purchaseOrders, metrics.countByStatus(state.procurements.map((p) => p.status), 'submitted')),
                      onTap: () => _navigateToModule(context, const ProcurementScreen(), -1),
                      isSelected: activeModuleIndex == 6,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.workforce))
                    _buildDrawerItem(
                      context,
                      index: 7,
                      icon: Icons.groups_outlined,
                      title: '7. Workforce',
                      subtitle: 'Employees & Daily Attendance',
                      badge: state.display(DataSource.members, state.employees.length),
                      onTap: () => _navigateToModule(context, const WorkforceScreen(), -1),
                      isSelected: activeModuleIndex == 7,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.claims))
                    _buildDrawerItem(
                      context,
                      index: 8,
                      icon: Icons.receipt_long_outlined,
                      title: '8. Claims',
                      subtitle: 'Submitted Claims & Verification',
                      badge: state.pendingClaimsCount > 0 ? '${state.pendingClaimsCount}' : null,
                      badgeColor: AppColors.amberDark,
                      onTap: () => _navigateToModule(context, const ClaimsScreen(), -1),
                      isSelected: activeModuleIndex == 8,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.approvals))
                    _buildDrawerItem(
                      context,
                      index: 9,
                      icon: Icons.rule_folder_outlined,
                      title: '9. Approvals',
                      subtitle: 'Pending list · decisions on web console',
                      badge: state.pendingApprovalsCount > 0 ? '${state.pendingApprovalsCount}' : null,
                      badgeColor: AppColors.danger,
                      onTap: () => _navigateToModule(context, const ApprovalsScreen(), -1),
                      isSelected: activeModuleIndex == 9,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.team))
                    _buildDrawerItem(
                      context,
                      index: 10,
                      icon: Icons.people_outline_rounded,
                      title: '10. Team',
                      subtitle: 'Member Roster & Permissions',
                      badge: state.display(DataSource.members, state.employees.length),
                      onTap: () => _navigateToModule(context, const UsersScreen(), -1),
                      isSelected: activeModuleIndex == 10,
                    ),
                  if (ErpModuleAccess.canView(state, ErpModule.auditLogs))
                    _buildDrawerItem(
                      context,
                      index: 11,
                      icon: Icons.history_toggle_off_rounded,
                      title: '11. Audit Logs',
                      subtitle: 'Security & Activity History',
                      onTap: () => _navigateToModule(context, const AuditLogsScreen(), -1),
                      isSelected: activeModuleIndex == 11,
                    ),

                const Divider(height: 20),

                if (state.memberships.length > 1)
                  ListTile(
                    leading: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF1D5CE5), size: 22),
                    title: const Text('Switch Organization', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SelectOrganizationScreen()));
                    },
                  ),

                // Sign Out
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 22),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    isOrgAdmin ? 'End Organisation Admin session' : 'End Team Member session',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  onTap: () => confirmAndSignOut(context, closeDrawerFirst: true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required int index,
    required IconData icon,
    required String title,
    String? subtitle,
    String? badge,
    Color? badgeColor,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: isSelected ? const Color(0xFF075B43).withValues(alpha: 0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          leading: Icon(
            icon,
            color: isSelected ? const Color(0xFF075B43) : const Color(0xFF1D5CE5),
            size: 22,
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isSelected ? const Color(0xFF075B43) : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              fontSize: 13,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                )
              : null,
          trailing: badge != null
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor ?? const Color(0xFF1D5CE5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                )
              : const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
