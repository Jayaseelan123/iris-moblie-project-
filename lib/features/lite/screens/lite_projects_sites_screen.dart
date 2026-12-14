import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_modules.dart';
import '../../projects/project_plan_upgrade_screen.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class LiteProjectsSitesScreen extends StatefulWidget {
  const LiteProjectsSitesScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteProjectsSitesScreen> createState() =>
      _LiteProjectsSitesScreenState();
}

class _LiteProjectsSitesScreenState extends State<LiteProjectsSitesScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await context.read<AppState>().fetchLiveData(force: true);
  }

  void _openNewProject() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _NewProjectScreen(persona: widget.persona),
      ),
    );
  }

  void _openProjectDetails(Project project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _projectDetailsScreen(
          persona: widget.persona,
          projectId: project.id,
        ),
      ),
    );
  }

  void _openManageProjectTeam(Project project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _ManageProjectTeamScreen(persona: widget.persona, project: project),
      ),
    );
  }

  void _openAddSite(Project project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _AddSiteScreen(persona: widget.persona, project: project),
      ),
    );
  }

  Future<void> _openAddSiteFromHeader(List<Project> projects) async {
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a Zone first before adding a site.'),
        ),
      );
      return;
    }
    if (projects.length == 1) {
      _openAddSite(projects.first);
      return;
    }
    final chosen = await showModalBottomSheet<Project>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            const Text('Select Zone for New Site', style: AppTokens.h2),
            const SizedBox(height: 10),
            for (final p in projects)
              ListTile(
                leading: const Icon(Icons.business_center_outlined),
                title: Text(p.name),
                subtitle: p.location.trim().isNotEmpty
                    ? Text(p.location)
                    : null,
                onTap: () => Navigator.of(ctx).pop(p),
              ),
          ],
        ),
      ),
    );
    if (!mounted || chosen == null) return;
    _openAddSite(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final sites = state.sites;
    final isOrgAdmin =
        widget.persona == LitePersona.organizationAdmin || state.isOrgAdmin;
    final canCreateProject =
        isOrgAdmin || state.hasPermission(AppPermission.projectCreate);
    final canEditProject =
        isOrgAdmin || state.hasPermission(AppPermission.projectUpdate);
    final canCreateSite =
        isOrgAdmin ||
        state.hasPermission(AppPermission.projectCreate) ||
        state.hasPermission(AppPermission.projectUpdate);
    final loadErr = state.membershipError;

    final query = _searchQuery.trim().toLowerCase();
    final filteredProjects = query.isEmpty
        ? projects
        : projects.where((p) {
            return p.name.toLowerCase().contains(query) ||
                p.clientName.toLowerCase().contains(query) ||
                p.location.toLowerCase().contains(query) ||
                p.status.toLowerCase().contains(query);
          }).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Zones & Sites',
      activeModule: LiteModule.projects,
      onRefresh: _refresh,
      actions: [
        if (isOrgAdmin)
          IconButton(
            tooltip: 'Plan & Upgrade',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ProjectPlanUpgradeScreen(persona: widget.persona),
              ),
            ),
            icon: const Icon(Icons.workspace_premium_outlined),
          ),
        IconButton(
          icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
          tooltip: _showSearch ? 'Close search' : 'Search Zones',
          onPressed: () {
            setState(() {
              if (_showSearch) {
                _showSearch = false;
                _searchQuery = '';
                _searchController.clear();
              } else {
                _showSearch = true;
              }
            });
          },
        ),
      ],
      body: state.isLoading && projects.isEmpty
          ? const LiteStateView.loading()
          : (loadErr != null && projects.isEmpty)
          ? LiteStateView.error(loadErr, onRetry: _refresh)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                const Text(
                  'Unlimited Zones & Sites',
                  style: AppTokens.sectionLabel,
                ),
                const SizedBox(height: 4),
                const Text('Zones & Sites', style: AppTokens.h1),
                const SizedBox(height: 6),
                const Text(
                  'Manage Zone schedules, site start & end dates, and assigned teams.',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 14),
                if (canCreateProject || canCreateSite)
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (canCreateProject)
                        FilledButton.icon(
                          onPressed: _openNewProject,
                          icon: const Icon(Icons.add),
                          label: const Text('+ New Zone'),
                        ),
                      if (canCreateSite)
                        OutlinedButton.icon(
                          onPressed: () => _openAddSiteFromHeader(projects),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Sites'),
                        ),
                    ],
                  ),
                if (isOrgAdmin) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.workspace_premium_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Subscription: ${LitePlan.planId} (${LitePlan.monthlyLabel}/mo)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Zones: ${projects.length} · Sites: ${sites.length} · Team: ${state.activeMembers.length} · 0 AI credits',
                                style: AppTokens.caption,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => ProjectPlanUpgradeScreen(
                                persona: widget.persona,
                              ),
                            ),
                          ),
                          child: const Text('Plan & Upgrade'),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_showSearch) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search by Zone, client, or location…',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              tooltip: 'Clear search',
                              onPressed: () {
                                setState(() {
                                  _searchQuery = '';
                                  _searchController.clear();
                                });
                              },
                            )
                          : null,
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (projects.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.business_center_outlined,
                          size: 32,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No Zones created in this organization yet.',
                          textAlign: TextAlign.center,
                          style: AppTokens.body,
                        ),
                        if (canCreateProject) ...[
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _openNewProject,
                            child: const Text('+ New Zone'),
                          ),
                        ],
                      ],
                    ),
                  )
                else if (filteredProjects.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 32,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No Zones match "$_searchQuery".',
                          textAlign: TextAlign.center,
                          style: AppTokens.body,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _searchQuery = '';
                              _searchController.clear();
                            });
                          },
                          child: const Text('Clear Search'),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < filteredProjects.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _projectCard(
                      project: filteredProjects[i],
                      siteCount: sites
                          .where((s) => s.projectId == filteredProjects[i].id)
                          .length,
                      onOpenProject: () =>
                          _openProjectDetails(filteredProjects[i]),
                      onManageTeam: canEditProject
                          ? () => _openManageProjectTeam(filteredProjects[i])
                          : null,
                      onAddSite: canCreateSite
                          ? () => _openAddSite(filteredProjects[i])
                          : null,
                    ),
                  ],
              ],
            ),
    );
  }
}

