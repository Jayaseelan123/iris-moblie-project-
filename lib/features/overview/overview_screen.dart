import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../projects/projects_screen.dart';
import '../sites/sites_screen.dart';
import '../users/users_screen.dart';
import '../reports/reports_screen.dart';
import '../audit_logs/audit_logs_screen.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../shared/components/overview_widgets.dart';

/// Overview Module — Executive Portfolio & Organization Overview
/// Displays comprehensive portfolio health, live PostgreSQL metrics,
/// audit activity logs, and quick navigation into sub-modules.
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.user;
    final orgName = state.organizationName;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Portfolio & Organization Overview', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync Live Data',
            onPressed: () => state.fetchLiveData(force: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const OverviewStatusBanner(sources: {DataSource.projects, DataSource.sites, DataSource.members, DataSource.auditLogs}),
              // Organization Banner Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF2FE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'ORGANIZATION PORTFOLIO OVERVIEW',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1D5CE5),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      orgName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user?.fullName ?? "Not signed in"} • ${state.currentRole.displayName}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4 Primary KPI Cards
              Row(
                children: [
                  Expanded(
                    child: _buildKpiCard(
                      title: 'TOTAL ProjectS',
                      value: state.display(DataSource.projects, state.totalProjectsCount),
                      subtitle: '${state.display(DataSource.projects, state.activeProjectsCount)} active',
                      color: const Color(0xFF1D5CE5),
                      icon: Icons.apartment_rounded,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProjectsScreen())),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildKpiCard(
                      title: 'TRACKED SITES',
                      value: state.display(DataSource.sites, state.sites.length),
                      subtitle: '${state.display(DataSource.sites, metrics.activeSiteCount(state.sites))} active in field',
                      color: const Color(0xFF059669),
                      icon: Icons.domain_rounded,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SitesScreen())),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildKpiCard(
                      title: 'TEAM MEMBERS',
                      value: state.display(DataSource.members, state.teamMembersCount),
                      subtitle: '${state.display(DataSource.members, state.activeMembers.length)} active',
                      color: const Color(0xFF7C3AED),
                      icon: Icons.people_outline_rounded,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersScreen())),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildKpiCard(
                      title: 'SECURITY & AUDIT',
                      value: state.auditLogsCount,
                      subtitle: 'Durable Ledger',
                      color: const Color(0xFFEA580C),
                      icon: Icons.shield_outlined,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AuditLogsScreen())),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Live Database Health Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.storage_rounded, color: state.isDatabaseConnected ? AppColors.success : AppColors.danger, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PostgreSQL Database',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Status: ${state.databaseHealthStatus.toUpperCase()}',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Module Quick Navigation Hub
              const Text(
                'Explore Organization Modules',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),

              _buildModuleRow(
                context,
                title: 'Construction Sites Module',
                subtitle: 'Manage physical sites, GPS coordinates, supervisor leads',
                icon: Icons.domain_rounded,
                color: const Color(0xFF059669),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SitesScreen())),
              ),
              const SizedBox(height: 10),
              _buildModuleRow(
                context,
                title: 'Users & Team Roster',
                subtitle: 'Member management, role assignments, invitations',
                icon: Icons.people_outline_rounded,
                color: const Color(0xFF1D5CE5),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UsersScreen())),
              ),
              const SizedBox(height: 10),
              _buildModuleRow(
                context,
                title: 'Zones Directory',
                subtitle: 'Civil engineering zones, milestones, task progress',
                icon: Icons.apartment_rounded,
                color: const Color(0xFF7C3AED),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProjectsScreen())),
              ),
              const SizedBox(height: 10),
              _buildModuleRow(
                context,
                title: 'Reports & Analytics',
                subtitle: 'Executive summaries, cost trends, daily logbooks',
                icon: Icons.assessment_outlined,
                color: const Color(0xFFEA580C),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(icon, size: 16, color: color),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

