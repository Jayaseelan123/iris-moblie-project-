import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/constants/team_roles.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/overview_widgets.dart';
/// Module 10 — Team Management
/// Manage access, permissions, and invitations for Infrys Build:
/// - Header: Team Management
/// - Subtitle: Manage access, permissions, and invitations for Infrys Build
/// - Action: [+ Invite Member]
/// - Tab 1: Active Members (4)
///     1. Infrys (info@infrys.com, Organization Admin, active)
///     2. Test Nishanth (m94302070@gmail.com, Main Engineer / Project Manager, active)
///     3. Nishanth test (su9634285@gmail.com, Main Engineer / Project Manager, active)
///     4. tub279727 (tub279727@gmail.com, Site Engineer, active)
/// - Tab 2: Pending Invitations (2)
///     - jayaseelanravi07@gmail.com (Finance/Admin, pending, sent, 11/15/2026, [Resend] [Revoke])
///     - zenstudy0712@gmail.com (Finance/Admin, pending, sent, 11/15/2026, [Resend] [Revoke])
///     - Full Invitation History (accepted, cancelled, expired)
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  String _selectedRoleFilter = 'All';
  String _selectedStatusFilter = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).fetchLiveData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    final activeMembers = state.activeMembers;
    final pendingInvitations = state.invitations
        .where((i) => i.status.trim().toLowerCase() == 'pending')
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 10),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'team_management'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Team Data',
            onPressed: () => state.fetchLiveData(force: true),
          ),
          if (state.hasPermission(AppPermission.membershipInvite))
            IconButton(
              icon: const Icon(Icons.person_add_alt_1_rounded),
              tooltip: 'Invite Member',
              onPressed: () => _showInviteMemberModal(context, state),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const OverviewStatusBanner(sources: {DataSource.members, DataSource.invitations}),
              // 1. Header Banner matching console
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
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
                    const Text(
                      'Team Management',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Manage access, permissions, and invitations',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (state.hasPermission(AppPermission.membershipInvite)) ...[
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text(
                          'Invite Member',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        onPressed: () => _showInviteMemberModal(context, state),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Tab Navigation
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicatorColor: const Color(0xFF075B43),
                  indicatorWeight: 3,
                  labelColor: const Color(0xFF075B43),
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  onTap: (_) => setState(() {}),
                  tabs: [
                    Tab(text: 'Active Members (${state.display(DataSource.members, activeMembers.length)})'),
                    Tab(text: 'Pending Invitations (${state.display(DataSource.invitations, pendingInvitations.length)})'),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Search Bar
              TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: 'Search members by name, email, or role...',
                  hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                ),
              ),

              const SizedBox(height: 14),

              if (_tabController.index == 0) ...[
                Builder(
                  builder: (context) {
                    final roleOptions = <String>{
                      'All',
                      for (final m in activeMembers)
                        if (m.role.isNotEmpty) m.role,
                    }.toList();
                    final safeRole = roleOptions.contains(_selectedRoleFilter)
                        ? _selectedRoleFilter
                        : 'All';
                    return Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: safeRole,
                            decoration: InputDecoration(
                              labelText: 'Role',
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: AppColors.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: AppColors.border),
                              ),
                            ),
                            items: roleOptions
                                .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(
                                        r == 'All' ? 'All Roles' : r,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) => setState(
                                () => _selectedRoleFilter = v ?? 'All'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedStatusFilter,
                            decoration: InputDecoration(
                              labelText: 'Status',
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: AppColors.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: AppColors.border),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'All',
                                  child: Text('All Statuses',
                                      style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(
                                  value: 'active',
                                  child: Text('Active',
                                      style: TextStyle(fontSize: 12))),
                              DropdownMenuItem(
                                  value: 'inactive',
                                  child: Text('Inactive / Suspended',
                                      style: TextStyle(fontSize: 12))),
                            ],
                            onChanged: (v) => setState(
                                () => _selectedStatusFilter = v ?? 'All'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],

              // 3. Tab Content
              if (_tabController.index == 0)
                _buildActiveMembersView(context, state, activeMembers)
              else
                _buildInvitationsView(context, state, pendingInvitations),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      floatingActionButton: state.hasPermission(AppPermission.membershipInvite)
          ? FloatingActionButton.extended(
              heroTag: null,
              backgroundColor: const Color(0xFF075B43),
              icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.white),
              label: const Text(
                'Invite Member',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showInviteMemberModal(context, state),
            )
          : null,
    );
  }

  // ==========================================
  // VIEW: ACTIVE MEMBERS (4)
  // ==========================================
  Widget _buildActiveMembersView(BuildContext context, AppState state, List<Employee> members) {
    if (state.isFetchingLive && !state.has(DataSource.members) && members.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            children: [
              CircularProgressIndicator(color: Color(0xFF075B43)),
              SizedBox(height: 12),
              Text(
                'Loading team members...',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (state.failedSources.contains(DataSource.members) && members.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFCA5A5)),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded, size: 36, color: Color(0xFFDC2626)),
            const SizedBox(height: 10),
            const Text(
              'Could not load team members',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              state.fetchStatusMessage ?? 'Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF075B43),
                foregroundColor: Colors.white,
              ),
              onPressed: () => state.fetchLiveData(force: true),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final filtered = members.where((m) {
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          m.name.toLowerCase().contains(q) ||
          m.contact.toLowerCase().contains(q) ||
          m.role.toLowerCase().contains(q);
      final matchesRole =
          _selectedRoleFilter == 'All' || m.role == _selectedRoleFilter;
      final normStatus = m.status.trim().toLowerCase();
      final matchesStatus = _selectedStatusFilter == 'All' ||
          (_selectedStatusFilter == 'active'
              ? (normStatus == 'active' || normStatus.isEmpty)
              : (normStatus.isNotEmpty && normStatus != 'active'));
      return matchesSearch && matchesRole && matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'ACTIVE MEMBERS (${filtered.length})',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textSecondary, letterSpacing: 0.5),
          ),
        ),
        if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: const [
                Icon(Icons.person_off_outlined, size: 40, color: Color(0xFF94A3B8)),
                SizedBox(height: 10),
                Text('No data available.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                SizedBox(height: 4),
                Text('No active organization members found in the connected database.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          )
        else
          ...filtered.map((member) => _buildMemberCard(context, state, member)),
      ],
    );
  }

  Widget _buildMemberCard(BuildContext context, AppState state, Employee member) {
    Color avatarBg;
    Color avatarColor;

    if (member.role.contains('Admin')) {
      avatarBg = const Color(0xFFECFDF5);
      avatarColor = const Color(0xFF059669);
    } else if (member.role.contains('Zone Manager')) {
      avatarBg = const Color(0xFFEFF6FF);
      avatarColor = const Color(0xFF1D5CE5);
    } else {
      avatarBg = const Color(0xFFFEF3C7);
      avatarColor = const Color(0xFFD97706);
    }

    final initial = member.name.isNotEmpty ? member.name[0].toUpperCase() : 'M';
    final statusLabel =
        member.status.trim().isEmpty ? 'active' : member.status.trim().toLowerCase();
    final isActive = statusLabel == 'active';

    return InkWell(
      onTap: () => _showMemberDetailSheet(context, state, member),
      borderRadius: BorderRadius.circular(14),
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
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
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: avatarBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initial,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: avatarColor),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isActive ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: isActive ? const Color(0xFF059669) : const Color(0xFFDC2626),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  member.contact,
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  member.role,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1D5CE5)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.manage_accounts_rounded, size: 16, color: Color(0xFF075B43)),
            label: const Text(
              'Assign Role',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
            ),
            onPressed: () => _showAssignRoleModal(context, state, member),
          ),
        ],
      ),
      ),
    );
  }

  void _showMemberDetailSheet(
    BuildContext context,
    AppState state,
    Employee member,
  ) {
    final orgName = member.organizationName.isNotEmpty
        ? member.organizationName
        : (state.user?.organizationName ?? 'Current Organization');
    final statusText = member.status.trim().isEmpty ? 'Active' : member.status;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _detailRow('Member ID', member.id),
              _detailRow('Assigned Role', member.role),
              _detailRow('Organization', orgName),
              _detailRow('Account Status', statusText),
              _detailRow('Email', member.email.isNotEmpty ? member.email : '—'),
              _detailRow('Phone', member.phone.isNotEmpty ? member.phone : '—'),
              if (member.createdAt != null)
                _detailRow(
                  'Joined / Created',
                  member.createdAt!.toIso8601String().split('T').first,
                ),
              if (member.updatedAt != null)
                _detailRow(
                  'Last Updated',
                  member.updatedAt!.toIso8601String().split('T').first,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VIEW: PENDING INVITATIONS & INVITATION LEDGER
  // ==========================================
  Widget _buildInvitationsView(BuildContext context, AppState state, List<TeamInvitation> pendingList) {
    final allInvitations = state.invitations;
    final otherInvitations = allInvitations.where((i) => i.status != 'pending').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'PENDING INVITATIONS (${pendingList.length})',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textSecondary, letterSpacing: 0.5),
          ),
        ),
        if (pendingList.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: const [
                Icon(Icons.mail_outline_rounded, size: 36, color: Color(0xFF94A3B8)),
                SizedBox(height: 8),
                Text('No data available.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                SizedBox(height: 4),
                Text('No pending invitations awaiting acceptance in the connected database.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          )
        else
          ...pendingList.map((inv) => _buildPendingInvitationCard(context, state, inv)),

        const SizedBox(height: 20),

        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'INVITATION LEDGER & AUDIT TRAIL (${otherInvitations.length})',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.textSecondary, letterSpacing: 0.5),
          ),
        ),
        ...otherInvitations.map((inv) => _buildHistoricalInvitationCard(inv)),
      ],
    );
  }

  Widget _buildPendingInvitationCard(BuildContext context, AppState state, TeamInvitation inv) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD97706).withValues(alpha: 0.3)),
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
                  inv.email,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  inv.status.toUpperCase(),
                  style: const TextStyle(color: Color(0xFFD97706), fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Target Role: ${inv.targetRole}${inv.projectName != null && inv.projectName!.isNotEmpty ? ' • ${inv.projectName}' : ''}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Expires: ${inv.expires.split('T').first}',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () async {
                  final ok = await state.revokeInvitation(inv.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? 'Invitation for ${inv.email} revoked.'
                            : state.lastMutationError ?? 'The invitation was not revoked.',
                      ),
                    ),
                  );
                },
                child: const Text('Revoke', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075B43),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: () async {
                  final res = await state.resendInvitation(inv.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        res['success'] == true
                            ? 'Invitation resent to ${inv.email}!'
                            : (res['message']?.toString() ?? 'Failed to resend invitation.'),
                      ),
                    ),
                  );
                },
                child: const Text('Resend', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoricalInvitationCard(TeamInvitation inv) {
    Color statusBg;
    Color statusColor;

    switch (inv.status) {
      case 'accepted':
        statusBg = const Color(0xFFECFDF5);
        statusColor = const Color(0xFF059669);
        break;
      case 'expired':
        statusBg = const Color(0xFFF3F4F6);
        statusColor = const Color(0xFF6B7280);
        break;
      case 'cancelled':
      default:
        statusBg = const Color(0xFFFEE2E2);
        statusColor = const Color(0xFFDC2626);
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  inv.email,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(4)),
                child: Text(
                  inv.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            children: [
              Text(
                inv.targetRole,
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const Text(' • ', style: TextStyle(color: AppColors.textSecondary)),
              Text(
                'Delivery: ${inv.delivery}',
                style: TextStyle(
                  fontSize: 11,
                  color: inv.delivery == 'failed' ? const Color(0xFFDC2626) : AppColors.textMuted,
                  fontWeight: inv.delivery == 'failed' ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              const Text(' • ', style: TextStyle(color: AppColors.textSecondary)),
              Text(
                'Expires: ${inv.expires.split('T').first}',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          if (inv.deliveryError != null) ...[
            const SizedBox(height: 4),
            Text(
              '⚠️ ${inv.deliveryError}',
              style: const TextStyle(fontSize: 10, color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // MODAL: ASSIGN / CHANGE MEMBER ROLE
  // ==========================================
  void _showAssignRoleModal(BuildContext context, AppState state, Employee member) {
    String selectedRole = TeamRoles.all.contains(member.role) ? member.role : TeamRoles.defaultRole;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Assign Team Role',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Assign canonical platform role for ${member.name}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedRole,
                    decoration: InputDecoration(
                      labelText: 'Assigned Role (13 Canonical Roles)',
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                    items: TeamRoles.all.map((r) {
                      return DropdownMenuItem<String>(
                        value: r,
                        child: Text(r, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (v) => setModalState(() => selectedRole = v ?? selectedRole),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF075B43),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: const Text(
                        'Assign Role',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        showNotSavedNotice(this.context, 'Role assignment');
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // MODAL: INVITE MEMBER
  // ==========================================
  static final RegExp _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  static bool _isProjectRequired(String role) {
    switch (role) {
      case 'Main Engineer / Project Manager':
      case 'Architect / Design Engineer':
      case 'Site Engineer':
      case 'Site Supervisor':
      case 'QA/QC Engineer':
      case 'Safety Officer':
      case 'Subcontractor':
      case 'Auditor / Client':
      case 'Promoter / Developer':
        return true;
      default:
        return false;
    }
  }

  static bool _isOrgWideRole(String role) {
    switch (role) {
      case 'Organization Admin':
      case 'Management':
      case 'Finance/Admin':
      case 'Procurement Manager':
        return true;
      default:
        return false;
    }
  }

  static IconData _getScopeIcon(String role) {
    switch (role) {
      case 'Organization Admin':
        return Icons.admin_panel_settings_rounded;
      case 'Management':
        return Icons.domain_verification_rounded;
      case 'Promoter / Developer':
        return Icons.real_estate_agent_rounded;
      case 'Main Engineer / Project Manager':
        return Icons.engineering_rounded;
      case 'Architect / Design Engineer':
        return Icons.architecture_rounded;
      case 'Site Engineer':
        return Icons.construction_rounded;
      case 'Site Supervisor':
        return Icons.assignment_ind_rounded;
      case 'QA/QC Engineer':
        return Icons.verified_rounded;
      case 'Safety Officer':
        return Icons.health_and_safety_rounded;
      case 'Procurement Manager':
        return Icons.inventory_2_rounded;
      case 'Finance/Admin':
        return Icons.account_balance_wallet_rounded;
      case 'Subcontractor':
        return Icons.handyman_rounded;
      case 'Auditor / Client':
        return Icons.visibility_rounded;
      default:
        return Icons.shield_outlined;
    }
  }

  static String _getScopeBadgeLabel(String role, Project? project) {
    if (_isOrgWideRole(role)) {
      return project != null
          ? '🏢 Org-Wide (Primary: ${project.name})'
          : '🏢 Organization-Wide Scope';
    }
    if (project != null) {
      return '🏗️ Zone-Restricted: ${project.name}';
    }
    return '⚠️ Requires Zone Assignment';
  }

  static Color _getScopeBadgeColor(String role, Project? project) {
    if (_isOrgWideRole(role)) return const Color(0xFF1D5CE5);
    if (project != null) return const Color(0xFF059669);
    return const Color(0xFFDC2626);
  }

  static String _getRolePermissionsSummary(String role, Project? project) {
    final projectName = project != null ? project.name : 'Assigned Zone';
    switch (role) {
      case 'Organization Admin':
        return 'Full organization-wide authority across all 11 ERP modules: team administration, user roles, financial disbursements, purchase orders, and complete audit logs.';
      case 'Management':
        return 'Executive portfolio visibility: enterprise executive dashboards, cross-Zone progress tracking, milestone sign-offs, and company-wide financial metrics.';
      case 'Promoter / Developer':
        return Project != null
            ? 'Developer & investor oversight for $projectName: milestone completion monitoring, funding draw sign-offs, and executive reporting.'
            : 'Developer & investor oversight: milestone progress monitoring, statutory sign-offs, and draw approvals across assigned Zones.';
      case 'Main Engineer / Project Manager':
        return Project != null
            ? 'Complete engineering management for $projectName: technical drawing sign-offs, BOQ tracking, daily site execution approvals, and site engineer management.'
            : 'Engineering management: drawing approvals, BOQ tracking, site progress sign-offs, and operational oversight for the assigned zone.';
      case 'Architect / Design Engineer':
        return Project != null
            ? 'Architectural and design scope for $projectName: CAD/BIM drawing sets, design revision registers, technical specification sheets, and design RFIs.'
            : 'Design engineering: CAD/BIM revision tracking, architectural specifications, and drawing approvals for the assigned zone.';
      case 'Site Engineer':
        return Project != null
            ? 'Field execution on $projectName: daily work logging, labour attendance verification, concrete pour records, material receipts, and engineering inspection checklists.'
            : 'Field engineering: daily work logs, labour attendance, concrete pour records, and site inspection checklists for the assigned zone.';
      case 'Site Supervisor':
        return Project != null
            ? 'On-site trade supervision for $projectName: worker headcount verification, trade labour allocation, shift execution, and material delivery handovers.'
            : 'On-site supervision: shift trade allocation, labour headcount verification, and site work execution for the assigned zone.';
      case 'QA/QC Engineer':
        return Project != null
            ? 'Quality assurance and compliance for $projectName: inspection test plans (ITP), concrete cube test registers, and non-conformance reports (NCR).'
            : 'Quality assurance: inspection test plans, material quality certifications, and NCR registers for the assigned zone.';
      case 'Safety Officer':
        return Project != null
            ? 'HSE safety oversight for $projectName: daily toolbox talks, permit-to-work (PTW) authorisations, hazard mitigation registers, and safety compliance reports.'
            : 'HSE safety: hazard mitigation registers, toolbox talk logs, safety permit authorisations, and incident reports for the assigned zone.';
      case 'Procurement Manager':
        return Project != null
            ? 'Supply chain management scoped to $projectName: purchase requisitions (PR), vendor purchase orders (PO), delivery tracking, and store inventory.'
            : 'Supply chain management: vendor directory, material purchase requisitions, PO dispatch, and inventory controls across company Zones.';
      case 'Finance/Admin':
        return Project != null
            ? 'Accounting and payroll for $projectName: client invoice tracking, daily worker wage settlement, subcontractor claims, and petty cash logs.'
            : 'Financial administration: client invoices, daily worker payroll settlements, subcontractor payment claims, and cash flow records.';
      case 'Subcontractor':
        return Project != null
            ? 'Contracted trade package for $projectName: daily worker trade headcount logs, milestone completion proofs, and measurement-based payment claims.'
            : 'Contracted trade execution: labour trade headcounts and measurement-based payment claim submissions for the assigned zone.';
      case 'Auditor / Client':
        return Project != null
            ? 'Read-only audit access for $projectName: inspection of statutory permits, completed milestone certificates, quality records, and progress documentation.'
            : 'Read-only compliance audit: review of statutory permits, quality registers, and progress certificates on permitted Zones.';
      default:
        return 'Scoped operational access to authorized construction activities, site updates, and Zone documentation.';
    }
  }

  void _showInviteMemberModal(BuildContext context, AppState state) {
    final formKey = GlobalKey<FormState>();
    final emailCtrl = TextEditingController();
    final searchCtrl = TextEditingController();
    String selectedRole = TeamRoles.defaultRole;
    String selectedProjectId = '';
    String projectSearchQuery = '';
    bool isSubmitting = false;
    bool isLoadingProjects = false;
    bool didTriggerInitialProjectFetch = false;
    String? ProjectFetchError;
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final liveState = context.watch<AppState>();
            final activeOrgId = liveState.user?.organizationId ?? '';

            // Filter, clean, and deduplicate authenticated organization Projects
            final validProjectsMap = <String, Project>{};
            for (final p in liveState.projects) {
              final id = p.id.trim();
              if (id.isEmpty) continue;
              if (activeOrgId.isNotEmpty && p.organizationId.isNotEmpty && p.organizationId != activeOrgId) {
                continue;
              }
              final cleanName = p.name.trim();
              if (cleanName.isEmpty) continue;
              if (!validProjectsMap.containsKey(id)) {
                validProjectsMap[id] = p;
              }
            }
            final allOrgProjects = validProjectsMap.values.toList()
              ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

            Future<void> refreshProjects() async {
              if (isLoadingProjects) return;
              setModalState(() {
                isLoadingProjects = true;
                ProjectFetchError = null;
              });
              await liveState.fetchLiveData(silent: true, force: true);
              if (!ctx.mounted) return;
              final err = liveState.failedSources.contains(DataSource.projects)
                  ? 'Unable to load Zones. Tap retry.'
                  : null;
              setModalState(() {
                isLoadingProjects = false;
                ProjectFetchError = err;
              });
            }

            if (!didTriggerInitialProjectFetch && allOrgProjects.isEmpty && !liveState.isFetchingLive) {
              didTriggerInitialProjectFetch = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (ctx.mounted) refreshProjects();
              });
            }

            final isProjectReq = _isProjectRequired(selectedRole);
            final isOrgWide = _isOrgWideRole(selectedRole);

            final selectedProject = selectedProjectId.isNotEmpty
                ? validProjectsMap[selectedProjectId]
                : null;

            // Filtered Project list based on search query (always keep selectedProject so dropdown never asserts)
            final displayProjects = projectSearchQuery.isEmpty
                ? allOrgProjects
                : allOrgProjects.where((p) {
                    if (p.id == selectedProjectId) return true;
                    return p.name.toLowerCase().contains(projectSearchQuery.toLowerCase());
                  }).toList();

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.88,
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 18,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Drag Handle
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),

                        // Header: Title & Close Button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF075B43), size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Invite Team Member',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                              tooltip: 'Close',
                              onPressed: isSubmitting
                                  ? null
                                  : () {
                                      FocusScope.of(context).unfocus();
                                      Navigator.pop(ctx);
                                    },
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Error Banner
                        if (errorMessage != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFCA5A5)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    errorMessage!,
                                    style: const TextStyle(
                                      color: Color(0xFFB91C1C),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => setModalState(() => errorMessage = null),
                                  child: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFB91C1C)),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // 1. Invite Email Address
                        const Row(
                          children: [
                            Text(
                              'Invite Email Address',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(' *', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          enabled: !isSubmitting,
                          decoration: InputDecoration(
                            hintText: 'colleague@construction.com',
                            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            prefixIcon: const Icon(Icons.mail_outline_rounded, size: 18, color: Color(0xFF64748B)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF075B43), width: 1.5),
                            ),
                          ),
                          validator: (value) {
                            final trimmed = (value ?? '').trim().toLowerCase();
                            if (trimmed.isEmpty) {
                              return 'Email address is required.';
                            }
                            if (!_emailRegex.hasMatch(trimmed)) {
                              return 'Enter a valid email address (e.g. colleague@construction.com).';
                            }
                            final isExistingMember = state.employees.any(
                              (e) => e.email.trim().toLowerCase() == trimmed,
                            );
                            if (isExistingMember) {
                              return 'This email is already an active member of this organization.';
                            }
                            final hasPendingInvite = state.invitations.any(
                              (i) =>
                                  i.email.trim().toLowerCase() == trimmed &&
                                  i.status.trim().toLowerCase() == 'pending',
                            );
                            if (hasPendingInvite) {
                              return 'A pending invitation already exists for this email.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        // 2. Assigned Role (13 Canonical Roles)
                        const Row(
                          children: [
                            Text(
                              'Assigned Role',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(' *', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: selectedRole,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            prefixIcon: Icon(_getScopeIcon(selectedRole), size: 18, color: const Color(0xFF075B43)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF075B43), width: 1.5),
                            ),
                          ),
                          items: TeamRoles.all
                              .map((r) => DropdownMenuItem<String>(
                                    value: r,
                                    child: Text(r, overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setModalState(() {
                                      selectedRole = v;
                                      // If switched to org-wide role, Project selection becomes optional
                                      if (_isOrgWideRole(v) && selectedProjectId.isEmpty) {
                                        // Keep empty
                                      }
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Canonical ERP role determines feature permissions, approval gates, and site resource access.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 3. Assign Project (Required for Site Assignment)
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      isProjectReq
                                          ? 'Assign Zone (Required for Site Assignment)'
                                          : 'Assign Zone (Optional)',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isProjectReq)
                                    const Text(' *', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            if (isLoadingProjects || liveState.isFetchingLive)
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              InkWell(
                                onTap: isSubmitting ? null : refreshProjects,
                                borderRadius: BorderRadius.circular(6),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.refresh_rounded, size: 14, color: Color(0xFF075B43)),
                                      SizedBox(width: 3),
                                      Text('Refresh', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF075B43))),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (ProjectFetchError != null) ...[
                          const SizedBox(height: 4),
                          Text(ProjectFetchError!, style: const TextStyle(fontSize: 11, color: Color(0xFFDC2626), fontWeight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 6),

                        // Optional search box if many Projects
                        if (allOrgProjects.length > 4) ...[
                          TextFormField(
                            controller: searchCtrl,
                            enabled: !isSubmitting,
                            decoration: InputDecoration(
                              hintText: 'Filter Zones...',
                              hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                              prefixIcon: const Icon(Icons.search_rounded, size: 16, color: Color(0xFF94A3B8)),
                              filled: true,
                              fillColor: const Color(0xFFF8FAFC),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                            ),
                            onChanged: (q) => setModalState(() => projectSearchQuery = q.trim()),
                          ),
                          const SizedBox(height: 6),
                        ],

                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: selectedProjectId.isNotEmpty && validProjectsMap.containsKey(selectedProjectId)
                              ? selectedProjectId
                              : '',
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            prefixIcon: const Icon(Icons.business_center_outlined, size: 18, color: Color(0xFF64748B)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF075B43), width: 1.5),
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: '',
                              child: Text(
                                isOrgWide
                                    ? '-- Organization-Wide (All zones) --'
                                    : (allOrgProjects.isEmpty
                                        ? '-- No Zones Available --'
                                        : '-- Select Zone (Required) --'),
                                style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
                              ),
                            ),
                            ...displayProjects.map(
                              (p) => DropdownMenuItem<String>(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          validator: (value) {
                            if (isProjectReq && (value == null || value.trim().isEmpty)) {
                              return 'Please assign a Zone for $selectedRole.';
                            }
                            return null;
                          },
                          onChanged: isSubmitting
                              ? null
                              : (v) => setModalState(() => selectedProjectId = v ?? ''),
                        ),
                        const SizedBox(height: 14),

                        // 4. Dynamic Scope Summary Box
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(_getScopeIcon(selectedRole), size: 18, color: const Color(0xFF075B43)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Scope Summary: $selectedRole',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF075B43),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                    decoration: BoxDecoration(
                                      color: _getScopeBadgeColor(selectedRole, selectedProject).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: _getScopeBadgeColor(selectedRole, selectedProject).withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Text(
                                      _getScopeBadgeLabel(selectedRole, selectedProject),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _getScopeBadgeColor(selectedRole, selectedProject),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _getRolePermissionsSummary(selectedRole, selectedProject),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF334155),
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (selectedProject != null) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFA7F3D0)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF059669)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Assigned Zone: ${selectedProject.name}${selectedProject.location.isNotEmpty ? ' • ${selectedProject.location}' : ''}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF065F46),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else if (isOrgWide) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFBFDBFE)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.corporate_fare_rounded, size: 14, color: Color(0xFF1D5CE5)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Scope: Organization-wide access across ${state.organizationName}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF1E40AF),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFFBEB),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFFDE68A)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFFD97706)),
                                      SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Zone selection required to authorize field and operational access.',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF92400E),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // 5. Action Buttons: Close & Send Invitation
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: isSubmitting
                                    ? null
                                    : () {
                                        FocusScope.of(context).unfocus();
                                        Navigator.pop(ctx);
                                      },
                                child: const Text(
                                  'Close',
                                  style: TextStyle(
                                    color: Color(0xFF475569),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF075B43),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        FocusScope.of(context).unfocus();
                                        setModalState(() => errorMessage = null);
                                        if (!(formKey.currentState?.validate() ?? false)) {
                                          return;
                                        }
                                        final email = emailCtrl.text.trim().toLowerCase();
                                        setModalState(() => isSubmitting = true);

                                        final res = await state.addInvitation(
                                          email,
                                          selectedRole,
                                          projectId: selectedProjectId.isNotEmpty ? selectedProjectId : null,
                                          projectName: selectedProject?.name,
                                        );

                                        if (!ctx.mounted) return;
                                        if (res['success'] == true) {
                                          Navigator.pop(ctx);
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(this.context).showSnackBar(
                                            SnackBar(
                                              backgroundColor: const Color(0xFF075B43),
                                              behavior: SnackBarBehavior.floating,
                                              content: Row(
                                                children: [
                                                  const Icon(Icons.check_circle_rounded, color: Color(0xFF34D399), size: 18),
                                                  const SizedBox(width: 8),
                                                  Expanded(child: Text('${res['message']}')),
                                                ],
                                              ),
                                            ),
                                          );
                                        } else {
                                          setModalState(() {
                                            isSubmitting = false;
                                            errorMessage = res['message']?.toString() ?? 'Failed to send invitation.';
                                          });
                                        }
                                      },
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.send_rounded, size: 16),
                                          SizedBox(width: 8),
                                          Text(
                                            'Send Invitation',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