class _projectCard extends StatelessWidget {
  const _projectCard({
    required this.project,
    required this.siteCount,
    required this.onOpenProject,
    this.onManageTeam,
    this.onAddSite,
  });

  final Project project;
  final int siteCount;
  final VoidCallback onOpenProject;
  final VoidCallback? onManageTeam;
  final VoidCallback? onAddSite;

  @override
  Widget build(BuildContext context) {
    final statusUpper = project.status.trim().isEmpty
        ? 'ACTIVE'
        : project.status.toUpperCase();
    final client = project.clientName.trim().isNotEmpty
        ? project.clientName.trim()
        : 'Client not recorded';
    final location = project.location.trim().isNotEmpty
        ? project.location.trim()
        : 'Location not recorded';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${project.name} — $statusUpper', style: AppTokens.cardTitle),
          const SizedBox(height: 4),
          Text(
            'Client: $client · $location · $siteCount site(s)',
            style: AppTokens.caption,
          ),
          if (siteCount == 0) ...[
            const SizedBox(height: 8),
            const Text(
              'No sites created under this Zone yet.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: onOpenProject,
                child: const Text('Open Zone'),
              ),
              if (onManageTeam != null)
                OutlinedButton(
                  onPressed: onManageTeam,
                  child: const Text('Manage Zone & Team'),
                ),
              if (onAddSite != null)
                OutlinedButton(
                  onPressed: onAddSite,
                  child: const Text('+ Add Site'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NewProjectScreen extends StatefulWidget {
  const _NewProjectScreen({required this.persona});

  final LitePersona persona;

  @override
  State<_NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<_NewProjectScreen> {
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clientCtrl.dispose();
    _locationCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
      _error = null;
    });
  }

  String _fmtDate(DateTime? dt) =>
      dt == null ? 'dd-mm-yyyy' : DateFormat('dd-MM-yyyy').format(dt);

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Zone Name is required.');
      return;
    }
    if (_startDate != null &&
        _endDate != null &&
        _endDate!.isBefore(_startDate!)) {
      setState(() => _error = 'End date cannot be earlier than start date.');
      return;
    }
    final rawVal = _valueCtrl.text.trim();
    double? contractValue;
    if (rawVal.isNotEmpty) {
      contractValue = double.tryParse(rawVal);
      if (contractValue == null || contractValue < 0) {
        setState(() => _error = 'Enter a valid non-negative contract value.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final state = context.read<AppState>();
    final project = Project(
      id: '',
      name: name,
      location: _locationCtrl.text.trim(),
      clientName: _clientCtrl.text.trim(),
      contractValue: contractValue,
      progress: 0,
      status: 'active',
      startDate: _startDate != null ? _fmtDate(_startDate) : 'Not set',
      endDate: _endDate != null ? _fmtDate(_endDate) : 'Not set',
      value: contractValue != null ? '$contractValue' : 'Not recorded',
      manager: '',
      description: '',
    );

    final ok = await state.addProject(project);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      setState(() {
        _error =
            state.lastMutationError ?? 'Could not create zone. Please retry.';
      });
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Zone "$name" created.')));
    final created = state.projects
        .where((p) => p.name.toLowerCase() == name.toLowerCase())
        .toList();
    if (created.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => _projectDetailsScreen(
            persona: widget.persona,
            projectId: created.first.id,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'New Zone',
      activeModule: LiteModule.projects,
      showBackButton: true,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.md),
          children: [
            const Text('New Zone', style: AppTokens.h1),
            const SizedBox(height: 6),
            const Text(
              'Create a new Zone under your authenticated organization.',
              style: AppTokens.caption,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Zone Name *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _clientCtrl,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Client Name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationCtrl,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Zone Location',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _valueCtrl,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Contract Value (optional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickDate(isStart: true),
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Start: ${_fmtDate(_startDate)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : () => _pickDate(isStart: false),
                    icon: const Icon(Icons.event_outlined, size: 16),
                    label: Text('End: ${_fmtDate(_endDate)}'),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Creating Zone…' : 'Create Zone'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _projectDetailsScreen extends StatelessWidget {
  const _projectDetailsScreen({required this.persona, required this.projectId});

  final LitePersona persona;
  final String projectId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final match = state.projects.where((p) => p.id == projectId).toList();
    if (match.isEmpty) {
      return LiteScaffold(
        persona: persona,
        title: 'Zone Details',
        activeModule: LiteModule.projects,
        body: const LiteStateView.empty('Zone not found.'),
      );
    }
    final project = match.first;
    final projectSites = state.sites
        .where((s) => s.projectId == project.id)
        .toList();
    final isOrgAdmin =
        persona == LitePersona.organizationAdmin || state.isOrgAdmin;
    final canEdit =
        isOrgAdmin || state.hasPermission(AppPermission.projectUpdate);
    final canAddSite =
        isOrgAdmin ||
        state.hasPermission(AppPermission.projectCreate) ||
        state.hasPermission(AppPermission.projectUpdate);

    return LiteScaffold(
      persona: persona,
      title: project.name,
      activeModule: LiteModule.projects,
      showBackButton: true,
      onRefresh: () => state.fetchLiveData(force: true),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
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
                  '${project.name} — ${project.status.toUpperCase()}',
                  style: AppTokens.h2,
                ),
                const SizedBox(height: 6),
                if (project.clientName.isNotEmpty)
                  Text('Client: ${project.clientName}', style: AppTokens.body),
                Text('Location: ${project.location}', style: AppTokens.body),
                Text(
                  'Schedule: ${project.startDate} to ${project.endDate}',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 4),
                Text(
                  'Sites: ${projectSites.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (canEdit)
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _ManageProjectTeamScreen(
                              persona: persona,
                              project: project,
                            ),
                          ),
                        ),
                        child: const Text('Manage Zone & Team'),
                      ),
                    if (canAddSite)
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _AddSiteScreen(
                              persona: persona,
                              project: project,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('+ Add Site'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Sites (${projectSites.length})', style: AppTokens.h2),
          const SizedBox(height: 8),
          if (projectSites.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No sites created under this Zone yet.',
                textAlign: TextAlign.center,
                style: AppTokens.caption,
              ),
            )
          else
            for (final site in projectSites)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${site.name} — ${site.status.toUpperCase()}',
                      style: AppTokens.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(site.location, style: AppTokens.caption),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ManageProjectTeamScreen extends StatefulWidget {
  const _ManageProjectTeamScreen({
    required this.persona,
    required this.project,
  });

  final LitePersona persona;
  final Project project;

  @override
  State<_ManageProjectTeamScreen> createState() =>
      _ManageProjectTeamScreenState();
}

class _ManageProjectTeamScreenState extends State<_ManageProjectTeamScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _locationCtrl;
  late String _status;
  final _inviteEmailCtrl = TextEditingController();
  String _inviteRole = 'civil_site_engineer';
  bool _savingProject = false;
  bool _sendingInvite = false;
  String? _error;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.project.name);
    _locationCtrl = TextEditingController(text: widget.project.location);
    _status =
        const [
          'active',
          'on_hold',
          'completed',
        ].contains(widget.project.status.toLowerCase())
        ? widget.project.status.toLowerCase()
        : 'active';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    _inviteEmailCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProject() async {
    if (_savingProject) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Zone Name is required.');
      return;
    }
    setState(() {
      _savingProject = true;
      _error = null;
      _statusMsg = null;
    });
    final state = context.read<AppState>();
    final ok = await state.editProject(
      widget.project.copyWith(
        name: name,
        location: _locationCtrl.text.trim(),
        status: _status,
      ),
    );
    if (!mounted) return;
    setState(() {
      _savingProject = false;
      if (ok) {
        _statusMsg = 'Zone updated.';
      } else {
        _error = state.lastMutationError ?? 'Failed to update zone.';
      }
    });
  }

  Future<void> _inviteToProject() async {
    if (_sendingInvite) return;
    final email = _inviteEmailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Enter a valid member email address.');
      return;
    }
    setState(() {
      _sendingInvite = true;
      _error = null;
      _statusMsg = null;
    });
    final res = await ApiService().createLiveInvitation(
      email: email,
      targetRole: _inviteRole,
      projectId: widget.project.id,
    );
    if (!mounted) return;
    final ok = res['success'] == true;
    if (ok) {
      _inviteEmailCtrl.clear();
      await context.read<AppState>().fetchLiveData(force: true);
    }
    if (!mounted) return;
    setState(() {
      _sendingInvite = false;
      if (ok) {
        _statusMsg = '${res['message'] ?? 'Team invitation sent.'}';
      } else {
        _error = '${res['message'] ?? 'Failed to assign team member.'}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final members = state.activeMembers;
    final ProjectInvites = state.invitations
        .where((i) => i.projectId == widget.project.id)
        .toList();
    final isOrgAdmin =
        widget.persona == LitePersona.organizationAdmin || state.isOrgAdmin;
    final canInvite =
        isOrgAdmin || state.hasPermission(AppPermission.membershipInvite);

    return LiteScaffold(
      persona: widget.persona,
      title: 'Manage Zone & Team',
      activeModule: LiteModule.projects,
      showBackButton: true,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.md),
          children: [
            const Text('Zone Information', style: AppTokens.h2),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              enabled: !_savingProject,
              decoration: const InputDecoration(
                labelText: 'Zone Name *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _locationCtrl,
              enabled: !_savingProject,
              decoration: const InputDecoration(
                labelText: 'Location',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Zone Status',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('ACTIVE')),
                DropdownMenuItem(value: 'on_hold', child: Text('ON HOLD')),
                DropdownMenuItem(value: 'completed', child: Text('COMPLETED')),
              ],
              onChanged: _savingProject
                  ? null
                  : (v) {
                      if (v != null) setState(() => _status = v);
                    },
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _savingProject ? null : _saveProject,
              child: Text(_savingProject ? 'Saving…' : 'Save Zone Changes'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
            if (_statusMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _statusMsg!,
                style: const TextStyle(
                  color: AppColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const Divider(height: 28),
            Text('Organization Team (${members.length})', style: AppTokens.h2),
            const SizedBox(height: 8),
            if (members.isEmpty)
              const Text(
                'No active organization members loaded.',
                style: AppTokens.caption,
              )
            else
              for (final m in members)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(m.name),
                  subtitle: Text(m.role, style: AppTokens.caption),
                ),
            if (ProjectInvites.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Zone Invitations (${ProjectInvites.length})',
                style: AppTokens.cardTitle,
              ),
              for (final inv in ProjectInvites)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(inv.email),
                  subtitle: Text(
                    '${inv.targetRole} · ${inv.status.toUpperCase()}',
                    style: AppTokens.caption,
                  ),
                ),
            ],
            if (canInvite) ...[
              const SizedBox(height: 14),
              const Text('Assign / Invite to Zone', style: AppTokens.cardTitle),
              const SizedBox(height: 8),
              TextField(
                controller: _inviteEmailCtrl,
                enabled: !_sendingInvite,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Member Email',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _inviteRole,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'organization_admin',
                    child: Text('Organization Admin'),
                  ),
                  DropdownMenuItem(
                    value: 'architect_design_engineer',
                    child: Text('Design Team'),
                  ),
                  DropdownMenuItem(
                    value: 'project_manager',
                    child: Text('Zone Manager'),
                  ),
                  DropdownMenuItem(
                    value: 'finance_manager',
                    child: Text('Accounts Manager'),
                  ),
                  DropdownMenuItem(
                    value: 'civil_site_engineer',
                    child: Text('Site Engineer'),
                  ),
                ],
                onChanged: _sendingInvite
                    ? null
                    : (v) {
                        if (v != null) setState(() => _inviteRole = v);
                      },
              ),
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: _sendingInvite ? null : _inviteToProject,
                child: Text(
                  _sendingInvite ? 'Assigning…' : 'Send Zone Invitation',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AddSiteScreen extends StatefulWidget {
  const _AddSiteScreen({required this.persona, required this.project});

  final LitePersona persona;
  final Project project;

  @override
  State<_AddSiteScreen> createState() => _AddSiteScreenState();
}

class _AddSiteScreenState extends State<_AddSiteScreen> {
  final _nameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
      _error = null;
    });
  }

  String _fmtDate(DateTime? dt) =>
      dt == null ? 'dd-mm-yyyy' : DateFormat('dd-MM-yyyy').format(dt);

  Future<void> _saveSite() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Site Name is required.');
      return;
    }
    if (_startDate != null &&
        _endDate != null &&
        _endDate!.isBefore(_startDate!)) {
      setState(() => _error = 'End date cannot be earlier than start date.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final state = context.read<AppState>();
    final site = SiteItem(
      id: '',
      name: name,
      projectId: widget.project.id,
      projectName: widget.project.name,
      location: _locationCtrl.text.trim(),
      supervisor: '',
      progress: 0,
      activeWorkers: 0,
      status: 'active',
      gpsCoordinates: '',
      lastUpdated: '',
    );

    final ok = await state.addSite(site);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      setState(() {
        _error =
            state.lastMutationError ?? 'Could not create site. Please retry.';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Site "$name" added to ${widget.project.name}.')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Add Site',
      activeModule: LiteModule.projects,
      showBackButton: true,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(AppTokens.md),
          children: [
            const Text('Add Site With Schedule Dates', style: AppTokens.h2),
            const SizedBox(height: 6),
            const Text(
              'Set Start Date and End Date to track site progress automatically.',
              style: AppTokens.caption,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Site Name *',
                hintText: 'e.g. Block A — Foundation',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _locationCtrl,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Location',
                hintText: 'e.g. Plot 42, Sarjapur Road',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Start Date', style: AppTokens.caption),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _saving ? null : () => _pickDate(isStart: true),
                        borderRadius: BorderRadius.circular(8),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                            suffixIcon: Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                            ),
                          ),
                          child: Text(
                            _fmtDate(_startDate),
                            style: TextStyle(
                              fontSize: 13.5,
                              color: _startDate == null
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('End Date', style: AppTokens.caption),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _saving ? null : () => _pickDate(isStart: false),
                        borderRadius: BorderRadius.circular(8),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                            suffixIcon: Icon(Icons.event_outlined, size: 16),
                          ),
                          child: Text(
                            _fmtDate(_endDate),
                            style: TextStyle(
                              fontSize: 13.5,
                              color: _endDate == null
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _saveSite,
                    child: Text(_saving ? 'Adding…' : 'Add Site'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
