import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class _LiteRoleOption {
  const _LiteRoleOption({
    required this.backendId,
    required this.dropdownLabel,
    required this.displayRole,
    required this.deviceAccess,
  });

  final String backendId;
  final String dropdownLabel;
  final String displayRole;
  final String deviceAccess;
}

const List<_LiteRoleOption> _kLiteInviteRoles = [
  _LiteRoleOption(
    backendId: 'organization_admin',
    dropdownLabel: 'Organization Admin — Web + Mobile',
    displayRole: 'Organization Owner',
    deviceAccess: 'Web + Mobile',
  ),
  _LiteRoleOption(
    backendId: 'architect_design_engineer',
    dropdownLabel: 'Design Team — Web + Mobile · Zero Bills',
    displayRole: 'Architect / Design Engineer',
    deviceAccess: 'Web + Mobile · Zero Bills',
  ),
  _LiteRoleOption(
    backendId: 'project_manager',
    dropdownLabel: 'Zone Manager — Web + Mobile',
    displayRole: 'Main Engineer / Zone Manager',
    deviceAccess: 'Web + Mobile',
  ),
  _LiteRoleOption(
    backendId: 'finance_manager',
    dropdownLabel: 'Accounts Manager — Web + Mobile',
    displayRole: 'Finance/Admin',
    deviceAccess: 'Web + Mobile',
  ),
  _LiteRoleOption(
    backendId: 'civil_site_engineer',
    dropdownLabel: 'Site Engineer — Mobile App Only',
    displayRole: 'Site Engineer',
    deviceAccess: 'Mobile App Only',
  ),
];

final RegExp _kUuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

final RegExp _kEmailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class LiteTeamRolesScreen extends StatefulWidget {
  const LiteTeamRolesScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.onSendInvitation,
    @visibleForTesting this.onResendInvitation,
    @visibleForTesting this.onRevokeInvitation,
    @visibleForTesting this.initialInvitations,
  });

  final LitePersona persona;
  final List<TeamInvitation>? initialInvitations;
  final Future<Map<String, dynamic>> Function({
    required String email,
    required String targetRole,
    String? projectId,
  })?
  onSendInvitation;
  final Future<Map<String, dynamic>> Function(String id)? onResendInvitation;
  final Future<bool> Function(String id)? onRevokeInvitation;

  @override
  State<LiteTeamRolesScreen> createState() => _LiteTeamRolesScreenState();
}

class _LiteTeamRolesScreenState extends State<LiteTeamRolesScreen> {
  final _emailCtrl = TextEditingController();
  String _selectedRoleId = _kLiteInviteRoles.first.backendId;
  String? _selectedProjectId;
  String _inviteFilter = 'ALL';
  bool _submitting = false;
  bool _invActionBusy = false;
  String? _emailError;
  String? _submitError;
  String? _submitSuccess;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      if (widget.persona == LitePersona.organizationAdmin &&
          state.user != null &&
          state.activeMembers.isEmpty &&
          state.invitations.isEmpty &&
          !state.isLoading) {
        state.fetchLiveData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await context.read<AppState>().fetchLiveData(force: true);
  }

  String _safeMemberName(Employee m) {
    final name = m.name.trim();
    if (name.isEmpty ||
        _kUuidPattern.hasMatch(name) ||
        name == 'Name not recorded') {
      if (m.email.trim().isNotEmpty) return m.email.trim();
      return 'Team Member';
    }
    return name;
  }

  String _effectiveInvitationStatus(TeamInvitation inv) {
    final raw = inv.status.trim().toUpperCase();
    if (raw == 'PENDING') {
      final dt = DateTime.tryParse(inv.expires.trim());
      if (dt != null && dt.isBefore(DateTime.now())) {
        return 'EXPIRED';
      }
    }
    return raw.isEmpty ? 'PENDING' : raw;
  }

