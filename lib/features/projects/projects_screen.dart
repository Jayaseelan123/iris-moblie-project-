import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/module_ai_sheet.dart';
import '../../shared/components/overview_widgets.dart';
import 'project_details_screen.dart';

/// Module 3 — Project Portfolio Screen
/// Displays active Projects and site operations directory matching the official web console:
/// - Header: Project Portfolio, Active Projects and site operations directory
/// - Top KPIs: Total Projects (19), Active Projects (19), Total Tracked Sites (2)
/// - Action: [+ Create Project] modal
/// - Directory of 19 Projects with exact status, location, sites count, contract value,
///   and interactive [View Project Dashboard →] navigation.
class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _projectsScreenState();
}

class _projectsScreenState extends State<ProjectsScreen> {
  String _selectedFilter = 'All';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().fetchLiveData(silent: true);
      }
    });
  }

  void _showCreateProjectModal(BuildContext context) {
    final nameCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime startDate = DateTime.now();
    DateTime? endDate;
    var step = 0;
    String? fieldError;

    const steps = [
      'Zone details',
      'Location',
      'Dates & value',
      'Review',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          Future<void> pickStart() async {
            final picked = await showDatePicker(
              context: ctx,
              initialDate: startDate,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) setModal(() => startDate = picked);
          }

          Future<void> pickEnd() async {
            final picked = await showDatePicker(
              context: ctx,
              initialDate: endDate ?? startDate.add(const Duration(days: 30)),
              firstDate: startDate,
              lastDate: DateTime(2100),
            );
            if (picked != null) setModal(() => endDate = picked);
          }

          bool validateStep() {
            setModal(() => fieldError = null);
            if (step == 0 && nameCtrl.text.trim().isEmpty) {
              setModal(() => fieldError = 'Zone name is required.');
              return false;
            }
            if (step == 1 && locationCtrl.text.trim().isEmpty) {
              setModal(() => fieldError = 'Location is required.');
              return false;
            }
            if (step == 2 &&
                valueCtrl.text.trim().isNotEmpty &&
                parseAmount(valueCtrl.text) == null) {
              setModal(() =>
                  fieldError = 'Enter contract value as a number, or leave empty.');
              return false;
            }
            return true;
          }

          Future<void> submit() async {
            final value = parseAmount(valueCtrl.text);
            final newProject = Project(
              id: ApiService().generateUuidV4(),
              name: nameCtrl.text.trim(),
              location: locationCtrl.text.trim(),
              progress: 0,
              progressTracked: false,
              status: 'active',
              startDate: formatDate(startDate),
              endDate: endDate == null ? '' : formatDate(endDate!),
              value: value == null ? 'Not recorded' : formatInr(value),
              contractValue: value,
              manager: '',
              description: descCtrl.text.trim(),
            );
            Navigator.pop(ctx);
            await reportSave(
              context,
              context.read<AppState>().addProject(newProject),
              'Zone "${newProject.name}" saved to the shared database',
            );
          }

          Widget stepBody() {
            switch (step) {
              case 0:
                return Column(
                  children: [
                    TextField(
                      controller: nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Zone name *',
                        border: OutlineInputBorder(),
                        helperText: 'Required. Use the official site/zone name.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                );
              case 1:
                return TextField(
                  controller: locationCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Zone location *',
                    border: OutlineInputBorder(),
                    helperText: 'City, site address, or landmark.',
                  ),
                );
              case 2:
                return Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Start date *'),
                      subtitle: Text(formatDate(startDate)),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: pickStart,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End date (optional)'),
                      subtitle: Text(
                        endDate == null ? 'Not set' : formatDate(endDate!),
                      ),
                      trailing: const Icon(Icons.event_outlined),
                      onTap: pickEnd,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: valueCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Contract value (₹, optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                );
              default:
                final value = parseAmount(valueCtrl.text);
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Name: ${nameCtrl.text.trim()}\n'
                    'Location: ${locationCtrl.text.trim()}\n'
                    'Start: ${formatDate(startDate)}\n'
                    'End: ${endDate == null ? 'Not set' : formatDate(endDate!)}\n'
                    'Value: ${value == null ? 'Not recorded' : formatInr(value)}\n'
                    'Description: ${descCtrl.text.trim().isEmpty ? '—' : descCtrl.text.trim()}',
                    style: const TextStyle(height: 1.45),
                  ),
                );
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Create zone',
                          style: TextStyle(
                            fontSize: 17,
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
                  Text(
                    'Step ${step + 1} of ${steps.length} — ${steps[step]}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (step + 1) / steps.length,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(4),
                    color: AppColors.primary,
                    backgroundColor: AppColors.border,
                  ),
                  const SizedBox(height: 16),
                  stepBody(),
                  if (fieldError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      fieldError!,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (step > 0)
                        TextButton(
                          onPressed: () => setModal(() {
                            fieldError = null;
                            step -= 1;
                          }),
                          child: const Text('Back'),
                        ),
                      const Spacer(),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () async {
                          if (!validateStep()) return;
                          if (step < steps.length - 1) {
                            setModal(() => step += 1);
                            return;
                          }
                          await submit();
                        },
                        child: Text(
                          step < steps.length - 1
                              ? 'Continue'
                              : 'Create zone',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final projects = state.projects.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.location.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.id.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_selectedFilter == 'All') return matchesSearch;
      if (_selectedFilter == 'Active') return matchesSearch && p.status.toLowerCase() == 'active';
      if (_selectedFilter == 'Active Sites') {
        return matchesSearch && metrics.activeSiteCountForProject(state.sites, p.id) > 0;
      }
      if (_selectedFilter == '0 Sites') {
        return matchesSearch && metrics.siteCountForProject(state.sites, p.id) == 0;
      }
      return matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Color(0xFF0E382F)),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              IrisHeaderStrings.t(state.languageCode, 'Zones'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textPrimary),
            ),
            const Text(
              'Active Zones and site operations directory',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IrisModuleAiAction(
            moduleName: 'Zones',
            suggestedQuestions: const [
              'Help me set up a new zone',
              'Which zones are missing information?',
              'Summarise active zones',
            ],
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: Color(0xFF0E382F), size: 22),
            tooltip: 'Synchronize Zones',
            onPressed: () async {
              await state.fetchLiveData(force: true);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Zones synchronized with Supabase database')),
                );
              }
            },
          ),
          if (state.hasPermission(AppPermission.projectCreate))
            IconButton(
              icon: const Icon(Icons.add_rounded, color: Color(0xFF0E382F), size: 26),
              tooltip: 'Create Zone',
              onPressed: () => _showCreateProjectModal(context),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.fetchLiveData(force: true),
        color: const Color(0xFF0E382F),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const OverviewStatusBanner(sources: {DataSource.projects, DataSource.sites}),
              // 1. KPI Cards Row
              Row(
                children: [
                  _buildSummaryKpi('Total Zones', state.display(DataSource.projects, state.projects.length), const Color(0xFF1D5CE5)),
                  const SizedBox(width: 8),
                  _buildSummaryKpi('Active Zones', state.display(DataSource.projects, state.activeProjectsCount), const Color(0xFF059669)),
                  const SizedBox(width: 8),
                  _buildSummaryKpi('Tracked Sites', state.display(DataSource.sites, state.sites.length), const Color(0xFF7C3AED)),
                ],
              ),
              const SizedBox(height: 14),

              // 2. Action & Search Bar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search ${state.projects.length} Zones by name, ID, or site...',
                        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        prefixIcon: const Icon(Icons.search, size: 18),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  if (state.hasPermission(AppPermission.projectCreate)) ...[
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0E382F),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.add, color: Colors.white, size: 16),
                      label: const Text('Create', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      onPressed: () => _showCreateProjectModal(context),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),

              // 3. Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All (${state.projects.length})', 'All'),
                    _buildFilterChip('Active (${state.activeProjectsCount})', 'Active'),
                    _buildFilterChip('With Active Sites (${state.projects.where((p) => metrics.activeSiteCountForProject(state.sites, p.id) > 0).length})', 'Active Sites'),
                    _buildFilterChip('0 Sites (${state.projects.where((p) => metrics.siteCountForProject(state.sites, p.id) == 0).length})', '0 Sites'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4. Projects Directory List
              if (projects.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: const [
                      Icon(Icons.folder_open_outlined, size: 44, color: Color(0xFF94A3B8)),
                      SizedBox(height: 12),
                      Text('No data available.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
                      SizedBox(height: 4),
                      Text('No civil Zones found in the connected database.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                )
              else
                ...projects.map((proj) => _buildProjectCard(context, state, proj)),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryKpi(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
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
            Text(
              value,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String key) {
    final isSelected = _selectedFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
        selected: isSelected,
        selectedColor: const Color(0xFF0E382F),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: isSelected ? const Color(0xFF0E382F) : AppColors.border),
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedFilter = key);
        },
      ),
    );
  }

  Widget _buildProjectCard(BuildContext context, AppState state, Project proj) {
    final activeSites = metrics.activeSiteCountForProject(state.sites, proj.id);
    final totalSites = metrics.siteCountForProject(state.sites, proj.id);
    final hasActiveSites = activeSites > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasActiveSites ? const Color(0xFF10B981).withValues(alpha: 0.4) : AppColors.border,
          width: hasActiveSites ? 1.5 : 1,
        ),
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
          // Header with Name & active badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  proj.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                ),
                child: Text(
                  proj.status,
                  style: const TextStyle(color: Color(0xFF059669), fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Metadata lines matching console
          Text(
            proj.location,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 3),
          Text(
            state.display(DataSource.sites, 'Sites: $activeSites Active / $totalSites Total'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: hasActiveSites ? const Color(0xFF1D5CE5) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Contract Value: ${proj.value}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            'Console ID: ${proj.id}',
            style: const TextStyle(fontSize: 9, color: AppColors.textMuted, fontFamily: 'monospace'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          const Divider(height: 18),

          // Action link button
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProjectDetailsScreen(project: proj)),
              );
            },
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: const [
                  Expanded(
                    child: Text(
                      'View Zone Dashboard →',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D5CE5)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
