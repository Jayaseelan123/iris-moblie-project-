import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/module_ai_sheet.dart';
import '../../shared/components/overview_widgets.dart';
import '../projects/project_details_screen.dart';
import '../projects/projects_screen.dart';
import '../site_update/site_update_screen.dart';

/// Module 4 — Construction Sites Directory
/// Professional Enterprise Directory & Field Site Management
class SitesScreen extends StatefulWidget {
  const SitesScreen({super.key});

  @override
  State<SitesScreen> createState() => _SitesScreenState();
}

class _SitesScreenState extends State<SitesScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(
          context,
          listen: false,
        ).fetchLiveData(silent: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    final totalTracked = state.sites.length;
    final activeInField = state.sites
        .where((s) => s.status.toLowerCase() == 'active')
        .length;
    final completedSites = state.sites
        .where((s) => s.status.toLowerCase() == 'completed')
        .length;
    final totalWorkers = state.sites.fold<int>(
      0,
      (acc, s) => acc + s.activeWorkers,
    );

    final filteredSites = state.sites.where((s) {
      final matchesSearch =
          s.name.toLowerCase().contains(_searchQuery.toLowerCase().trim()) ||
          s.projectName.toLowerCase().contains(
            _searchQuery.toLowerCase().trim(),
          ) ||
          s.location.toLowerCase().contains(
            _searchQuery.toLowerCase().trim(),
          ) ||
          s.id.toLowerCase().contains(_searchQuery.toLowerCase().trim());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'Active') {
        return s.status.toLowerCase() == 'active';
      } else if (_selectedFilter == 'Completed') {
        return s.status.toLowerCase() == 'completed';
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 4),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'sites'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IrisModuleAiAction(
            moduleName: 'Sites',
            suggestedQuestions: const [
              'Guide site setup checklist',
              'Which sites have open issues?',
              'Summarise site status',
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            tooltip: 'Refresh Sites',
            onPressed: () => state.fetchLiveData(force: true),
          ),
          if (state.hasAnyPermission(const [
            AppPermission.projectCreate,
            AppPermission.projectUpdate,
          ]))
            IconButton(
              icon: const Icon(
                Icons.add_location_alt_outlined,
                color: AppColors.primary,
              ),
              tooltip: 'Add New Site',
              onPressed: () => _showAddSiteDialog(context, state),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => state.fetchLiveData(force: true),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1024;
            final isTablet =
                constraints.maxWidth >= 640 && constraints.maxWidth < 1024;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 24 : 16,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OverviewStatusBanner(
                    sources: {DataSource.sites, DataSource.attendance},
                  ),
                  // 1. Header Banner & Quick Action
                  _buildHeaderBanner(context),

                  const SizedBox(height: 16),

                  // 2. Responsive 4-KPI Metric Cards
                  _buildKpiMetrics(
                    isDesktop: isDesktop,
                    isTablet: isTablet,
                    totalTracked: state.display(DataSource.sites, totalTracked),
                    activeInField: state.display(
                      DataSource.sites,
                      activeInField,
                    ),
                    completedSites: state.display(
                      DataSource.sites,
                      completedSites,
                    ),
                    totalWorkers: state.display(
                      DataSource.attendance,
                      totalWorkers,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. Search & Filter Bar
                  _buildSearchAndFilterBar(context),

                  const SizedBox(height: 16),

                  // 4. Sites Grid / List
                  if (filteredSites.isEmpty)
                    _buildEmptyState()
                  else
                    _buildSitesGrid(
                      context,
                      state,
                      filteredSites,
                      constraints.maxWidth,
                    ),

                  const SizedBox(height: 84),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton:
          state.hasAnyPermission(const [
            AppPermission.projectCreate,
            AppPermission.projectUpdate,
          ])
          ? FloatingActionButton.extended(
              heroTag: 'add_site_fab',
              backgroundColor: const Color(0xFF0E382F),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(
                Icons.add_location_alt_rounded,
                color: Colors.white,
                size: 20,
              ),
              label: const Text(
                'Add Site',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  letterSpacing: 0.2,
                ),
              ),
              onPressed: () => _showAddSiteDialog(context, state),
            )
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER BANNER
  // ---------------------------------------------------------------------------
  Widget _buildHeaderBanner(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xFF0E382F),
          image: DecorationImage(
            image: AssetImage('assets/images/sites_hero_bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF0E382F).withValues(alpha: 0.78),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Construction Sites',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Active field sites & daily progress',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                ),
                icon: const Icon(Icons.folder_special_outlined, size: 15),
                label: const Text(
                  'Zones',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI METRICS
  // ---------------------------------------------------------------------------
  Widget _buildKpiMetrics({
    required bool isDesktop,
    required bool isTablet,
    required String totalTracked,
    required String activeInField,
    required String completedSites,
    required String totalWorkers,
  }) {
    final cards = [
      _buildKpiCard(
        title: 'Total Tracked Sites',
        value: totalTracked,
        subtext: 'Across all portfolio Zones',
        color: const Color(0xFF0E382F),
        bgTint: const Color(0xFFE6F0ED),
        icon: Icons.domain_rounded,
      ),
      _buildKpiCard(
        title: 'Active in Field',
        value: activeInField,
        subtext: 'Ongoing site operations',
        color: const Color(0xFF059669),
        bgTint: const Color(0xFFECFDF5),
        icon: Icons.engineering_rounded,
      ),
      _buildKpiCard(
        title: 'Completed Sites',
        value: completedSites,
        subtext: 'Handed over or archived',
        color: const Color(0xFF64748B),
        bgTint: const Color(0xFFF1F5F9),
        icon: Icons.task_alt_rounded,
      ),
      _buildKpiCard(
        title: 'Field Workforce',
        value: totalWorkers,
        subtext: 'Present on latest attendance',
        color: const Color(0xFFD97706),
        bgTint: const Color(0xFFFEF3C7),
        icon: Icons.groups_rounded,
      ),
    ];

    if (isDesktop) {
      return Row(
        children: cards
            .map(
              (c) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: c,
                ),
              ),
            )
            .toList(),
      );
    } else {
      // 2x2 grid for tablet & mobile
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 8),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 8),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtext,
    required Color color,
    required Color bgTint,
    required IconData icon,
  }) {
    return Container(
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
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: bgTint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEARCH & FILTER BAR
  // ---------------------------------------------------------------------------
  Widget _buildSearchAndFilterBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search by site name, zone, location or site ID...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All Sites', 'All'),
                _buildFilterChip('Active in Field', 'Active'),
                _buildFilterChip('Completed', 'Completed'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String key) {
    final isSelected = _selectedFilter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: const Color(0xFF0E382F),
        backgroundColor: const Color(0xFFF1F5F9),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          color: isSelected ? Colors.white : AppColors.textSecondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? const Color(0xFF0E382F) : AppColors.border,
          ),
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedFilter = key);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SITES RESPONSIVE GRID
  // ---------------------------------------------------------------------------
  Widget _buildSitesGrid(
    BuildContext context,
    AppState state,
    List<SiteItem> sites,
    double width,
  ) {
    int crossAxisCount = 1;
    if (width >= 1100) {
      crossAxisCount = 3;
    } else if (width >= 700) {
      crossAxisCount = 2;
    }

    if (crossAxisCount == 1) {
      return Column(
        children: sites
            .map((site) => _buildSiteItemCard(context, state, site))
            .toList(),
      );
    }

    // Multi-column layout using responsive wrap / rows
    final rows = <Widget>[];
    for (int i = 0; i < sites.length; i += crossAxisCount) {
      final chunk = sites.sublist(
        i,
        (i + crossAxisCount).clamp(0, sites.length),
      );
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(crossAxisCount, (colIdx) {
              if (colIdx < chunk.length) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: colIdx == 0 ? 0 : 8,
                      right: colIdx == crossAxisCount - 1 ? 0 : 8,
                    ),
                    child: _buildSiteItemCard(context, state, chunk[colIdx]),
                  ),
                );
              } else {
                return const Expanded(child: SizedBox());
              }
            }),
          ),
        ),
      );
    }

    return Column(children: rows);
  }

  // ---------------------------------------------------------------------------
  // SITE ITEM CARD
  // ---------------------------------------------------------------------------
  Widget _buildSiteItemCard(
    BuildContext context,
    AppState state,
    SiteItem site,
  ) {
    final isActive = site.status.toLowerCase() == 'active';

    final matchedProject = state.projects.firstWhere(
      (p) =>
          p.id == site.projectId ||
          p.name.toLowerCase() == site.projectName.toLowerCase(),
      orElse: () => Project(
        id: site.projectId,
        name: site.projectName,
        location: site.location,
        progress: 0,
        progressTracked: false,
        status: 'unknown',
        startDate: 'Not set',
        endDate: 'Not set',
        value: 'Not recorded',
        manager: 'Not assigned',
        description: '',
      ),
    );

    String displayProject = site.projectName;
    if (matchedProject.name.isNotEmpty &&
        matchedProject.name.toLowerCase() != site.projectName.toLowerCase() &&
        !site.projectName.contains(matchedProject.name)) {
      displayProject = '${matchedProject.name} (${site.projectName})';
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? const Color(0xFF6EE7B7) : AppColors.border,
          width: isActive ? 1.5 : 1.0,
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
          // Row 1: Site Title & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  site.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive
                        ? const Color(0xFFA7F3D0)
                        : AppColors.border,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive
                            ? const Color(0xFF059669)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      titleCaseStatus(site.status),
                      style: TextStyle(
                        color: isActive
                            ? const Color(0xFF059669)
                            : const Color(0xFF475569),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Row 2: Parent Project Link
          Row(
            children: [
              const Icon(
                Icons.folder_outlined,
                size: 15,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              const Text(
                'Zone: ',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProjectDetailsScreen(project: matchedProject),
                      ),
                    );
                  },
                  child: Text(
                    displayProject,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0E382F),
                      decoration: TextDecoration.underline,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Row 3: Location
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  site.location.isNotEmpty ? site.location : 'Location pending',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF334155),
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Row 4: Supervisor & Crew Count
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.badge_outlined,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      site.supervisor.isNotEmpty
                          ? site.supervisor
                          : 'Supervisor not recorded',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.groups_outlined,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    state.display(
                      DataSource.attendance,
                      '${site.activeWorkers} present',
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Row 5: Site ID (Protected with Expanded + Ellipsis + Copy Button)
          Row(
            children: [
              const Text(
                'ID: ',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(
                child: Text(
                  site.id,
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.copy_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                tooltip: 'Copy Site ID',
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: site.id));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Site ID copied to clipboard'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),

          const Divider(height: 20, color: Color(0xFFE2E8F0)),

          // Row 6: [Open Site Console →] Action
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E382F),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.dashboard_customize_outlined, size: 16),
              label: const Text(
                'Open Site Console →',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SiteUpdateScreen(site: site),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EMPTY STATE
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: const [
          Icon(Icons.location_off_outlined, size: 40, color: Color(0xFF94A3B8)),
          SizedBox(height: 10),
          Text(
            'No construction sites found',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Try updating your search query or add a new site using the button below.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ADD SITE DIALOG
  // ---------------------------------------------------------------------------
  void _showAddSiteDialog(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    String? selectedProjectId = state.projects.isNotEmpty
        ? state.projects.first.id
        : null;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.add_location_alt_rounded,
                    color: Color(0xFF0E382F),
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Add Construction Site',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Site Name *',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        hintText: 'e.g. Phase 2 Residential Tower',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Parent Zone',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedProjectId,
                          isExpanded: true,
                          items: state.projects
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p.id,
                                  child: Text(
                                    p.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null)
                              setDialogState(() => selectedProjectId = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Location / Address',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: locCtrl,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0E382F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Site name is required.')),
                      );
                      return;
                    }
                    final projectId = selectedProjectId;
                    if (projectId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Select a parent Zone first.'),
                        ),
                      );
                      return;
                    }
                    final write = state.addSite(
                      SiteItem(
                        id: ApiService().generateUuidV4(),
                        name: nameCtrl.text.trim(),
                        projectId: projectId,
                        projectName: state.projects
                            .where((p) => p.id == projectId)
                            .map((p) => p.name)
                            .join(),
                        location: locCtrl.text.trim(),
                        supervisor: '',
                        progress: 0,
                        activeWorkers: 0,
                        status: 'active',
                        gpsCoordinates: '',
                        lastUpdated: 'No reports',
                      ),
                    );
                    Navigator.pop(ctx);
                    reportSave(
                      context,
                      write,
                      'Site "${nameCtrl.text.trim()}" saved',
                    );
                  },
                  child: const Text(
                    'Create Site',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