  Future<void> _resendInvitation(TeamInvitation inv) async {
    if (_invActionBusy) return;
    setState(() => _invActionBusy = true);
    try {
      final resender =
          widget.onResendInvitation ?? ApiService().resendLiveInvitation;
      final res = await resender(inv.id);
      if (!mounted) return;
      final ok = res['success'] == true;
      final msg = '${res['message'] ?? ''}'.trim();
      if (ok) {
        await context.read<AppState>().fetchLiveData(force: true);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.isNotEmpty
                ? msg
                : (ok ? 'Invitation resent.' : 'Unable to resend invitation.'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Resend failed: $e')));
    } finally {
      if (mounted) setState(() => _invActionBusy = false);
    }
  }

  Future<void> _revokeInvitation(TeamInvitation inv) async {
    if (_invActionBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke Invitation'),
        content: Text('Revoke the invitation sent to ${inv.email}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _invActionBusy = true);
    try {
      final revoker =
          widget.onRevokeInvitation ?? ApiService().revokeLiveInvitation;
      final ok = await revoker(inv.id);
      if (!mounted) return;
      if (ok) {
        await context.read<AppState>().fetchLiveData(force: true);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Invitation revoked.' : 'Unable to revoke invitation.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Revoke failed: $e')));
    } finally {
      if (mounted) setState(() => _invActionBusy = false);
    }
  }

  void _showMemberDetails(Employee member, String orgName) {
    final name = _safeMemberName(member);
    final roleOption = _resolveRoleOption(member.role);
    final roleLabel = member.role.trim().isNotEmpty
        ? member.role.trim()
        : roleOption.displayRole;
    final joined = member.createdAt != null
        ? DateFormat('dd MMM yyyy').format(member.createdAt!.toLocal())
        : null;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppTokens.h2),
              if (member.email.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(member.email.trim(), style: AppTokens.caption),
              ],
              const SizedBox(height: 14),
              _DetailLine(label: 'Role', value: roleLabel),
              _DetailLine(
                label: 'Status',
                value: member.status.trim().isNotEmpty
                    ? member.status.trim()
                    : 'Active',
              ),
              _DetailLine(
                label: 'Device Access',
                value: roleOption.deviceAccess,
              ),
              _DetailLine(
                label: 'Scope',
                value: member.organizationName.trim().isNotEmpty
                    ? member.organizationName.trim()
                    : orgName,
              ),
              if (joined != null) _DetailLine(label: 'Joined', value: joined),
              const SizedBox(height: 10),
              const Text(
                'Role and membership updates are managed in the IRIS web console.',
                style: AppTokens.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }

  _LiteRoleOption _resolveRoleOption(String rawRole) {
    final lower = rawRole.trim().toLowerCase().replaceAll(' ', '_');
    if (lower.contains('site')) return _kLiteInviteRoles[4];
    if (lower.contains('finance') || lower.contains('account')) {
      return _kLiteInviteRoles[3];
    }
    if (lower.contains('design') || lower.contains('architect')) {
      return _kLiteInviteRoles[1];
    }
    if (lower.contains('zone') ||
        lower.contains('project_manager') ||
        lower.contains('main_engineer')) {
      return _kLiteInviteRoles[2];
    }
    return _kLiteInviteRoles[0];
  }

  String _deviceAccessForRole(String rawRole) =>
      _resolveRoleOption(rawRole).deviceAccess;

  String _formatExpiry(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'No expiry recorded';
    final dt = DateTime.tryParse(trimmed);
    if (dt == null) return 'Expires $trimmed';
    return 'Expires ${DateFormat('dd MMM yyyy').format(dt.toLocal())}';
  }

  Future<void> _sendInvitation() async {
    if (_submitting) return;
    final state = context.read<AppState>();
    final canInvite =
        widget.persona == LitePersona.organizationAdmin ||
        state.hasPermission(AppPermission.membershipInvite);
    if (!canInvite) {
      setState(() {
        _submitError = 'You do not have permission to send invitations.';
      });
      return;
    }

    final cleanEmail = _emailCtrl.text.trim();
    if (cleanEmail.isEmpty) {
      setState(() {
        _emailError = 'Work Email is required.';
        _submitError = null;
        _submitSuccess = null;
      });
      return;
    }
    if (!_kEmailPattern.hasMatch(cleanEmail)) {
      setState(() {
        _emailError = 'Enter a valid work email address.';
        _submitError = null;
        _submitSuccess = null;
      });
      return;
    }
    final normalizedEmail = cleanEmail.toLowerCase();
    final hasMemberConflict = state.activeMembers.any(
      (m) => m.email.trim().toLowerCase() == normalizedEmail,
    );
    final hasPendingConflict = (widget.initialInvitations ?? state.invitations)
        .any(
          (inv) =>
              inv.email.trim().toLowerCase() == normalizedEmail &&
              _effectiveInvitationStatus(inv) == 'PENDING',
        );
    if (hasMemberConflict || hasPendingConflict) {
      setState(() {
        _emailError = hasMemberConflict
            ? '$cleanEmail is already an active member.'
            : 'A pending invitation already exists for $cleanEmail.';
        _submitError = null;
        _submitSuccess = null;
      });
      return;
    }

    setState(() {
      _submitting = true;
      _emailError = null;
      _submitError = null;
      _submitSuccess = null;
    });

    try {
      final sender =
          widget.onSendInvitation ??
          ({
            required String email,
            required String targetRole,
            String? projectId,
          }) => ApiService().createLiveInvitation(
            email: email,
            targetRole: targetRole,
            projectId: projectId,
          );

      final res = await sender(
        email: cleanEmail,
        targetRole: _selectedRoleId,
        projectId: _selectedProjectId,
      );
      if (!mounted) return;
      final ok = res['success'] == true;
      final msg = '${res['message'] ?? ''}'.trim();
      if (ok) {
        _emailCtrl.clear();
        await state.fetchLiveData(force: true);
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _submitSuccess = msg.isNotEmpty
              ? msg
              : 'Invitation sent to $cleanEmail.';
        });
      } else {
        setState(() {
          _submitting = false;
          _submitError = msg.isNotEmpty ? msg : 'Unable to send invitation.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final authorized = widget.persona == LitePersona.organizationAdmin;

    if (!authorized) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Team & Roles',
        body: const LiteStateView.error(
          'Access denied. Team & Roles is restricted to Organization Admin.',
        ),
      );
    }

    final orgName = state.organizationName.trim().isNotEmpty
        ? state.organizationName.trim()
        : (state.user?.organizationName.trim().isNotEmpty == true
              ? state.user!.organizationName.trim()
              : 'Organization');
    final members = state.activeMembers;
    final invitations = widget.initialInvitations ?? state.invitations;
    final projects = state.projects;
    final validProjectId = projects.any((p) => p.id == _selectedProjectId)
        ? _selectedProjectId
        : null;
    final pendingInvites = [
      for (final inv in invitations)
        if (_effectiveInvitationStatus(inv) == 'PENDING') inv,
    ];
    final acceptedInvites = [
      for (final inv in invitations)
        if (_effectiveInvitationStatus(inv) == 'ACCEPTED') inv,
    ];
    final filteredInvitations = switch (_inviteFilter) {
      'PENDING' => pendingInvites,
      'ACCEPTED' => acceptedInvites,
      'EXPIRED' => [
        for (final inv in invitations)
          if (_effectiveInvitationStatus(inv) == 'EXPIRED') inv,
      ],
      'REVOKED' => [
        for (final inv in invitations)
          if (_effectiveInvitationStatus(inv) == 'REVOKED' ||
              _effectiveInvitationStatus(inv) == 'CANCELLED')
            inv,
      ],
      _ => invitations,
    };
    final selectedRole = _kLiteInviteRoles.firstWhere(
      (r) => r.backendId == _selectedRoleId,
      orElse: () => _kLiteInviteRoles.first,
    );

    final readErrors = ApiService().readErrors;
    final membersErr = readErrors['Members'];
    final invitationsErr = readErrors['Invitations'];

    return LiteScaffold(
      persona: widget.persona,
      title: 'Team & Roles',
      onRefresh: _refresh,
      body: state.isLoading && members.isEmpty && invitations.isEmpty
          ? const LiteStateView.loading()
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: ListView(
                padding: const EdgeInsets.all(AppTokens.md),
                children: [
                  // 3. Page Title and Description
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Admin Only · 5 IRIS Lite Roles',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: 0.4,
                        ),
                      ),
                      Text('· $orgName', style: AppTokens.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Team & Roles',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Invite team members with unlimited seats. Site Engineers are automatically scoped to the IRIS Mobile App.',
                    style: AppTokens.caption,
                  ),
                  const SizedBox(height: 14),

                  // Team Summary Cards
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SummaryChip(
                        label: 'Active Members',
                        value: '${members.length}',
                      ),
                      _SummaryChip(
                        label: 'Pending Invites',
                        value: '${pendingInvites.length}',
                      ),
                      _SummaryChip(
                        label: 'Accepted',
                        value: '${acceptedInvites.length}',
                      ),
                      const _SummaryChip(label: 'Roles', value: '5'),
                      _SummaryChip(label: 'Zones', value: '${projects.length}'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Active Members Section
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active Members (${members.length})',
                          style: AppTokens.h2,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Role & device access summary · Tap a member for details',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 12),
                        if (membersErr != null && members.isEmpty)
                          LiteStateView.error(membersErr, onRetry: _refresh)
                        else if (members.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text(
                              'No active members returned.',
                              style: AppTokens.caption,
                            ),
                          )
                        else
                          for (var i = 0; i < members.length; i++) ...[
                            if (i > 0) const Divider(height: 16),
                            _MemberRow(
                              name: _safeMemberName(members[i]),
                              email: members[i].email.trim(),
                              roleLabel: members[i].role.trim().isNotEmpty
                                  ? members[i].role.trim()
                                  : _resolveRoleOption(members[i].role)
                                        .displayRole,
                              deviceAccess: _deviceAccessForRole(
                                members[i].role,
                              ),
                              onTap: () =>
                                  _showMemberDetails(members[i], orgName),
                            ),
                          ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 5. Invitations Section
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invitations (${invitations.length})',
                          style: AppTokens.h2,
                        ),
                        if (invitations.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Pending: ${pendingInvites.length} · Accepted: ${acceptedInvites.length}',
                            style: AppTokens.caption,
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final f in const [
                                  ('ALL', 'All'),
                                  ('PENDING', 'Pending'),
                                  ('ACCEPTED', 'Accepted'),
                                  ('EXPIRED', 'Expired'),
                                  ('REVOKED', 'Revoked'),
                                ]) ...[
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(f.$2),
                                      selected: _inviteFilter == f.$1,
                                      onSelected: (_) =>
                                          setState(() => _inviteFilter = f.$1),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (invitationsErr != null && invitations.isEmpty)
                          LiteStateView.error(invitationsErr, onRetry: _refresh)
                        else if (invitations.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text(
                              'No invitations sent yet.',
                              style: AppTokens.caption,
                            ),
                          )
                        else if (filteredInvitations.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text(
                              'No invitations in this status.',
                              style: AppTokens.caption,
                            ),
                          )
                        else
                          for (
                            var i = 0;
                            i < filteredInvitations.length;
                            i++
                          ) ...[
                            if (i > 0) const Divider(height: 16),
                            _InvitationRow(
                              email: filteredInvitations[i].email,
                              roleLabel:
                                  filteredInvitations[i].targetRole.isNotEmpty
                                  ? _resolveRoleOption(
                                      filteredInvitations[i].targetRole,
                                    ).displayRole
                                  : 'Role not specified',
                              projectLabel:
                                  (filteredInvitations[i].projectName
                                          ?.trim()
                                          .isNotEmpty ==
                                      true)
                                  ? filteredInvitations[i].projectName!.trim()
                                  : 'Organization-level',
                              expiryLabel: _formatExpiry(
                                filteredInvitations[i].expires,
                              ),
                              status: _effectiveInvitationStatus(
                                filteredInvitations[i],
                              ),
                              busy: _invActionBusy,
                              onResend: () =>
                                  _resendInvitation(filteredInvitations[i]),
                              onRevoke: () =>
                                  _revokeInvitation(filteredInvitations[i]),
                              onCopy: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text: filteredInvitations[i].email,
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Invitation email copied.'),
                                  ),
                                );
                              },
                            ),
                          ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Invite Team Member Form + 7. Device Policy + 8. Send Invitation
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Invite Team Member', style: AppTokens.h2),
                        const SizedBox(height: 2),
                        const Text(
                          'Select one of the 5 IRIS Lite roles',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailCtrl,
                          enabled: !_submitting,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: 'Work Email *',
                            hintText: 'name@company.com',
                            border: const OutlineInputBorder(),
                            isDense: true,
                            errorText: _emailError,
                          ),
                          onChanged: (_) {
                            if (_emailError != null ||
                                _submitError != null ||
                                _submitSuccess != null) {
                              setState(() {
                                _emailError = null;
                                _submitError = null;
                                _submitSuccess = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedRoleId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Role *',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            for (final role in _kLiteInviteRoles)
                              DropdownMenuItem(
                                value: role.backendId,
                                child: Text(
                                  role.dropdownLabel,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _submitting
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setState(() {
                                      _selectedRoleId = v;
                                      _submitError = null;
                                      _submitSuccess = null;
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String?>(
                          initialValue: validProjectId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Assign to Zone (Optional)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Organization-level only'),
                            ),
                            for (final p in projects)
                              DropdownMenuItem<String?>(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _submitting
                              ? null
                              : (v) => setState(() => _selectedProjectId = v),
                        ),
                        const SizedBox(height: 12),

                        // 7. Device Policy Information
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Device policy: Site Engineers log in via the IRIS Mobile App for live-camera GPS photos, 14-trade daily headcounts, and cement logging. Web desktop login is restricted for Site Engineers on Lite.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Selected role access: ${selectedRole.deviceAccess}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_submitError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _submitError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        if (_submitSuccess != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _submitSuccess!,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // 8. Send Invitation Action
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _submitting ? null : _sendInvitation,
                            child: Text(
                              _submitting
                                  ? 'Sending Invitation…'
                                  : 'Send Invitation',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          Text(label, style: AppTokens.caption),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: AppTokens.caption)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.email,
    required this.roleLabel,
    required this.deviceAccess,
    required this.onTap,
  });

  final String name;
  final String email;
  final String roleLabel;
  final String deviceAccess;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isMobileOnly = deviceAccess == 'Mobile App Only';
    final badgeColor = isMobileOnly ? AppColors.amberDark : AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (email.isNotEmpty && email != name) ...[
                    const SizedBox(height: 2),
                    Text(email, style: AppTokens.caption),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(roleLabel, style: AppTokens.caption),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: badgeColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          deviceAccess,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _InvitationRow extends StatelessWidget {
  const _InvitationRow({
    required this.email,
    required this.roleLabel,
    required this.projectLabel,
    required this.expiryLabel,
    required this.status,
    required this.busy,
    required this.onResend,
    required this.onRevoke,
    required this.onCopy,
  });

  final String email;
  final String roleLabel;
  final String projectLabel;
  final String expiryLabel;
  final String status;
  final bool busy;
  final VoidCallback onResend;
  final VoidCallback onRevoke;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'ACCEPTED' => AppColors.success,
      'PENDING' => AppColors.amberDark,
      'EXPIRED' || 'REVOKED' || 'CANCELLED' => AppColors.danger,
      _ => AppColors.textSecondary,
    };
    final canResend = status == 'PENDING' || status == 'EXPIRED';
    final canRevoke = status == 'PENDING';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                email,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: color.withValues(alpha: 0.45)),
              ),
              child: Text(
                status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$roleLabel · $projectLabel · $expiryLabel',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (canResend)
              OutlinedButton.icon(
                onPressed: busy ? null : onResend,
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('Resend'),
              ),
            if (canRevoke)
              OutlinedButton.icon(
                onPressed: busy ? null : onRevoke,
                icon: const Icon(Icons.cancel_outlined, size: 15),
                label: const Text('Revoke'),
              ),
            TextButton.icon(
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 15),
              label: const Text('Copy Email'),
            ),
          ],
        ),
      ],
    );
  }
}
