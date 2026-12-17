import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/team_roles.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/overview_widgets.dart';
import '../ai_brain/risk_alerts_screen.dart';
import '../audit_logs/audit_logs_screen.dart';
import '../projects/projects_screen.dart';
import '../sites/sites_screen.dart';
import '../users/users_screen.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../navigation/main_navigation_shell.dart';
import 'safety_officer_dashboard_body.dart';

/// Module 1 — Organisation Admin Dashboard
/// Implements the official Organization Admin Console matching the web console:
/// - Console header: Organization Admin Console, Infrys Build, Tenant ID
/// - Quick Actions: [+ Invite Member] [+ New Project]
/// - KPI metrics: Total Projects, Tracked Sites, Team Members, Audit Logs
/// - Team Roster & Role Assignments with [Manage Roster →]
/// - Active Civil Projects with [View All →]
/// - Recent Organization Audit Log with [Full Audit Ledger →]
/// Modules remain available via drawer / bottom navigation (not listed on this page).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().fetchLiveData(silent: true);
      }
    });
  }

  void _navigateToModule(Widget screen, int bottomTabIndex) {
    if (bottomTabIndex >= 0) {
      final shellState = MainNavigationShell.of(context);
      if (shellState != null) {
        shellState.switchTab(bottomTabIndex);
        return;
      }
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _showInviteMemberModal(BuildContext context) {
    final emailCtrl = TextEditingController();
    String selectedRole = 'Site Engineer';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Invite Organization Member',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email Address', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedRole,
                decoration: const InputDecoration(labelText: 'Canonical Role', border: OutlineInputBorder()),
                items: TeamRoles.all
                    .map((r) => DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (val) => setModalState(() => selectedRole = val ?? selectedRole),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF075B43),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                  label: const Text('Send Invitation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    final email = emailCtrl.text.trim();
                    if (!email.contains('@')) return;
                    final messenger = ScaffoldMessenger.of(context);
                    final appState = context.read<AppState>();
                    Navigator.pop(ctx);
                    final res = await appState.addInvitation(email, selectedRole);
                    messenger.showSnackBar(
                      SnackBar(content: Text('${res['message']}')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNewProjectModal(BuildContext context) {
    final nameCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final valueCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Create New Civil Zone', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Zone Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: locationCtrl,
              decoration: const InputDecoration(labelText: 'Zone Location', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: valueCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Contract Value in rupees (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075B43),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.add_business_rounded, color: Colors.white, size: 18),
                label: const Text('Create Zone', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onPressed: () async {
                  final pName = nameCtrl.text.trim();
                  if (pName.isEmpty) return;
                  final value = parseAmount(valueCtrl.text);
                  if (value == null && valueCtrl.text.trim().isNotEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enter the contract value as a number in rupees, or leave it empty.')),
                    );
                    return;
                  }
                  final appState = context.read<AppState>();
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await appState.addProject(
                    Project(
                      id: ApiService().generateUuidV4(),
                      name: pName,
                      location: locationCtrl.text.trim(),
                      progress: 0,
                      progressTracked: false,
                      status: 'active',
                      startDate: formatDate(DateTime.now()),
                      endDate: '',
                      value: value == null ? 'Not recorded' : formatInr(value),
                      contractValue: value,
                      manager: '',
                      description: '',
                    ),
                  );
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Zone "$pName" saved to the shared database'
                            : (appState.lastMutationError ?? 'Zone "$pName" was not saved'),
                      ),
                      backgroundColor: ok ? const Color(0xFF075B43) : Colors.orange.shade800,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final isOrgAdmin = state.isOrgAdmin;
    final user = state.user;

    final orgName = state.organizationName;
    final tenantId = user?.organizationId ?? 'Not available';

    final totalProjects = state.display(DataSource.projects, state.totalProjectsCount);
    final trackedSites = state.display(DataSource.sites, state.trackedSitesCount);
    final teamMembers = state.display(DataSource.members, state.teamMembersCount);
    final auditLogsCount = state.auditLogsCount;
    final recentAudit = state.auditLogs.take(5).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 1),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Color(0xFF075B43)),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF075B43),
              child: const Text(
                'I',
                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isOrgAdmin
                        ? IrisHeaderStrings.t(state.languageCode, 'org_admin_console')
                        : (state.currentRole == UserRole.projectManager
                            ? IrisHeaderStrings.t(state.languageCode, 'project_manager_console')
                            : (state.currentRole == UserRole.siteManager
                                ? IrisHeaderStrings.t(state.languageCode, 'site_engineer_console')
                                : (state.currentRole == UserRole.financeManager
                                    ? IrisHeaderStrings.t(state.languageCode, 'finance_manager_console')
                                    : (state.isSafetyOfficer
                                        ? IrisHeaderStrings.t(state.languageCode, 'safety_officer_console')
                                        : IrisHeaderStrings.t(state.languageCode, 'team_member_console'))))),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    isOrgAdmin
                        ? orgName
                        : (user?.fullName ?? IrisHeaderStrings.t(state.languageCode, 'team_member')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [
          SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        color: const Color(0xFF075B43),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OverviewStatusBanner(
                sources: {
                  DataSource.projects,
                  DataSource.sites,
                  DataSource.members,
                  DataSource.invitations,
                  DataSource.auditLogs,
                },
              ),
              // 1. Console Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF075B43), Color(0xFF07211B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            isOrgAdmin
                                ? 'ORGANIZATION ADMIN CONSOLE'
                                : (state.currentRole == UserRole.projectManager
                                    ? 'MAIN ENGINEER / Zone MANAGER'
                                    : (state.currentRole == UserRole.siteManager
                                        ? 'SITE ENGINEER CONSOLE'
                                        : (state.currentRole == UserRole.financeManager
                                            ? 'FINANCE MANAGER CONSOLE'
                                            : (state.isSafetyOfficer
                                                ? 'SAFETY OFFICER CONSOLE'
                                                : 'TEAM MEMBER CONSOLE')))),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(alpha: 0.5),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.circle, color: Color(0xFF10B981), size: 6),
                              SizedBox(width: 4),
                              Text(
                                'Full Access',
                                style: TextStyle(
                                  color: Color(0xFF10B981),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isOrgAdmin ? orgName : (user?.fullName ?? 'Team Member'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isOrgAdmin
                          ? 'Administrator: ${user?.fullName ?? "Not available"} • Tenant ID: $tenantId'
                          : 'Role: ${state.isSafetyOfficer ? "Safety Officer" : (state.currentRole == UserRole.siteManager ? "Site Engineer" : state.currentRole.displayName)} • Organization: $orgName • Modules: ${(state.isSafetyOfficer || state.currentRole == UserRole.siteManager) ? 5 : (state.currentRole == UserRole.projectManager ? 9 : 11)}',
                      style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.85), height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    // Quick Action Buttons
                    Row(
                      children: [
                        if (isOrgAdmin) ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF8FAFC),
                                foregroundColor: const Color(0xFF075B43),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
                                ),
                              ),
                              icon: const Icon(Icons.person_add_rounded, size: 18, color: Color(0xFF075B43)),
                              label: const Text('Invite Member', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF075B43))),
                              onPressed: () => _showInviteMemberModal(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              icon: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
                              label: const Text('New Zone', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white)),
                              onPressed: () => _showNewProjectModal(context),
                            ),
                          ),
                        ] else ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF075B43),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.domain_rounded, size: 16),
                              label: const Text('My Active Sites', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              onPressed: () => _navigateToModule(const SitesScreen(), 3),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              icon: const Icon(Icons.groups_outlined, size: 16),
                              label: const Text('Daily Attendance', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              // Site Console (headcount) lives under Sites, not Workforce.
                              onPressed: () => _navigateToModule(const SitesScreen(), 3),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              if (state.isSafetyOfficer) ...[
                SafetyOfficerDashboardBody(
                  onOpenSites: () => _navigateToModule(const SitesScreen(), 3),
                ),
                const SizedBox(height: 24),
              ] else ...[
              // 3. The 4 Key KPI Metrics Cards (Exact counts & subtitles)
              Row(
                children: [
                  _buildKpiCard(
                    'Total Zones',
                    totalProjects,
                    '${state.display(DataSource.projects, state.activeProjectsCount)} active in execution',
                    const Color(0xFF1D5CE5),
                    Icons.business_center_outlined,
                    () => _navigateToModule(const ProjectsScreen(), 2),
                  ),
                  const SizedBox(width: 10),
                  _buildKpiCard(
                    'Tracked Construction Sites',
                    trackedSites,
                    '${state.display(DataSource.sites, metrics.activeSiteCount(state.sites))} active in field',
                    const Color(0xFF059669),
                    Icons.domain_rounded,
                    () => _navigateToModule(const SitesScreen(), 3),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildKpiCard(
                    'Team Members',
                    teamMembers,
                    isOrgAdmin
                        ? '${state.display(DataSource.invitations, state.pendingInvitationsCount)} pending invitations'
                        : 'In your organization',
                    const Color(0xFF7C3AED),
                    Icons.groups_outlined,
                    isOrgAdmin ? () => _navigateToModule(const UsersScreen(), -1) : null,
                  ),
                  const SizedBox(width: 10),
                  if (isOrgAdmin)
                    _buildKpiCard('Security & Audit Logs', auditLogsCount, 'Durable PostgreSQL Ledger', const Color(0xFF075B43), Icons.security_rounded,
                        () => _navigateToModule(const AuditLogsScreen(), -1))
                  else
                    _buildKpiCard(
                      'Open Issues',
                      state.display(DataSource.issues, state.openIssues.length),
                      'Across your sites',
                      const Color(0xFF075B43),
                      Icons.report_problem_outlined,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RiskAlertsScreen())),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              // 4. Team Roster & Role Assignments (4 members)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Team Roster & Role Assignments',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Canonical RBAC enforcement across 5 roles',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (isOrgAdmin)
                          TextButton(
                            onPressed: () => _navigateToModule(const UsersScreen(), -1),
                            child: const Text('Manage Roster →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5))),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('Directory (View Only)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                          ),
                      ],
                    ),
                    const Divider(height: 20),
                    // Member Rows from Database
                    if (state.employees.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text('No data available.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ),
                      )
                    else
                      ...state.employees.take(4).map(
                            (e) => _buildMemberRow(
                              e.name,
                              e.contact,
                              e.role,
                              e.status,
                              isLast: e == state.employees.take(4).last,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 5. Active Civil Projects
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Active Civil Zones',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Zone portfolio and field site allocations',
                                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => _navigateToModule(const ProjectsScreen(), 2),
                          child: const Text('View All →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5))),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    // Project Rows from Database
                    if (state.projects.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text('No data available.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ),
                      )
                    else
                      ...state.projects.take(6).map(
                            (p) => _buildProjectRow(
                              p.name,
                              '${p.location} • ${state.display(DataSource.sites, metrics.siteCountForProject(state.sites, p.id))} sites',
                              p.status,
                              p.id,
                              isLast: p == state.projects.take(6).last,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 6. Recent Organization Audit Log
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Recent Organization Audit Log',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Security actions, role modifications, and authorizations',
                                  style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: const Text('Audit Access', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _navigateToModule(const AuditLogsScreen(), -1),
                          child: const Text('Full Audit Ledger →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5))),
                        ),
                      ),
                      const Divider(height: 12),
                      // Audit Rows from Database
                      if (state.auditLogs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text('No data available.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          ),
                        )
                      else
                        ...recentAudit.map(
                              (a) => _buildAuditRow(
                                a.timestamp,
                                a.action,
                                '${a.module} (${a.recordId.length > 8 ? a.recordId.substring(0, 8) : a.recordId}...)',
                                a.userName,
                                a.id,
                                isLast: a == recentAudit.last,
                              ),
                            ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              ], // end non-safety-officer overview
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard(String title, String mainValue, String subValue, Color color, IconData icon, VoidCallback? onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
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
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    mainValue,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 2),
            Text(
              subValue,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildMemberRow(String name, String email, String role, String status, {bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF075B43).withValues(alpha: 0.08),
            child: Text(
              name.substring(0, 1).toUpperCase(),
              style: const TextStyle(color: Color(0xFF075B43), fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(email, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 2),
                Text(role, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF1D5CE5))),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Text(
              status,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectRow(String name, String sites, String status, String projectId, {bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF059669).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.business_center_outlined, color: Color(0xFF059669), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(sites, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(status, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF059669))),
          ),
          const SizedBox(width: 8),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => _navigateToModule(const ProjectsScreen(), 2),
            child: const Text('Console →', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5))),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditRow(String timestamp, String action, String resource, String source, String logId, {bool isLast = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF075B43).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    action,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF075B43), fontFamily: 'monospace'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                timestamp,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  resource,
                  style: const TextStyle(fontSize: 11, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  source,
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Log ID: $logId',
            style: const TextStyle(fontSize: 9, color: AppColors.textMuted, fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }

}
