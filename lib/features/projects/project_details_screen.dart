import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/models/overview_records.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/drawing_viewer_sheet.dart';
import '../../shared/components/overview_widgets.dart';

/// Module 3.1 — Comprehensive Project Lifecycle Console
/// Implements the exact 7 Project lifecycle sub-modules from the Web Application:
/// 1. Overview (/projects/[id]) 
/// 2. 1 Takeoff (/projects/[id]/takeoff)
/// 3. 2 Specifications (/projects/[id]/specifications)
/// 4. 3 BOQ (/projects/[id]/boq)
/// 5. 4 Estimate & Approval (/projects/[id]/estimates)
/// 6. 5 Budget & Procurement (/projects/[id]/budget)
/// 7. Cost Variance (/projects/[id]/variance)
class ProjectDetailsScreen extends StatefulWidget {
  final Project project;

  const ProjectDetailsScreen({super.key, required this.project});

  @override
  State<ProjectDetailsScreen> createState() => _projectDetailsScreenState();
}

class _projectDetailsScreenState extends State<ProjectDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedBoqCategory = 'All';

  // Project Overview State
  final TextEditingController _brainQueryController = TextEditingController();
  String? _brainResponseText;
  String _docSearchQuery = '';
  String _docDisciplineFilter = 'All';
  final List<Map<String, dynamic>> _drawingSheets = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _brainQueryController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Always show the latest copy of this Project.
    final state = context.watch<AppState>();
    final proj = state.projects.firstWhere(
      (p) => p.id == widget.project.id,
      orElse: () => widget.project,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              proj.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Console ID: ${proj.id.substring(0, proj.id.length > 18 ? 18 : proj.id.length)}...',
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, size: 20),
            tooltip: 'Share Zone Summary',
            onPressed: () async {
              final summary = '${proj.name} (${proj.status})\nLocation: ${proj.location}\nProgress: ${proj.progressLabel}\nManager: ${proj.manager}\nValue: ${proj.value}';
              await Clipboard.setData(ClipboardData(text: summary));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Zone summary copied to clipboard!')),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, size: 22),
            onSelected: (value) async {
              if (value == 'refresh') {
                await Provider.of<AppState>(context, listen: false).fetchLiveData(force: true);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Zone synchronized with Supabase database.')),
                );
              } else if (value == 'copy_id') {
                await Clipboard.setData(ClipboardData(text: proj.id));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Zone ID "${proj.id}" copied.')),
                );
              } else if (value == 'delete') {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete Zone'),
                    content: Text('Are you sure you want to delete "${proj.name}" from PostgreSQL database?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  final appState = Provider.of<AppState>(context, listen: false);
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  final deleted = await appState.deleteProject(proj.id);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(deleted
                          ? 'Zone "${proj.name}" deleted from database.'
                          : appState.lastMutationError ?? 'The Zone was not deleted.'),
                    ),
                  );
                  if (deleted && navigator.canPop()) navigator.pop();
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'refresh', child: Text('Refresh Zone Data')),
              PopupMenuItem(value: 'copy_id', child: Text('Copy Zone UUID')),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete Zone', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: const Color(0xFF075B43),
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: const Color(0xFF10B981),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: '1 Takeoff'),
            Tab(text: '2 Specifications'),
            Tab(text: '3 BOQ'),
            Tab(text: '4 Estimate & Approval'),
            Tab(text: '5 Budget & Procurement'),
            Tab(text: 'Cost Variance'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(proj),
          _buildTakeoffTab(proj),
          _buildSpecificationsTab(proj),
          _buildBoqTab(proj),
          _buildEstimatesTab(proj),
          _buildBudgetTab(proj),
          _buildVarianceTab(proj),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 1: OVERVIEW (/projects/[id])
  // =========================================================================
  Widget _buildOverviewTab(Project proj) {
    final state = context.watch<AppState>();
    bool has(DataSource s) => state.has(s);
    final totalSites = metrics.siteCountForProject(state.sites, proj.id);
    final activeSites = metrics.activeSiteCountForProject(state.sites, proj.id);
    return _tab(
        children: [
          const OverviewStatusBanner(sources: {
            DataSource.projects,
            DataSource.sites,
            DataSource.activities,
            DataSource.issues,
            DataSource.documents,
            DataSource.takeoffs,
            DataSource.estimates,
          }),
          // 1. Hero Project Banner
          Container(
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
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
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
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          proj.status.toUpperCase(),
                          style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Manager: ${proj.manager}',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  proj.name,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, color: Colors.white70, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        proj.location,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text('Overall Lifecycle Completion', overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    Text(proj.progressLabel, style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: proj.progressTracked ? proj.progress : 0,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. Lifecycle Stage Navigation Pipeline (6 Steps)
          const Text('Zone Stage Pipeline', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStagePipelineStep('1. Takeoff', 1, has(DataSource.takeoffs) && state.takeoffs.any((t) => t.projectId == proj.id)),
                _buildStageArrow(),
                _buildStagePipelineStep('2. Specs', 2, false),
                _buildStageArrow(),
                _buildStagePipelineStep('3. BOQ', 3, state.boqItems.any((b) => b.projectId == proj.id)),
                _buildStageArrow(),
                _buildStagePipelineStep('4. Estimates', 4, state.estimates.any((e) => e.projectId == proj.id)),
                _buildStageArrow(),
                _buildStagePipelineStep('5. Budget', 5, state.budgets.any((b) => b.projectId == proj.id)),
                _buildStageArrow(),
                _buildStagePipelineStep('6. Variance', 6, false),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. Project Detail Metric Cards
          Row(
            children: [
              Expanded(child: _buildMetricCard('Contract Value', proj.value, Icons.payments_outlined, const Color(0xFF1D5CE5))),
              const SizedBox(width: 10),
              Expanded(child: _buildMetricCard('Active Sites', state.display(DataSource.sites, '$activeSites of $totalSites'), Icons.domain_rounded, const Color(0xFF059669))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildMetricCard('Start Date', proj.startDate, Icons.calendar_today_outlined, const Color(0xFF7C3AED))),
              const SizedBox(width: 10),
              Expanded(child: _buildMetricCard('Target Date', proj.endDate, Icons.event_available_outlined, const Color(0xFFD97706))),
            ],
          ),
          const SizedBox(height: 18),

          // ==========================================
          // 4. RECENT UPDATES
          // ==========================================
          _buildRecentUpdatesSection(proj),
          const SizedBox(height: 18),

          // ==========================================
          // 5. 📁 DOCUMENT & DRAWING CATALOG
          // ==========================================
          _buildDrawingCatalogSection(proj),
          const SizedBox(height: 18),

          // ==========================================
          // 6. 🤝 EXTERNAL STAKEHOLDER ACCESS
          // ==========================================
          _buildExternalAccessSection(),
          const SizedBox(height: 18),

          // ==========================================
          // 7. 📊 QUANTITY TAKEOFFS & ESTIMATES
          // ==========================================
          _buildTakeoffsSection(proj),
          const SizedBox(height: 18),

          // ==========================================
          // 8. 🧠 EVIDENCE-BACKED Project BRAIN
          // ==========================================
          _buildProjectBrainSection(proj),
          const SizedBox(height: 20),

          // 9. Quick Module Launchers
          const Text('Module Shortcuts', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          _buildModuleShortcutTile('1 Takeoff & Measurements', 'Quantity takeoffs & drawing schedules', Icons.architecture_rounded, 1),
          _buildModuleShortcutTile('2 Specifications & Standards', 'Technical compliance, IS Codes & testing', Icons.rule_rounded, 2),
          _buildModuleShortcutTile('3 Bill of Quantities (BOQ)', 'Itemized schedule of quantities & rates', Icons.receipt_long_rounded, 3),
          _buildModuleShortcutTile('4 Estimate & Approval', 'Rate analysis & multi-tier engineering approvals', Icons.verified_user_rounded, 4),
          _buildModuleShortcutTile('5 Budget & Procurement', 'Baseline allocation, PO linkage & commitments', Icons.account_balance_wallet_rounded, 5),
          _buildModuleShortcutTile('Cost Variance', 'Budget compared with commitments and actuals', Icons.show_chart_rounded, 6),
        ],
    );
  }

  /// Shared scrollable, pull-to-refresh tab body.
  Widget _tab({required List<Widget> children}) {
    return RefreshIndicator(
      onRefresh: () => context.read<AppState>().fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION: RECENT UPDATES
  // ---------------------------------------------------------------------------
  Widget _buildRecentUpdatesSection(Project proj) {
    final state = context.watch<AppState>();
    final updates = <(DateTime, OverviewRow)>[
      for (final a in state.activities)
        if (a.projectId == proj.id && a.updatedAt != null)
          (a.updatedAt!, OverviewRow(a.name, subtitle: 'Activity • ${formatDate(a.updatedAt)}', trailing: titleCaseStatus(a.status))),
      for (final i in state.issues)
        if (i.projectId == proj.id && i.createdAt != null)
          (i.createdAt!, OverviewRow(i.title, subtitle: 'Issue • ${formatDate(i.createdAt)}', trailing: titleCaseStatus(i.status))),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Updates',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 10),
        OverviewRecordList(
          source: DataSource.activities,
          emptyText: 'No recent activity recorded.',
          maxRows: 5,
          rows: [for (final u in updates) u.$2],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION: 📁 DOCUMENT & DRAWING CATALOG
  // ---------------------------------------------------------------------------
  Widget _buildDrawingCatalogSection(Project proj) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Text('📁', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Document & Drawing Catalog',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (context.watch<AppState>().hasPermission(AppPermission.designUpload)) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF075B43),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
              label: const Text(
                'Upload Drawing Sheet',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _showUploadDrawingModal(context, proj),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Builder(
          builder: (context) {
            final allDocs = context
                .watch<AppState>()
                .documents
                .where((d) => d.projectId == proj.id)
                .toList();
            final q = _docSearchQuery.trim().toLowerCase();
            final filteredDocs = allDocs.where((d) {
              final matchesDiscipline = _docDisciplineFilter == 'All' ||
                  d.category.toLowerCase() == _docDisciplineFilter.toLowerCase();
              final matchesSearch = q.isEmpty ||
                  d.title.toLowerCase().contains(q) ||
                  d.documentNumber.toLowerCase().contains(q) ||
                  d.fileName.toLowerCase().contains(q);
              return matchesDiscipline && matchesSearch;
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (allDocs.isNotEmpty) ...[
                  TextField(
                    onChanged: (v) => setState(() => _docSearchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search drawings by title or sheet number...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final disc in const ['All', 'Structural', 'Architectural', 'MEP', 'Civil'])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(disc, style: const TextStyle(fontSize: 11.5)),
                              selected: _docDisciplineFilter == disc,
                              onSelected: (_) => setState(() => _docDisciplineFilter = disc),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                OverviewRecordList(
                  source: DataSource.documents,
                  emptyText: allDocs.isEmpty
                      ? 'No documents recorded for this zone.'
                      : 'No drawings match the current filter.',
                  rows: filteredDocs
                      .map(
                        (d) => OverviewRow(
                          d.title,
                          subtitle: [
                            if (d.documentNumber.isNotEmpty) d.documentNumber,
                            if (d.revision.isNotEmpty) d.revision,
                            if (d.category.isNotEmpty) d.category,
                            formatDate(d.createdAt, ''),
                          ].where((s) => s.isNotEmpty).join(' • '),
                          trailing: titleCaseStatus(d.status),
                          onTap: () => showDrawingViewerSheet(
                            context,
                            document: d,
                            onUploadRevision: () => _showUploadDrawingModal(
                              context,
                              proj,
                              parentDocument: d,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        ..._drawingSheets.map((sheet) {
          final isArchived = sheet['status'] == 'Archived';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('📐', style: TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sheet['title'] ?? '${proj.name} drawing',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Discipline: ${sheet['discipline']} | ${sheet['rev']}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (sheet['fileName'] != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    sheet['fileType'] == 'PDF' ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                                    size: 13,
                                    color: sheet['fileType'] == 'PDF' ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '${sheet['fileName']} • ${sheet['fileSize'] ?? "Document"}',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEFF6FF),
                        foregroundColor: const Color(0xFF1D5CE5),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: Color(0xFFBFDBFE), width: 1.2),
                        ),
                      ),
                      onPressed: () => _showInspectSheetDialog(context, sheet),
                      child: const Text('Inspect Sheet', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        setState(() {
                          sheet['status'] = isArchived ? 'Active' : 'Archived';
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(isArchived ? 'Drawing sheet restored.' : 'Drawing sheet moved to archive.')),
                        );
                      },
                      child: Text(isArchived ? 'Restore' : 'Archive', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION: 🤝 EXTERNAL STAKEHOLDER ACCESS
  // ---------------------------------------------------------------------------
  Widget _buildExternalAccessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Text('🤝', style: TextStyle(fontSize: 18)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'External Stakeholder Access',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person_outline_rounded, size: 24, color: Color(0xFF64748B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Client / Consultant Scoped Access',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Approved progress, documents & milestone view | Financial fields masked',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION: 📊 QUANTITY TAKEOFFS & ESTIMATES
  // ---------------------------------------------------------------------------
  Widget _buildTakeoffsSection(Project proj) {
    final state = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quantity Takeoffs & Estimates',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
        ),
        const SizedBox(height: 10),
        OverviewRecordList(
          source: DataSource.takeoffs,
          emptyText: 'No takeoffs recorded for this zone.',
          maxRows: 5,
          rows: state.takeoffs
              .where((t) => t.projectId == proj.id)
              .map((t) => OverviewRow(t.title, subtitle: formatDate(t.createdAt, ''), trailing: titleCaseStatus(t.status)))
              .toList(),
        ),
        TextButton(
          onPressed: () => _tabController.animateTo(1),
          child: const Text('View Takeoff'),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION: Project BRAIN (answers computed from this Project's records)
  // ---------------------------------------------------------------------------
  Widget _buildProjectBrainSection(Project proj) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Zone Brain',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Read-only summaries of recorded Zone data',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final label in const ['Estimate Total', 'BOQ Items', 'Open Issues', 'Site Progress'])
                    _buildBrainChip(label, proj),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _brainQueryController,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Ask about estimates, BOQ, issues or progress...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _handleAskBrain(context, proj),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _handleAskBrain(context, proj),
                    child: const Text('Ask Brain', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              if (_brainResponseText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _brainResponseText!,
                  style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrainChip(String label, Project proj) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      onPressed: () {
        _brainQueryController.text = label;
        _handleAskBrain(context, proj, directQuery: label);
      },
    );
  }

  void _handleAskBrain(BuildContext context, Project proj, {String? directQuery}) {
    final q = (directQuery ?? _brainQueryController.text).trim().toLowerCase();
    if (q.isEmpty) return;
    final state = context.read<AppState>();

    String answer;
    if (q.contains('estimate')) {
      final list = state.estimates.where((e) => e.projectId == proj.id).toList();
      answer = !state.has(DataSource.estimates)
          ? 'Estimates are not available right now.'
          : list.isEmpty
              ? 'No estimate is recorded for this zone.'
              : list.map((e) => '${e.title}: ${e.totalAmount == null ? 'amount not recorded' : formatInr(e.totalAmount!)} (${titleCaseStatus(e.status)})').join('\n');
    } else if (q.contains('boq') || q.contains('quantit')) {
      answer = !state.has(DataSource.boq)
          ? 'BOQ items are not available right now.'
          : 'BOQ line items recorded: ${state.boqItems.where((b) => b.projectId == proj.id).length}.';
    } else if (q.contains('issue') || q.contains('review')) {
      answer = !state.has(DataSource.issues)
          ? 'Issues are not available right now.'
          : 'Open issues: ${state.openIssues.where((i) => i.projectId == proj.id).length}.';
    } else if (q.contains('progress')) {
      final list = state.activities.where((a) => a.projectId == proj.id).toList();
      answer = !state.has(DataSource.activities)
          ? 'Activities are not available right now.'
          : 'Activities completed: ${metrics.completedActivityCount(list)} of ${list.length}. Overall Zone progress: ${proj.progressLabel}.';
    } else {
      answer = 'I can only summarise recorded estimates, BOQ items, issues and progress.';
    }

    setState(() => _brainResponseText = answer);
  }

  String _nextRevisionLabel(String? current) {
    final raw = (current ?? '').trim();
    if (raw.isEmpty) return 'Rev A';
    final match = RegExp(r'^(Rev\s*)([A-Z])$', caseSensitive: false).firstMatch(raw);
    if (match != null) {
      final code = match.group(2)!.toUpperCase().codeUnitAt(0);
      if (code < 'Z'.codeUnitAt(0)) {
        return 'Rev ${String.fromCharCode(code + 1)}';
      }
    }
    return 'Rev B';
  }

  void _showUploadDrawingModal(
    BuildContext context,
    Project proj, {
    ProjectArtifact? parentDocument,
  }) {
    final titleCtrl = TextEditingController(
      text: parentDocument?.title ?? '${proj.name} Structural Plan',
    );
    final codeCtrl = TextEditingController(
      text: parentDocument?.documentNumber.isNotEmpty == true
          ? parentDocument!.documentNumber
          : 'DWG-STR-002',
    );
    final revCtrl = TextEditingController(
      text: parentDocument != null ? _nextRevisionLabel(parentDocument.revision) : 'Rev A',
    );
    final descCtrl = TextEditingController(
      text: parentDocument?.description ?? '',
    );
    String discipline = parentDocument?.category.isNotEmpty == true
        ? parentDocument!.category
        : 'Structural';
    final projectSites = context
        .read<AppState>()
        .sites
        .where((s) => s.projectId == proj.id)
        .toList();
    String? selectedSiteId = parentDocument?.siteId.isNotEmpty == true
        ? parentDocument!.siteId
        : (projectSites.length == 1 ? projectSites.first.id : null);
    PlatformFile? selectedFile;
    Uint8List? selectedFileBytes;
    String? selectedChecksum;
    int selectedFileSize = 0;
    String selectedFormatLabel = '';
    double uploadProgress = 0;
    String? titleError;
    String? codeError;
    String? fileError;
    String uploadPhase = '';
    bool isValidatingFile = false;
    bool isUploading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Future<void> pickDrawingFile() async {
            if (isValidatingFile || isUploading) return;
            try {
              // Read bytes once via PlatformFile.readAsBytes() (handles web blobs
              // and Android content:// / WhatsApp URIs). Never re-open path later.
              final files = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
              );
              if (files.isNotEmpty) {
                final file = files.first;
                setModalState(() {
                  isValidatingFile = true;
                  fileError = null;
                });

                final bytes = await file.readAsBytes();
                final reported = file.lengthSync();

                debugPrint(
                  '[IRIS][pick] name=${file.name} uri=${file.uri} path=${file.path} '
                  'reportedSize=$reported byteLength=${bytes.length}',
                );

                if (bytes.isEmpty) {
                  setModalState(() {
                    isValidatingFile = false;
                    fileError = 'Selected file is empty. Please pick another file.';
                    selectedFile = null;
                    selectedFileBytes = null;
                    selectedChecksum = null;
                    selectedFileSize = 0;
                    selectedFormatLabel = '';
                  });
                  return;
                }

                final validation =
                    ApiService.validateDrawingFileBytes(file.name, bytes);
                if (!validation.valid) {
                  setModalState(() {
                    isValidatingFile = false;
                    fileError = validation.error;
                    selectedFile = null;
                    selectedFileBytes = null;
                    selectedChecksum = null;
                    selectedFileSize = 0;
                    selectedFormatLabel = '';
                  });
                  return;
                }

                // Hash the exact bytes that will be uploaded (recomputed on every pick).
                final checksum =
                    ApiService.computeDrawingFileChecksum(bytes);
                debugPrint(
                  '[IRIS][pick] validated=${validation.formatLabel} '
                  'mime=${validation.mimeType} sha256=$checksum',
                );

                setModalState(() {
                  isValidatingFile = false;
                  selectedFile = file;
                  selectedFileBytes = bytes;
                  selectedChecksum = checksum;
                  selectedFileSize = bytes.length;
                  selectedFormatLabel = validation.formatLabel;
                  fileError = null;
                });
              }
            } catch (e, st) {
              debugPrint('[IRIS][pick] failed: $e\n$st');
              setModalState(() {
                isValidatingFile = false;
                fileError =
                    'Could not read the selected file (missing or inaccessible). Please try again.';
                selectedChecksum = null;
              });
            }
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              top: 20,
              left: 20,
              right: 20,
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
                          'Upload Drawing Sheet',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: isUploading ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 1. Drawing Sheet Title
                  TextField(
                    controller: titleCtrl,
                    onChanged: (val) {
                      if (titleError != null) setModalState(() => titleError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Drawing Sheet Title *',
                      errorText: titleError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 2. Drawing Sheet Number
                  TextField(
                    controller: codeCtrl,
                    onChanged: (val) {
                      if (codeError != null) setModalState(() => codeError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Drawing Sheet Number *',
                      errorText: codeError,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. Discipline & Revision
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: discipline,
                          decoration: const InputDecoration(labelText: 'Discipline', border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(value: 'Structural', child: Text('Structural', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'Architectural', child: Text('Architectural', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'MEP', child: Text('MEP', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'Civil', child: Text('Civil', overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (val) => setModalState(() => discipline = val ?? 'Structural'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: revCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Revision',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (projectSites.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: projectSites.any((s) => s.id == selectedSiteId) ? selectedSiteId : null,
                      decoration: const InputDecoration(
                        labelText: 'Site (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Zone-wide (No specific site)', overflow: TextOverflow.ellipsis),
                        ),
                        for (final s in projectSites)
                          DropdownMenuItem<String?>(
                            value: s.id,
                            child: Text(s.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (val) => setModalState(() => selectedSiteId = val),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description / Notes (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. File Upload (PDF / Image / CAD) Dropzone
                  const Text(
                    'Drawing File (PDF or Image) *',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                  ),
                  const SizedBox(height: 6),

                  if (selectedFile == null)
                    InkWell(
                      onTap: pickDrawingFile,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                        decoration: BoxDecoration(
                          color: fileError != null ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: fileError != null ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 40,
                              color: fileError != null ? const Color(0xFFEF4444) : const Color(0xFF075B43),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Click to select PDF or Image file',
                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Supports: PDF, PNG, JPG, JPEG, WEBP (Max 25 MB)',
                              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF86EFAC), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFDCFCE7)),
                            ),
                            child: Icon(
                              selectedFile!.extension?.toLowerCase() == 'pdf'
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.image_rounded,
                              size: 26,
                              color: selectedFile!.extension?.toLowerCase() == 'pdf'
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedFile!.name,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${(selectedFileSize / (1024 * 1024)).toStringAsFixed(2)} MB • Validated ${selectedFormatLabel.isNotEmpty ? selectedFormatLabel : (selectedFile!.extension ?? 'FILE').toUpperCase()}',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF059669), fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                            onPressed: isUploading
                                ? null
                                : () => setModalState(() {
                                      selectedFile = null;
                                      selectedFileBytes = null;
                                      selectedChecksum = null;
                                      selectedFileSize = 0;
                                      selectedFormatLabel = '';
                                      fileError = null;
                                    }),
                            tooltip: 'Remove File',
                          ),
                        ],
                      ),
                    ),

                  if (fileError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      fileError!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                    ),
                  ],

                  if (isUploading) ...[
                    const SizedBox(height: 12),
                    if (uploadPhase.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          uploadPhase,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF075B43),
                          ),
                        ),
                      ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: uploadProgress > 0 ? uploadProgress : null,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF075B43)),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // 5. Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF075B43),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: isUploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_rounded, size: 20),
                      label: Text(
                        isUploading
                            ? (uploadPhase.isNotEmpty ? uploadPhase : 'Uploading...')
                            : 'Upload Drawing Sheet',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      onPressed: isUploading
                          ? null
                          : () async {
                              bool hasError = false;
                              final title = titleCtrl.text.trim();
                              final code = codeCtrl.text.trim();
                              final rev = revCtrl.text.trim().isEmpty ? 'Rev A' : revCtrl.text.trim();

                              if (title.isEmpty) {
                                setModalState(() => titleError = 'Drawing sheet title is required');
                                hasError = true;
                              }
                              if (code.isEmpty) {
                                setModalState(() => codeError = 'Drawing sheet number is required');
                                hasError = true;
                              }
                              if (selectedFile == null) {
                                setModalState(() => fileError = 'Please select a drawing PDF or image file');
                                hasError = true;
                              }

                              if (hasError) return;

                              setModalState(() {
                                isUploading = true;
                                uploadProgress = 0;
                                fileError = null;
                                uploadPhase = 'Generating SHA-256 checksum...';
                              });

                              // Upload MUST use the same in-memory bytes from pick
                              // (never re-open a WhatsApp/content URI temp path).
                              final bytes = selectedFileBytes;
                              if (bytes == null || bytes.isEmpty) {
                                if (ctx.mounted) {
                                  setModalState(() {
                                    isUploading = false;
                                    uploadPhase = '';
                                    fileError =
                                        'File bytes are missing. Remove the file, select it again, then upload.';
                                  });
                                }
                                return;
                              }

                              // Recompute immediately before upload so a stale hash is never sent.
                              final priorChecksum = selectedChecksum;
                              final freshChecksum =
                                  ApiService.computeDrawingFileChecksum(bytes);
                              selectedChecksum = freshChecksum;
                              debugPrint(
                                '[IRIS][upload-tap] name=${selectedFile!.name} '
                                'path=${selectedFile!.path} byteLength=${bytes.length} '
                                'sha256=$freshChecksum prior=${priorChecksum ?? "-"}',
                              );

                              if (ctx.mounted) {
                                setModalState(() => uploadPhase = 'Uploading & verifying checksum...');
                              }

                              final uploaded = await ApiService().uploadProjectDocument(
                                proj.id,
                                title: title,
                                documentNumber: code,
                                category: discipline,
                                revision: rev,
                                fileName: selectedFile!.name,
                                bytes: bytes,
                                siteId: selectedSiteId,
                                description: descCtrl.text.trim(),
                                parentDocumentId: parentDocument?.id,
                                onProgress: (p) {
                                  if (ctx.mounted) {
                                    setModalState(() {
                                      uploadProgress = p;
                                      uploadPhase = 'Uploading file...';
                                    });
                                  }
                                },
                              );

                              if (!ctx.mounted || !mounted) return;
                              if (uploaded == null) {
                                setModalState(() {
                                  isUploading = false;
                                  uploadProgress = 0;
                                  uploadPhase = '';
                                  fileError = ApiService().lastMutationError ??
                                      'Upload failed. Please reselect the file and try again.';
                                });
                                return;
                              }

                              setModalState(() {
                                uploadProgress = 1;
                                uploadPhase = 'Upload completed. AI processing...';
                              });

                              final ai = await ApiService().verifyDrawingDocumentWithAi(
                                document: uploaded,
                                projectId: proj.id,
                                siteId: selectedSiteId,
                              );

                              if (!ctx.mounted || !mounted) return;
                              Navigator.pop(ctx);
                              if (!mounted) return;

                              await context.read<AppState>().fetchLiveData(force: true);
                              if (!mounted || !context.mounted) return;

                              final reviewNote = ai.needsManualReview
                                  ? 'Manual review required'
                                  : 'AI verification completed';
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF075B43),
                                  content: Text(
                                    'Uploaded "${uploaded.title}" ($rev). $reviewNote.',
                                  ),
                                ),
                              );
                              await _showDrawingAiReviewDialog(
                                context,
                                uploaded,
                                ai,
                                projectId: proj.id,
                                siteId: selectedSiteId,
                              );
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showDrawingAiReviewDialog(
    BuildContext context,
    ProjectArtifact uploaded,
    DrawingAiVerification ai, {
    required String projectId,
    String? siteId,
  }) async {
    var currentAi = ai;
    var isRetrying = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final statusLabel = currentAi.error != null
              ? 'AI processing failed'
              : (currentAi.needsManualReview
                  ? 'Manual review required'
                  : 'AI verification completed');
          return AlertDialog(
            title: const Text('Drawing upload result'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Status: $statusLabel', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('Stored title: ${uploaded.title}'),
                  Text('Stored number: ${uploaded.documentNumber}'),
                  Text('Stored revision: ${uploaded.revision}'),
                  const SizedBox(height: 10),
                  if (isRetrying)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Retrying AI verification...'),
                        ],
                      ),
                    )
                  else if (currentAi.error != null)
                    Text(currentAi.error!, style: const TextStyle(color: Color(0xFFDC2626)))
                  else ...[
                    Text('AI document type: ${currentAi.documentType ?? "—"}'),
                    Text('AI title: ${currentAi.title ?? "—"}'),
                    Text('AI number: ${currentAi.documentNumber ?? "—"}'),
                    Text('AI revision: ${currentAi.revision ?? "—"}'),
                    Text('AI discipline: ${currentAi.discipline ?? "—"}'),
                    Text('Confidence: ${(currentAi.confidence * 100).toStringAsFixed(0)}%'),
                    if (currentAi.possibleDuplicate)
                      const Text('Possible duplicate flagged', style: TextStyle(color: Color(0xFFB45309))),
                    if (currentAi.missingFields.isNotEmpty)
                      Text('Missing: ${currentAi.missingFields.join(", ")}'),
                    if ((currentAi.consistencyNotes ?? '').isNotEmpty)
                      Text('Notes: ${currentAi.consistencyNotes}'),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'AI output is for review only and does not auto-approve the drawing.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            actions: [
              if (currentAi.error != null)
                TextButton.icon(
                  onPressed: isRetrying
                      ? null
                      : () async {
                          setDialogState(() => isRetrying = true);
                          final retried = await ApiService().verifyDrawingDocumentWithAi(
                            document: uploaded,
                            projectId: projectId,
                            siteId: siteId,
                          );
                          if (ctx.mounted) {
                            setDialogState(() {
                              isRetrying = false;
                              currentAi = retried;
                            });
                          }
                        },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry AI'),
                ),
              TextButton(
                onPressed: isRetrying ? null : () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showInspectSheetDialog(BuildContext context, Map<String, dynamic> sheet) {
    final fileName = sheet['fileName'] ?? 'No file attached';
    final fileSize = sheet['fileSize'] ?? 'Unknown';
    final fileType = sheet['fileType'] ?? 'Unknown';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Text('📐', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sheet['title'] ?? 'Sheet Inspection',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Discipline: ${sheet['discipline']} | ${sheet['rev']}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Scale: ${sheet['scale'] ?? "Not recorded"}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            Text('Status: ${sheet['status']}', style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                children: [
                  Icon(
                    fileType == 'PDF' ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                    size: 20,
                    color: fileType == 'PDF' ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Size: $fileSize • Format: $fileType',
                          style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
              child: const Text(
                'Local draft on this device. It has not been uploaded or verified.',
                style: TextStyle(fontSize: 11, color: Color(0xFF475569)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075B43), foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _tabController.animateTo(1);
            },
            child: const Text('Open in Takeoffs'),
          ),
        ],
      ),
    );
  }

  Widget _buildStagePipelineStep(String title, int tabIndex, bool isCompleted) {
    return InkWell(
      onTap: () => _tabController.animateTo(tabIndex),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isCompleted ? const Color(0xFFECFDF5) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isCompleted ? const Color(0xFF10B981) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 13,
              color: isCompleted ? const Color(0xFF059669) : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isCompleted ? const Color(0xFF075B43) : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageArrow() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textSecondary),
    );
  }

  Widget _buildMetricCard(String title, String val, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            val,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildModuleShortcutTile(String title, String subtitle, IconData icon, int tabIndex) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _tabController.animateTo(tabIndex),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF075B43).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: const Color(0xFF075B43), size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 2: 1 TAKEOFF (/projects/[id]/takeoff)
  // =========================================================================
  Widget _buildTakeoffTab(Project proj) {
    final state = context.watch<AppState>();
    final items = state.takeoffs.where((t) => t.projectId == proj.id).toList();
    return _tab(children: [
      _heading('Quantity Takeoffs (${state.display(DataSource.takeoffs, items.length)})'),
      OverviewRecordList(
        source: DataSource.takeoffs,
        emptyText: 'No takeoffs recorded for this zone.',
        maxRows: 100,
        rows: items.map((t) => OverviewRow(t.title, subtitle: formatDate(t.createdAt, ''), trailing: titleCaseStatus(t.status))).toList(),
      ),
    ]);
  }

  // =========================================================================
  // TAB 3: 2 SPECIFICATIONS (/projects/[id]/specifications)
  // =========================================================================
  Widget _buildSpecificationsTab(Project proj) {
    return _projectSpecificationsTab(
      projectId: proj.id,
      onNextBoq: () => _tabController.animateTo(3),
    );
  }

  // =========================================================================
  // TAB 4: 3 BOQ (/projects/[id]/boq)
  // =========================================================================
  Widget _buildBoqTab(Project proj) {
    final state = context.watch<AppState>();
    final all = state.boqItems.where((b) => b.projectId == proj.id).toList();
    final categories = <String>{
      'All',
      for (final b in all)
        if (b.category.isNotEmpty) titleCaseStatus(b.category),
    }.toList();
    final selected = categories.contains(_selectedBoqCategory) ? _selectedBoqCategory : 'All';
    final shown = all.where((b) => selected == 'All' || titleCaseStatus(b.category) == selected).toList();

    return _tab(children: [
      _heading('BOQ Line Items (${state.display(DataSource.boq, all.length)})'),
      Wrap(
        spacing: 6,
        children: [
          for (final c in categories)
            FilterChip(
              label: Text(c, style: const TextStyle(fontSize: 11)),
              selected: c == selected,
              onSelected: (_) => setState(() => _selectedBoqCategory = c),
            ),
        ],
      ),
      const SizedBox(height: 10),
      OverviewRecordList(
        source: DataSource.boq,
        emptyText: 'No BOQ items recorded for this zone.',
        maxRows: 200,
        rows: shown
            .map((b) => OverviewRow(
                  b.description,
                  subtitle: titleCaseStatus(b.category),
                  trailing: b.quantity == null ? '' : '${b.quantity} ${b.unit}'.trim(),
                ))
            .toList(),
      ),
    ]);
  }

  // =========================================================================
  // TAB 5: 4 ESTIMATE & APPROVAL (/projects/[id]/estimates)
  // =========================================================================
  Widget _buildEstimatesTab(Project proj) {
    final state = context.watch<AppState>();
    final items = state.estimates.where((e) => e.projectId == proj.id).toList();
    return _tab(children: [
      _heading('Engineering Cost Estimates'),
      OverviewRecordList(
        source: DataSource.estimates,
        emptyText: 'No estimates recorded for this zone.',
        maxRows: 100,
        rows: items
            .map((e) => OverviewRow(
                  e.title,
                  subtitle: '${titleCaseStatus(e.status)} • ${formatDate(e.createdAt, '')}',
                  trailing: e.totalAmount == null ? 'Amount not recorded' : formatInr(e.totalAmount!),
                ))
            .toList(),
      ),
    ]);
  }

  // =========================================================================
  // TAB 6: 5 BUDGET & PROCUREMENT (/projects/[id]/budget)
  // =========================================================================
  Widget _buildBudgetTab(Project proj) {
    final state = context.watch<AppState>();
    if (state.isTeamMember) {
      return _tab(children: [_note('Budget figures are restricted to Organisation Administrators.')]);
    }
    final ProjectOrders = _projectOrders(state, proj);
    final budget = metrics.sanctionedBudget(state.budgets, proj.id);
    final committed = _commitments(state, proj).committedPurchaseOrders;
    final ready = state.has(DataSource.purchaseOrders) && state.has(DataSource.budgets);

    return _tab(children: [
      const OverviewStatusBanner(sources: {DataSource.budgets, DataSource.purchaseOrders}),
      _heading('Budget Allocation & Commitments'),
      _figure('Sanctioned Budget', !state.has(DataSource.budgets) ? '—' : budget == null ? 'Not recorded' : formatInr(budget)),
      _figure('Committed POs', state.has(DataSource.purchaseOrders) ? formatInr(committed) : '—'),
      _figure('Remaining', ready && budget != null ? formatInr(budget - committed) : '—'),
      const SizedBox(height: 14),
      _heading('Purchase Orders (${state.display(DataSource.purchaseOrders, ProjectOrders.length)})'),
      OverviewRecordList(
        source: DataSource.purchaseOrders,
        emptyText: 'No purchase orders for this zone.',
        maxRows: 100,
        rows: ProjectOrders
            .map((p) => OverviewRow(p.poNumber, subtitle: '${p.vendor} • ${p.status}', trailing: formatInr(p.amount)))
            .toList(),
      ),
    ]);
  }

  // =========================================================================
  // TAB 7: COST VARIANCE (/projects/[id]/variance)
  // =========================================================================
  Widget _buildVarianceTab(Project proj) {
    final state = context.watch<AppState>();
    if (state.isTeamMember) {
      return _tab(children: [_note('Cost figures are restricted to Organisation Administrators.')]);
    }
    final c = _commitments(state, proj);
    final budget = metrics.sanctionedBudget(state.budgets, proj.id);
    String money(DataSource s, double v) => state.has(s) ? formatInr(v) : '—';

    return _tab(children: [
      const OverviewStatusBanner(sources: {
        DataSource.budgets,
        DataSource.purchaseOrders,
        DataSource.siteExpenses,
        DataSource.claims,
        DataSource.wages,
      }),
      _heading('Budget, Commitments & Actuals'),
      _figure('Sanctioned Budget', !state.has(DataSource.budgets) ? '—' : budget == null ? 'Not recorded' : formatInr(budget)),
      _figure('Purchase Orders (Approved/Closed)', money(DataSource.purchaseOrders, c.committedPurchaseOrders)),
      _figure('Site Expenses (Approved/Settled)', money(DataSource.siteExpenses, c.approvedSiteExpenses)),
      _figure('Subcontractor Claims (Approved/Closed)', money(DataSource.claims, c.certifiedClaims)),
      _figure('Wage Payables (Approved/Settled)', money(DataSource.wages, c.approvedWages)),
      const SizedBox(height: 10),
      _note('These buckets are shown separately and never added together. Earned value, CPI and SPI need a planned-value baseline, which is not available in this app.'),
    ]);
  }

  List<ProcurementItem> _projectOrders(AppState state, Project proj) =>
      state.procurements.where((p) => p.projectId == proj.id).toList();

  metrics.CommitmentSummary _commitments(AppState state, Project proj) =>
      metrics.CommitmentSummary.from(
        expenses: state.siteExpenses.where((e) => e.projectId == proj.id),
        purchaseOrders: _projectOrders(state, proj),
        claims: state.claims.where((c) => c.projectId == proj.id),
        subcontractorInvoices: state.subcontractorInvoices.where((i) => i.projectId == proj.id),
        wagePayables: state.wagePayables.where((w) => w.projectId == proj.id),
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      );

  Widget _note(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4)),
      );

  Widget _figure(String label, String value) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
            const SizedBox(width: 8),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      );
}

class _projectSpecificationsTab extends StatefulWidget {
  final String projectId;
  final VoidCallback onNextBoq;

  const _projectSpecificationsTab({
    required this.projectId,
    required this.onNextBoq,
  });

  @override
  State<_projectSpecificationsTab> createState() => _projectSpecificationsTabState();
}

class _projectSpecificationsTabState extends State<_projectSpecificationsTab> {
  static const String _defaultWallHeight = '3.0';
  static const String _defaultSlabThickness = '125';
  static const String _defaultExternalWall = '230';
  static const String _defaultInternalPartition = '115';
  static const String _defaultInternalPlaster = '12';
  static const String _defaultExternalPlaster = '15';
  static const String _defaultSteelGrade = 'Fe 500D · Standard finishes';
  static const String _defaultColumns = 'RCC M20 · Standard residential';

  final _lengthCtrl = TextEditingController();
  final _widthCtrl = TextEditingController();
  final _wallHeightCtrl = TextEditingController(text: _defaultWallHeight);
  final _slabThicknessCtrl = TextEditingController(text: _defaultSlabThickness);
  final _externalWallCtrl = TextEditingController(text: _defaultExternalWall);
  final _internalPartitionCtrl = TextEditingController(text: _defaultInternalPartition);
  final _internalPlasterCtrl = TextEditingController(text: _defaultInternalPlaster);
  final _externalPlasterCtrl = TextEditingController(text: _defaultExternalPlaster);

  String _steelGrade = _defaultSteelGrade;
  String _columnsSpec = _defaultColumns;
  int _version = 1;
  String _status = 'draft';
  bool _isLoading = true;
  bool _isSaving = false;
  String? _statusMessage;

  static const List<String> _steelOptions = [
    'Fe 500D · Standard finishes',
    'Fe 550D · Standard finishes',
    'Fe 415 · Standard finishes',
    'Fe 500D · Premium finishes',
  ];

  static const List<String> _columnOptions = [
    'RCC M20 · Standard residential',
    'RCC M25 · Mid-rise residential',
    'RCC M30 · Heavy structural',
  ];

  @override
  void initState() {
    super.initState();
    _loadSpecifications();
  }

  @override
  void dispose() {
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    _wallHeightCtrl.dispose();
    _slabThicknessCtrl.dispose();
    _externalWallCtrl.dispose();
    _internalPartitionCtrl.dispose();
    _internalPlasterCtrl.dispose();
    _externalPlasterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSpecifications() async {
    if (!ApiService().hasSupabaseSession) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    setState(() => _isLoading = true);
    final spec = await ApiService().fetchProjectSpecifications(widget.projectId);
    if (!mounted) return;
    if (spec != null) {
      _applySpecMap(spec);
    }
    setState(() => _isLoading = false);
  }

  void _applySpecMap(Map<String, dynamic> spec) {
    final len = spec['buildingLengthM'] ?? spec['building_length_m'];
    final wid = spec['buildingWidthM'] ?? spec['building_width_m'];
    _lengthCtrl.text = len != null && len.toString().isNotEmpty ? len.toString() : '';
    _widthCtrl.text = wid != null && wid.toString().isNotEmpty ? wid.toString() : '';

    final wh = spec['clearWallHeightM'] ?? spec['clear_wall_height_m'];
    if (wh != null) _wallHeightCtrl.text = wh.toString();

    final slab = spec['roofSlabThicknessMm'] ?? spec['roof_slab_thickness_mm'];
    if (slab != null) _slabThicknessCtrl.text = slab.toString();

    final extW = spec['externalWallThicknessMm'] ?? spec['external_wall_thickness_mm'];
    if (extW != null) _externalWallCtrl.text = extW.toString();

    final intP = spec['internalPartitionThicknessMm'] ?? spec['internal_partition_thickness_mm'];
    if (intP != null) _internalPartitionCtrl.text = intP.toString();

    final intPl = spec['internalPlasterThicknessMm'] ?? spec['internal_plaster_thickness_mm'];
    if (intPl != null) _internalPlasterCtrl.text = intPl.toString();

    final extPl = spec['externalPlasterThicknessMm'] ?? spec['external_plaster_thickness_mm'];
    if (extPl != null) _externalPlasterCtrl.text = extPl.toString();

    final steel = spec['steelGrade'] ?? spec['steel_grade'];
    if (steel != null && _steelOptions.contains(steel.toString())) {
      _steelGrade = steel.toString();
    }

    final cols = spec['columnsSpec'] ?? spec['columns_spec'];
    if (cols != null && _columnOptions.contains(cols.toString())) {
      _columnsSpec = cols.toString();
    }

    final ver = spec['version'];
    if (ver is num) _version = ver.toInt();

    final st = spec['status']?.toString().toLowerCase();
    if (st == 'approved' || st == 'draft') {
      _status = st!;
    }
  }

  Map<String, dynamic> _buildPayload() {
    double? parseOpt(String v) {
      final t = v.trim();
      return t.isEmpty ? null : double.tryParse(t);
    }

    return {
      'buildingLengthM': parseOpt(_lengthCtrl.text),
      'buildingWidthM': parseOpt(_widthCtrl.text),
      'clearWallHeightM': double.tryParse(_wallHeightCtrl.text.trim()) ?? 3.0,
      'roofSlabThicknessMm': double.tryParse(_slabThicknessCtrl.text.trim()) ?? 125,
      'externalWallThicknessMm': double.tryParse(_externalWallCtrl.text.trim()) ?? 230,
      'internalPartitionThicknessMm': double.tryParse(_internalPartitionCtrl.text.trim()) ?? 115,
      'internalPlasterThicknessMm': double.tryParse(_internalPlasterCtrl.text.trim()) ?? 12,
      'externalPlasterThicknessMm': double.tryParse(_externalPlasterCtrl.text.trim()) ?? 15,
      'steelGrade': _steelGrade,
      'columnsSpec': _columnsSpec,
    };
  }

  Future<void> _save({required bool approve}) async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _statusMessage = null;
    });

    final res = await ApiService().saveProjectSpecifications(
      widget.projectId,
      _buildPayload(),
      approve: approve,
    );

    if (!mounted) return;
    final ok = res['success'] == true;
    final spec = res['specifications'];
    if (ok && spec is Map<String, dynamic>) {
      _applySpecMap(spec);
    } else if (ok) {
      _status = approve ? 'approved' : 'draft';
    }

    setState(() {
      _isSaving = false;
      _statusMessage = res['message']?.toString();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? const Color(0xFF075B43) : const Color(0xFFDC2626),
        content: Text('${res['message']}'),
      ),
    );
  }

  Widget _badge(bool isDefault) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isDefault ? const Color(0xFFF1F5F9) : const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: isDefault ? const Color(0xFFCBD5E1) : const Color(0xFFA7F3D0),
        ),
      ),
      child: Text(
        isDefault ? 'Standard default' : 'Custom',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isDefault ? const Color(0xFF475569) : const Color(0xFF059669),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          const Divider(height: 18),
          ...children,
        ],
      ),
    );
  }

  Widget _numericField({
    required String label,
    required String helper,
    required TextEditingController controller,
    required String defaultValue,
    required String unit,
  }) {
    final isDefault = controller.text.trim() == defaultValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              ),
              _badge(isDefault),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !_isSaving,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              suffixText: unit,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFF075B43), width: 1.5)),
            ),
          ),
          const SizedBox(height: 4),
          Text(helper, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isApproved = _status == 'approved';
    final hasDimensions = _lengthCtrl.text.trim().isNotEmpty && _widthCtrl.text.trim().isNotEmpty;

    return RefreshIndicator(
      onRefresh: _loadSpecifications,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Specifications',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: widget.onNextBoq,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                      label: const Text('Next: BOQ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
                const Text(
                  'The construction values the BOQ is calculated from. IRIS starts from standard residential values; change what differs on your Zone, then approve.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isApproved ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Version $_version · ${isApproved ? 'Approved' : 'Draft'}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isApproved ? const Color(0xFF059669) : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                    if (_isLoading) ...[
                      const SizedBox(width: 10),
                      const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ],
                ),
                if (!isApproved) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: const Text(
                      'Not approved yet. Values marked "Standard default" have not been changed for this Zone — check them against your drawings, then approve.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF92400E), height: 1.35),
                    ),
                  ),
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(_statusMessage!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF075B43))),
                ],
              ],
            ),
          ),

          // Section 1: Building
          _sectionCard(
            title: 'Building',
            subtitle: 'Overall size and structural depths.',
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  const Text('Building size (m)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  if (!hasDimensions)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(5)),
                      child: const Text('Not set — estimated from drawing', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                    )
                  else
                    InkWell(
                      onTap: _isSaving
                          ? null
                          : () => setState(() {
                                _lengthCtrl.clear();
                                _widthCtrl.clear();
                              }),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Text('Clear ×', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFFDC2626))),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _lengthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      enabled: !_isSaving,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Length (m)',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('×', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _widthCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      enabled: !_isSaving,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Width (m)',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Outer dimensions. Used for the roof slab and the external wall envelope.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
              const SizedBox(height: 14),
              _numericField(
                label: 'Clear wall height (m)',
                helper: 'Floor to ceiling.',
                controller: _wallHeightCtrl,
                defaultValue: _defaultWallHeight,
                unit: 'm',
              ),
              _numericField(
                label: 'Roof slab thickness (mm)',
                helper: 'RCC M20.',
                controller: _slabThicknessCtrl,
                defaultValue: _defaultSlabThickness,
                unit: 'mm',
              ),
            ],
          ),

          // Section 2: Walls & plaster
          _sectionCard(
            title: 'Walls & plaster',
            subtitle: 'Thicknesses in millimetres.',
            children: [
              _numericField(
                label: 'External wall',
                helper: 'Block / brick envelope.',
                controller: _externalWallCtrl,
                defaultValue: _defaultExternalWall,
                unit: 'mm',
              ),
              _numericField(
                label: 'Internal partition',
                helper: 'Room partitions.',
                controller: _internalPartitionCtrl,
                defaultValue: _defaultInternalPartition,
                unit: 'mm',
              ),
              _numericField(
                label: 'Internal plaster',
                helper: '1:6 cement mortar.',
                controller: _internalPlasterCtrl,
                defaultValue: _defaultInternalPlaster,
                unit: 'mm',
              ),
              _numericField(
                label: 'External plaster',
                helper: '1:4 cement mortar.',
                controller: _externalPlasterCtrl,
                defaultValue: _defaultExternalPlaster,
                unit: 'mm',
              ),
            ],
          ),

          // Section 3: Materials & scope
          _sectionCard(
            title: 'Materials & scope',
            subtitle: 'Grades and what is outside this BOQ.',
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Steel grade & finishes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                  _badge(_steelGrade == _defaultSteelGrade),
                ],
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _steelGrade,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                ),
                items: _steelOptions.map((o) => DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: _isSaving ? null : (v) => setState(() => _steelGrade = v ?? _steelGrade),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(child: Text('Columns', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
                  _badge(_columnsSpec == _defaultColumns),
                ],
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _columnsSpec,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                ),
                items: _columnOptions.map((o) => DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: _isSaving ? null : (v) => setState(() => _columnsSpec = v ?? _columnsSpec),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Not included', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    SizedBox(height: 3),
                    Text(
                      'Foundations, excavation and footings are not part of this BOQ or estimate. Add them separately once structural drawings are available.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Actions: Save draft | Save & approve
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isSaving ? null : () => _save(approve: false),
                  child: const Text('Save draft', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _isSaving ? null : () => _save(approve: true),
                  child: _isSaving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save & approve', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
