import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/api_form_fields.dart';
import '../../shared/components/overview_widgets.dart';

/// Module 7 — Workforce & Certified Site Payroll
/// Enterprise Human Capital & Direct Labour Management
class WorkforceScreen extends StatefulWidget {
  const WorkforceScreen({super.key});

  @override
  State<WorkforceScreen> createState() => _WorkforceScreenState();
}

class _WorkforceScreenState extends State<WorkforceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedStatus = 'All Payables';
  String _searchQuery = '';

  // Worker Trade Roster state (loaded via GET /organizations/{orgId}/workers)
  List<WorkerOption> _rosterWorkers = [];
  bool _rosterLoading = false;
  String? _rosterError;
  String _selectedRosterStatus = 'All Workers';
  String _selectedTradeFilter = 'All Trades';
  String _selectedProjectFilter = 'All Zones';

  final List<String> _statuses = [
    'All Payables',
    'Draft',
    'Submitted',
    'Approved',
    'Rejected',
    'Cancelled',
    'Settled',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).fetchLiveData(silent: true);
        _loadRosterWorkers();
      }
    });
  }

  Future<void> _loadRosterWorkers({bool force = false}) async {
    if (_rosterLoading && !force) return;
    setState(() {
      _rosterLoading = true;
      _rosterError = null;
    });
    final state = Provider.of<AppState>(context, listen: false);
    final list = await state.fetchWorkers();
    if (!mounted) return;
    if (list != null) {
      setState(() {
        _rosterWorkers = list;
        _rosterLoading = false;
        _rosterError = null;
      });
    } else {
      setState(() {
        _rosterLoading = false;
        _rosterError = 'Could not load worker trade roster. Pull or tap Retry.';
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final payables = state.wagePayables;

    // Metrics calculations
    final totalPayablesCount = payables.length;
    final attendance = state.attendanceSummary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 7),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'workforce'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            tooltip: 'Refresh Data',
            onPressed: () {
              state.fetchLiveData(force: true);
              _loadRosterWorkers(force: true);
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined, color: AppColors.primary),
            tooltip: 'Register Worker',
            onPressed: () => _showRegisterWorkerModal(context, state),
          ),
          IconButton(
            icon: const Icon(Icons.payments_outlined, color: AppColors.primary),
            tooltip: 'Generate Wage Payable',
            onPressed: () => _showGeneratePayableModal(context, state),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await Future.wait([
            state.fetchLiveData(force: true),
            _loadRosterWorkers(force: true),
          ]);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1024;
            final isTablet = constraints.maxWidth >= 640 && constraints.maxWidth < 1024;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 24 : 16,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OverviewStatusBanner(sources: {DataSource.wages, DataSource.attendance, DataSource.sites}),
                  // 1. Header Banner
                  _buildHeaderBanner(context, state),

                  const SizedBox(height: 16),

                  // 2. Responsive 4-KPI Metric Cards
                  _buildKpiMetrics(
                    isDesktop: isDesktop,
                    isTablet: isTablet,
                    present: state.display(DataSource.attendance, attendance.presentOnLatestDate),
                    presentSubtitle: attendance.latestDate == null
                        ? 'No attendance recorded'
                        : 'On ${formatDate(attendance.latestDate)}',
                    totalPayables: state.display(DataSource.wages, totalPayablesCount),
                    pendingPayables: state.display(DataSource.wages, metrics.pendingWageCount(payables)),
                    totalDisbursed: state.has(DataSource.wages)
                        ? formatInr(metrics.settledWageTotal(payables))
                        : '—',
                  ),

                  const SizedBox(height: 16),

                  // 3. Tab Bar Navigation
                  _buildTabControl(totalPayablesCount, _rosterWorkers.length),

                  const SizedBox(height: 14),

                  // 4. Search and Status Filters
                  _buildSearchAndFilters(context, state),

                  const SizedBox(height: 16),

                  // 5. Active Tab View
                  _tabController.index == 0
                      ? _buildWagePayablesView(context, state, isDesktop)
                      : _buildWorkerTradeRosterView(context, state, isDesktop),

                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'workforce_fab',
        backgroundColor: const Color(0xFF075B43),
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add, color: Colors.white, size: 20),
        label: Text(
          _tabController.index == 0 ? 'Generate Payable' : 'Register Worker',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        ),
        onPressed: () {
          if (_tabController.index == 0) {
            _showGeneratePayableModal(context, state);
          } else {
            _showRegisterWorkerModal(context, state);
          }
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER BANNER
  // ---------------------------------------------------------------------------
  Widget _buildHeaderBanner(BuildContext context, AppState state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF075B43).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'HUMAN CAPITAL',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF075B43),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_outlined, size: 12, color: Color(0xFF64748B)),
                    SizedBox(width: 4),
                    Text(
                      'Verified Attendance',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Workforce Registry & Site Payroll',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Direct tradesmen roster, certified biometric shift logs, wage payable generation, and digital disbursement compliance.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF075B43),
                  side: const BorderSide(color: Color(0xFF075B43), width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                label: const Text(
                  '+ Register Worker',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                onPressed: () => _showRegisterWorkerModal(context, state),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075B43),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                icon: const Icon(Icons.payments_outlined, size: 16),
                label: const Text(
                  '+ Generate Wage Payable',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                onPressed: () => _showGeneratePayableModal(context, state),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI METRICS
  // ---------------------------------------------------------------------------
  Widget _buildKpiMetrics({
    required bool isDesktop,
    required bool isTablet,
    required String present,
    required String presentSubtitle,
    required String totalPayables,
    required String pendingPayables,
    required String totalDisbursed,
  }) {
    final cards = [
      _buildKpiCard(
        title: 'Workers Present',
        value: present,
        subtitle: presentSubtitle,
        icon: Icons.groups_rounded,
        color: const Color(0xFF075B43),
        bgTint: const Color(0xFFE6F0ED),
      ),
      _buildKpiCard(
        title: 'Total Wage Payables',
        value: totalPayables,
        subtitle: 'Generated vouchers',
        icon: Icons.receipt_long_rounded,
        color: const Color(0xFF0284C7),
        bgTint: const Color(0xFFE0F2FE),
      ),
      _buildKpiCard(
        title: 'Awaiting Approval',
        value: pendingPayables,
        subtitle: 'Submitted payables',
        icon: Icons.pending_actions_rounded,
        color: const Color(0xFFD97706),
        bgTint: const Color(0xFFFEF3C7),
      ),
      _buildKpiCard(
        title: 'Total Settled',
        value: totalDisbursed,
        subtitle: 'Settled payroll transfers',
        icon: Icons.currency_rupee_rounded,
        color: const Color(0xFF059669),
        bgTint: const Color(0xFFECFDF5),
      ),
    ];

    if (isDesktop) {
      return Row(
        children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: c))).toList(),
      );
    } else {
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
    required String subtitle,
    required IconData icon,
    required Color color,
    required Color bgTint,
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
                decoration: BoxDecoration(color: bgTint, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB NAVIGATION
  // ---------------------------------------------------------------------------
  Widget _buildTabControl(int payablesCount, int rosterCount) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorColor: const Color(0xFF075B43),
        indicatorWeight: 3,
        labelColor: const Color(0xFF075B43),
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.payments_outlined, size: 16),
                const SizedBox(width: 6),
                Text('Wage Payables ($payablesCount)'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.engineering_outlined, size: 16),
                const SizedBox(width: 6),
                Text('Worker Trade Roster ($rosterCount)'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEARCH & FILTERS
  // ---------------------------------------------------------------------------
  Widget _buildSearchAndFilters(BuildContext context, AppState state) {
    final trades = <String>{
      'All Trades',
      ..._rosterWorkers.map((w) => w.trade.trim()).where((t) => t.isNotEmpty),
    }.toList();
    final selectedTrade =
        trades.contains(_selectedTradeFilter) ? _selectedTradeFilter : 'All Trades';

    final ProjectNames = <String>{
      'All Zones',
      ...state.projects.map((p) => p.name.trim()).where((n) => n.isNotEmpty),
      ..._rosterWorkers
          .map((w) => _resolveWorkerProjectName(w, state))
          .where((n) => n.isNotEmpty && n != 'Unassigned'),
    }.toList();
    final selectedProject = ProjectNames.contains(_selectedProjectFilter)
        ? _selectedProjectFilter
        : 'All Zones';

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
              hintText: _tabController.index == 0
                  ? 'Search by payable #, worker lead, site or zone...'
                  : 'Search by worker name, trade, category, phone, site or zone...',
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 16),
                      onPressed: () => setState(() => _searchQuery = ''),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          if (_tabController.index == 0) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statuses.map((status) {
                  final isSelected = _selectedStatus == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(status),
                      selected: isSelected,
                      selectedColor: const Color(0xFF075B43),
                      backgroundColor: const Color(0xFFF1F5F9),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: isSelected ? const Color(0xFF075B43) : AppColors.border),
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _selectedStatus = status);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All Workers', 'Active', 'Inactive'].map((status) {
                  final isSelected = _selectedRosterStatus == status;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(status),
                      selected: isSelected,
                      selectedColor: const Color(0xFF075B43),
                      backgroundColor: const Color(0xFFF1F5F9),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: isSelected ? const Color(0xFF075B43) : AppColors.border),
                      ),
                      onSelected: (val) {
                        if (val) setState(() => _selectedRosterStatus = status);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedTrade,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Trade',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    items: trades
                        .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(t, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedTradeFilter = v);
                    },
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedProject,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Zone',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    items: ProjectNames
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(p, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedProjectFilter = v);
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: WAGE PAYABLES VIEW
  // ---------------------------------------------------------------------------
  Widget _buildWagePayablesView(BuildContext context, AppState state, bool isDesktop) {
    final filtered = state.wagePayables.where((wp) {
      final q = _searchQuery.toLowerCase().trim();
      final matchesSearch = wp.payableNumber.toLowerCase().contains(q) ||
          wp.workerOrTradeGroup.toLowerCase().contains(q) ||
          wp.siteName.toLowerCase().contains(q) ||
          wp.projectName.toLowerCase().contains(q);

      if (!matchesSearch) return false;

      if (_selectedStatus != 'All Payables' && wp.status.toLowerCase() != _selectedStatus.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return _buildEmptyState(
        icon: Icons.payments_outlined,
        title: 'No wage payables found',
        subtitle: 'No payroll entries match your search criteria. Generate a wage payable from site attendance.',
        actionLabel: '+ Generate Wage Payable',
        onAction: () => _showGeneratePayableModal(context, state),
      );
    }

    if (isDesktop) {
      return _buildDesktopPayablesTable(context, state, filtered);
    }

    return Column(
      children: filtered.map((wp) => _buildMobilePayableCard(context, state, wp)).toList(),
    );
  }

  Widget _buildMobilePayableCard(BuildContext context, AppState state, WagePayable wp) {
    final isDisbursed = wp.status.toLowerCase() == 'settled';
    final isApproved = wp.status.toLowerCase() == 'approved';

    Color statusBg = const Color(0xFFFEF3C7);
    Color statusFg = const Color(0xFFD97706);
    if (isDisbursed) {
      statusBg = const Color(0xFFECFDF5);
      statusFg = const Color(0xFF059669);
    } else if (isApproved) {
      statusBg = const Color(0xFFE0F2FE);
      statusFg = const Color(0xFF0284C7);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDisbursed ? const Color(0xFFA7F3D0) : AppColors.border),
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
          // Row 1: Payable Number & Status Badge (PROTECTED WITH EXPANDED!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long_rounded, size: 16, color: Color(0xFF075B43)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        wp.payableNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          fontFamily: 'monospace',
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  wp.status.toUpperCase(),
                  style: TextStyle(color: statusFg, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Row 2: Worker or Trade Group
          Text(
            wp.workerOrTradeGroup,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),

          // Row 3: Site and Project Name
          Row(
            children: [
              const Icon(Icons.domain_rounded, size: 14, color: Color(0xFF64748B)),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${wp.siteName} • ${wp.projectName}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          const Divider(height: 20, color: AppColors.border),

          // Row 4: Amount & Shift Breakdown
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payable Amount', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    '₹${wp.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF075B43)),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Shifts & Cycle', style: TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    wp.totalDays > 0 ? '${wp.totalDays} Shifts • ${wp.payPeriod}' : 'Not recorded',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ],
          ),

          // Row 5: Action Button (Disburse Payroll)
          if (!isDisbursed) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075B43),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('Disburse Payroll Transfer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: () => showNotSavedNotice(context, 'Payroll disbursement'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDesktopPayablesTable(BuildContext context, AppState state, List<WagePayable> payables) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
            headingTextStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF475569),
              letterSpacing: 0.5,
            ),
            columns: const [
              DataColumn(label: Text('PAYABLE #')),
              DataColumn(label: Text('WORKER / TRADE GROUP')),
              DataColumn(label: Text('SITE & Zone')),
              DataColumn(label: Text('SHIFTS / PERIOD')),
              DataColumn(label: Text('NET AMOUNT')),
              DataColumn(label: Text('STATUS')),
              DataColumn(label: Text('ACTION')),
            ],
            rows: payables.map((wp) {
              final isDisbursed = wp.status.toLowerCase() == 'settled';
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      wp.payableNumber,
                      style: const TextStyle(fontSize: 12, fontFamily: 'monospace', fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
                    ),
                  ),
                  DataCell(
                    Text(wp.workerOrTradeGroup, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  ),
                  DataCell(
                    Text('${wp.siteName} (${wp.projectName})', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  ),
                  DataCell(
                    Text(wp.totalDays > 0 ? '${wp.totalDays} Shifts • ${wp.payPeriod}' : 'Not recorded', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  ),
                  DataCell(
                    Text('₹${wp.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF075B43))),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDisbursed ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        wp.status.toUpperCase(),
                        style: TextStyle(
                          color: isDisbursed ? const Color(0xFF059669) : const Color(0xFFD97706),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    isDisbursed
                        ? const Text('Settled ✓', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF059669)))
                        : ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF075B43),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: () => showNotSavedNotice(context, 'Payroll disbursement'),
                            child: const Text('Disburse', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EMPTY STATE HELPER
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: const Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF075B43),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: onAction,
            child: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // MODAL: GENERATE WAGE PAYABLE
  // ---------------------------------------------------------------------------
  void _showGeneratePayableModal(BuildContext context, AppState state) {
    String workerId = '';
    String workerName = '';
    String workerTrade = '';
    final rateController = TextEditingController();
    final shiftsController = TextEditingController();
    final adjustmentsController = TextEditingController(text: '0');
    final today = DateTime.now();
    String day(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final fromController =
        TextEditingController(text: day(today.subtract(const Duration(days: 6))));
    final toController = TextEditingController(text: day(today));
    final workers = state.fetchWorkers();
    String selectedSite = '';
    String? selectedProject = state.projects.isNotEmpty ? state.projects.first.id : '';
    bool isSubmitting = false;
    String? formError;

    int attendanceDaysInRange(String wId, String startStr, String endStr) {
      if (wId.isEmpty) return 0;
      final start = DateTime.tryParse(startStr);
      final end = DateTime.tryParse(endStr);
      if (start == null || end == null) return 0;
      final startOnly = DateTime(start.year, start.month, start.day);
      final endOnly = DateTime(end.year, end.month, end.day);
      final seenDays = <String>{};
      for (final a in state.attendance) {
        if (a.workerId != wId || a.date == null) continue;
        final st = a.status.trim().toLowerCase();
        if (st == 'absent' || st == 'leave') continue;
        final local = a.date!.toLocal();
        final d = DateTime(local.year, local.month, local.day);
        if (!d.isBefore(startOnly) && !d.isAfter(endOnly)) {
          seenDays.add(day(d));
        }
      }
      return seenDays.length;
    }

    bool hasOverlappingPayable(String wId, String startStr, String endStr) {
      final start = DateTime.tryParse(startStr);
      final end = DateTime.tryParse(endStr);
      if (wId.isEmpty || start == null || end == null) return false;
      for (final p in state.wagePayables) {
        if (p.workerId != wId) continue;
        final st = p.status.trim().toLowerCase();
        if (st == 'cancelled' || st == 'rejected') continue;
        final ps = DateTime.tryParse(p.periodStart);
        final pe = DateTime.tryParse(p.periodEnd);
        if (ps == null || pe == null) continue;
        if (!end.isBefore(ps) && !start.isAfter(pe)) return true;
      }
      return false;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final units = int.tryParse(shiftsController.text.trim()) ?? 0;
            final rate = double.tryParse(rateController.text.trim()) ?? 0;
            final adj = double.tryParse(adjustmentsController.text.trim()) ?? 0;
            final basePay = units * rate;
            final estimatedPayable = (basePay + adj) < 0 ? 0.0 : (basePay + adj);
            final attDays = attendanceDaysInRange(
              workerId,
              fromController.text.trim(),
              toController.text.trim(),
            );
            final projectSites = (selectedProject != null && selectedProject!.isNotEmpty)
                ? state.sites.where((s) => s.projectId == selectedProject).toList()
                : <SiteItem>[];

            Future<void> pickDate(TextEditingController ctrl) async {
              final initial = DateTime.tryParse(ctrl.text.trim()) ?? today;
              final picked = await showDatePicker(
                context: ctx,
                initialDate: initial,
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                setModalState(() {
                  ctrl.text = day(picked);
                  formError = null;
                });
              }
            }

            return PopScope(
              canPop: !isSubmitting,
              child: SafeArea(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 18,
                    bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Generate Certified Wage Payable',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (formError != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFECACA)),
                            ),
                            child: Text(
                              formError!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFDC2626),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const Text('Worker *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        WorkerDropdown(
                          workers: workers,
                          onChanged: (w) => setModalState(() {
                            workerId = w.id;
                            workerName = w.name;
                            workerTrade = w.trade;
                            formError = null;
                            final wRate = w.dailyRate;
                            if (wRate != null && wRate > 0) {
                              rateController.text = wRate.toStringAsFixed(wRate % 1 == 0 ? 0 : 2);
                            }
                            final matchedDays = attendanceDaysInRange(
                              w.id,
                              fromController.text.trim(),
                              toController.text.trim(),
                            );
                            if (matchedDays > 0 && shiftsController.text.trim().isEmpty) {
                              shiftsController.text = '$matchedDays';
                            }
                          }),
                        ),
                        if (workerTrade.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Trade: $workerTrade • Attendance in period: $attDays day(s)',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Zone', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue: (selectedProject == '' ||
                                            state.projects.any((p) => p.id == selectedProject))
                                        ? selectedProject
                                        : '',
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                                    ),
                                    items: [
                                      const DropdownMenuItem(value: '', child: Text('Org-level / No Zone', overflow: TextOverflow.ellipsis)),
                                      ...state.projects.map(
                                        (p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)),
                                      ),
                                    ],
                                    onChanged: isSubmitting
                                        ? null
                                        : (v) => setModalState(() {
                                              selectedProject = v ?? '';
                                              selectedSite = '';
                                              formError = null;
                                            }),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Site', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey(selectedProject),
                                    isExpanded: true,
                                    initialValue: (selectedSite == '' ||
                                            projectSites.any((s) => s.id == selectedSite))
                                        ? selectedSite
                                        : '',
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                                    ),
                                    items: [
                                      const DropdownMenuItem(value: '', child: Text('No site')),
                                      ...projectSites.map(
                                        (s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis)),
                                      ),
                                    ],
                                    onChanged: isSubmitting
                                        ? null
                                        : (v) => setModalState(() {
                                              selectedSite = v ?? '';
                                              formError = null;
                                            }),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: fromController,
                                enabled: !isSubmitting,
                                onChanged: (_) => setModalState(() => formError = null),
                                decoration: InputDecoration(
                                  labelText: 'Period Start Date *',
                                  hintText: 'yyyy-mm-dd',
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.calendar_today_outlined, size: 17),
                                    onPressed: isSubmitting ? null : () => pickDate(fromController),
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: toController,
                                enabled: !isSubmitting,
                                onChanged: (_) => setModalState(() => formError = null),
                                decoration: InputDecoration(
                                  labelText: 'Period End Date *',
                                  hintText: 'yyyy-mm-dd',
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.calendar_today_outlined, size: 17),
                                    onPressed: isSubmitting ? null : () => pickDate(toController),
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Units Worked (Days) *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: shiftsController,
                                    enabled: !isSubmitting,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    onChanged: (_) => setModalState(() => formError = null),
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 6',
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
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
                                  const Text('Approved Rate / Unit (₹) *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  TextField(
                                    controller: rateController,
                                    enabled: !isSubmitting,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                                    onChanged: (_) => setModalState(() => formError = null),
                                    decoration: InputDecoration(
                                      hintText: 'e.g. 800',
                                      prefixText: '₹ ',
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: adjustmentsController,
                          enabled: !isSubmitting,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d{0,2}'))],
                          onChanged: (_) => setModalState(() => formError = null),
                          decoration: InputDecoration(
                            labelText: 'Adjustments (Overtime / Bonus / Deductions) (₹)',
                            hintText: '0 (use - for deductions)',
                            prefixText: '₹ ',
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Estimated Payable (Draft)',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF065F46)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatInr(estimatedPayable),
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF475569),
                                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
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
                                onPressed: isSubmitting
                                    ? null
                                    : () async {
                                        final startStr = fromController.text.trim();
                                        final endStr = toController.text.trim();
                                        final startDt = DateTime.tryParse(startStr);
                                        final endDt = DateTime.tryParse(endStr);
                                        final parsedRate = double.tryParse(rateController.text.trim());
                                        final parsedDays = int.tryParse(shiftsController.text.trim());
                                        final parsedAdj = double.tryParse(adjustmentsController.text.trim()) ?? 0;

                                        if (workerId.isEmpty) {
                                          setModalState(() => formError = 'Please select a worker.');
                                          return;
                                        }
                                        if (startDt == null || endDt == null) {
                                          setModalState(() => formError = 'Enter valid Period Start and End dates (yyyy-mm-dd).');
                                          return;
                                        }
                                        if (startDt.isAfter(endDt)) {
                                          setModalState(() => formError = 'Period End Date cannot be before Period Start Date.');
                                          return;
                                        }
                                        if (hasOverlappingPayable(workerId, startStr, endStr)) {
                                          setModalState(() => formError = 'An active wage payable already exists for this worker in the selected period.');
                                          return;
                                        }
                                        if (parsedDays == null || parsedDays <= 0) {
                                          setModalState(() => formError = 'Units Worked must be greater than zero.');
                                          return;
                                        }
                                        if (parsedRate == null || parsedRate <= 0) {
                                          setModalState(() => formError = 'Approved Rate per Unit must be greater than zero.');
                                          return;
                                        }
                                        if ((parsedRate * parsedDays + parsedAdj) < 0) {
                                          setModalState(() => formError = 'Deductions cannot exceed base pay.');
                                          return;
                                        }

                                        setModalState(() {
                                          isSubmitting = true;
                                          formError = null;
                                        });
                                        final wpNum = 'WP-2026-${(state.wagePayables.length + 1).toString().padLeft(3, '0')}';
                                        final ok = await state.addWagePayable(WagePayable(
                                          id: 'wp_${DateTime.now().millisecondsSinceEpoch}',
                                          payableNumber: wpNum,
                                          workerId: workerId,
                                          workerOrTradeGroup: workerName,
                                          siteId: selectedSite,
                                          siteName: state.sites.where((s) => s.id == selectedSite).map((s) => s.name).join(),
                                          projectId: selectedProject ?? '',
                                          projectName: state.projects.where((p) => p.id == selectedProject).map((p) => p.name).join(),
                                          amount: parsedRate * parsedDays + parsedAdj,
                                          ratePerDay: parsedRate,
                                          totalDays: parsedDays,
                                          periodStart: startStr,
                                          periodEnd: endStr,
                                          payPeriod: '$startStr to $endStr',
                                          status: 'Draft',
                                          createdAt: formatDate(DateTime.now()),
                                        ));
                                        if (!mounted) return;
                                        if (ok) {
                                          if (ctx.mounted) Navigator.pop(ctx);
                                          ScaffoldMessenger.of(this.context).showSnackBar(
                                            const SnackBar(
                                              backgroundColor: Color(0xFF075B43),
                                              content: Text('Wage payable saved as draft'),
                                            ),
                                          );
                                          await state.fetchLiveData(force: true);
                                        } else {
                                          if (ctx.mounted) {
                                            setModalState(() {
                                              isSubmitting = false;
                                              formError = state.lastMutationError ?? 'Could not save wage payable. Please try again.';
                                            });
                                          }
                                        }
                                      },
                                child: isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Text('Generate Payable', style: TextStyle(fontWeight: FontWeight.bold)),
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

  void _showRegisterWorkerModal(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController();
    final tradeCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emergNameCtrl = TextEditingController();
    final emergPhoneCtrl = TextEditingController();

    String? selectedCategory = 'Skilled Craftsman';
    String paymentBasis = 'daily';
    String? selectedProjectId = state.projects.isNotEmpty ? state.projects.first.id : '';
    String? selectedSiteId = '';
    bool isSubmitting = false;
    String? formError;

    const categories = <String>[
      'Skilled Craftsman',
      'Semi-Skilled',
      'General Labour',
      'Foreman',
      'Supervisor',
      'Equipment Operator',
      'Subcontractor Crew',
    ];

    const paymentBases = <(String value, String label, String unitSuffix)>[
      ('daily', 'Daily Wage (Standard)', '/day'),
      ('hourly', 'Hourly Rate', '/hr'),
      ('monthly', 'Monthly Fixed', '/mo'),
    ];

    const quickTrades = <String>[
      'Mason',
      'Helper',
      'Bar Bender',
      'Carpenter',
      'Electrician',
      'Plumber',
    ];

    InputDecoration fieldDeco({
      required String label,
      String? hint,
      IconData? icon,
      String? prefixText,
      String? suffixText,
    }) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          prefixText: prefixText,
          suffixText: suffixText,
          prefixIcon: icon != null ? Icon(icon, size: 19, color: AppColors.textSecondary) : null,
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFF075B43), width: 1.5),
          ),
        );

    Widget sectionCard({
      required IconData icon,
      required String title,
      required List<Widget> children,
    }) =>
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: const Color(0xFF075B43)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        );

    bool isValidPhone(String raw) {
      final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.length >= 7 && digits.length <= 15;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final liveState = Provider.of<AppState>(ctx, listen: true);
          final canManageWorkers = liveState.hasPermission(AppPermission.labourWorkerManage);
          final ProjectsLoading = !liveState.has(DataSource.projects) && liveState.isFetchingLive;
          final ProjectsFailed =
              liveState.projects.isEmpty && liveState.failedSources.contains(DataSource.projects);
          final sitesLoading = !liveState.has(DataSource.sites) && liveState.isFetchingLive;
          final sitesFailed =
              liveState.sites.isEmpty && liveState.failedSources.contains(DataSource.sites);

          final projectSites = (selectedProjectId != null && selectedProjectId!.isNotEmpty)
              ? liveState.sites.where((s) => s.projectId == selectedProjectId).toList()
              : <SiteItem>[];
          if (selectedSiteId != null &&
              selectedSiteId!.isNotEmpty &&
              !projectSites.any((s) => s.id == selectedSiteId)) {
            selectedSiteId = '';
          }

          final rateSuffix = paymentBases
              .firstWhere((b) => b.$1 == paymentBasis, orElse: () => paymentBases.first)
              .$3;

          return PopScope(
            canPop: !isSubmitting,
            child: SafeArea(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 18,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.person_add_alt_1_rounded,
                              color: Color(0xFF075B43),
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Register Direct Labour Worker',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Add a worker to your active payroll & site roster',
                                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (formError != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            formError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!canManageWorkers) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            'Your role does not have permission to register workers.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF92400E),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Worker Information
                      sectionCard(
                        icon: Icons.badge_outlined,
                        title: 'WORKER INFORMATION',
                        children: [
                          TextField(
                            controller: nameCtrl,
                            enabled: !isSubmitting,
                            textCapitalization: TextCapitalization.words,
                            decoration: fieldDeco(
                              label: 'Full Legal Name *',
                              hint: 'e.g. Rajesh Kumar',
                              icon: Icons.person_outline_rounded,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: tradeCtrl,
                            enabled: !isSubmitting,
                            textCapitalization: TextCapitalization.words,
                            decoration: fieldDeco(
                              label: 'Craft / Trade Specification *',
                              hint: 'e.g. Mason, Bar Bender, Electrician',
                              icon: Icons.engineering_outlined,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final t in quickTrades)
                                ChoiceChip(
                                  label: Text(t, style: const TextStyle(fontSize: 11)),
                                  selected: tradeCtrl.text.trim().toLowerCase() == t.toLowerCase(),
                                  selectedColor: const Color(0xFFECFDF5),
                                  onSelected: isSubmitting
                                      ? null
                                      : (_) => setModalState(() {
                                            tradeCtrl.text = t;
                                            formError = null;
                                          }),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: selectedCategory,
                            decoration: fieldDeco(
                              label: 'Category *',
                              icon: Icons.category_outlined,
                            ),
                            items: categories
                                .map((c) => DropdownMenuItem(value: c, child: Text(c, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: isSubmitting
                                ? null
                                : (v) => setModalState(() {
                                      selectedCategory = v;
                                      formError = null;
                                    }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Payment Information
                      sectionCard(
                        icon: Icons.payments_outlined,
                        title: 'PAYMENT INFORMATION',
                        children: [
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: paymentBasis,
                            decoration: fieldDeco(
                              label: 'Payment Basis *',
                              icon: Icons.schedule_outlined,
                            ),
                            items: paymentBases
                                .map((b) => DropdownMenuItem(value: b.$1, child: Text(b.$2, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: isSubmitting
                                ? null
                                : (v) => setModalState(() {
                                      paymentBasis = v ?? 'daily';
                                      formError = null;
                                    }),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: rateCtrl,
                            enabled: !isSubmitting,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                            ],
                            decoration: fieldDeco(
                              label: 'Approved Standard Wage Rate (₹) *',
                              hint: 'e.g. 850',
                              prefixText: '₹ ',
                              suffixText: rateSuffix,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Project & Site Assignment
                      sectionCard(
                        icon: Icons.domain_outlined,
                        title: 'Zone & SITE ASSIGNMENT',
                        children: [
                      if (ProjectsLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 8),
                              Text('Loading Zones...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        )
                      else if (ProjectsFailed)
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Could not load Zones.', style: TextStyle(fontSize: 12, color: Color(0xFFDC2626))),
                            ),
                            TextButton(
                              onPressed: isSubmitting ? null : () => liveState.fetchLiveData(force: true),
                              child: const Text('Retry'),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: (selectedProjectId == '' ||
                                  liveState.projects.any((p) => p.id == selectedProjectId))
                              ? selectedProjectId
                              : '',
                          decoration: InputDecoration(
                            labelText: 'Primary Zone Assignment *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('Unassigned / Floating Pool', overflow: TextOverflow.ellipsis),
                            ),
                            ...liveState.projects.map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: isSubmitting
                              ? null
                              : (v) => setModalState(() {
                                    selectedProjectId = v ?? '';
                                    selectedSiteId = '';
                                    formError = null;
                                  }),
                        ),
                      const SizedBox(height: 10),
                      if (sitesLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 8),
                              Text('Loading sites...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        )
                      else if (sitesFailed)
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Could not load sites.', style: TextStyle(fontSize: 12, color: Color(0xFFDC2626))),
                            ),
                            TextButton(
                              onPressed: isSubmitting ? null : () => liveState.fetchLiveData(force: true),
                              child: const Text('Retry'),
                            ),
                          ],
                        )
                      else
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: (selectedSiteId == '' ||
                                  projectSites.any((s) => s.id == selectedSiteId))
                              ? selectedSiteId
                              : '',
                          decoration: InputDecoration(
                            labelText: 'Primary Site Assignment',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                (selectedProjectId == null || selectedProjectId!.isEmpty)
                                    ? 'Unassigned'
                                    : (projectSites.isEmpty
                                        ? 'No sites for selected Zone'
                                        : 'All Zone Sites / Unassigned'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...projectSites.map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(s.name, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (isSubmitting || selectedProjectId == null || selectedProjectId!.isEmpty)
                              ? null
                              : (v) => setModalState(() {
                                    selectedSiteId = v ?? '';
                                    formError = null;
                                  }),
                        ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Contact Information
                      sectionCard(
                        icon: Icons.contact_phone_outlined,
                        title: 'CONTACT INFORMATION (OPTIONAL)',
                        children: [
                          TextField(
                            controller: phoneCtrl,
                            enabled: !isSubmitting,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]'))],
                            decoration: fieldDeco(
                              label: 'Contact Phone',
                              hint: 'e.g. +91 9876543210',
                              icon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: emergNameCtrl,
                            enabled: !isSubmitting,
                            textCapitalization: TextCapitalization.words,
                            decoration: fieldDeco(
                              label: 'Emergency Contact Name',
                              icon: Icons.person_pin_outlined,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: emergPhoneCtrl,
                            enabled: !isSubmitting,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]'))],
                            decoration: fieldDeco(
                              label: 'Emergency Contact Phone',
                              icon: Icons.emergency_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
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
                              onPressed: (isSubmitting || !canManageWorkers)
                                  ? null
                                  : () async {
                                      final name = nameCtrl.text.trim();
                                      final trade = tradeCtrl.text.trim();
                                      final rawRate = rateCtrl.text.trim();
                                      final rate = double.tryParse(rawRate);
                                      final phone = phoneCtrl.text.trim();
                                      final emergPhone = emergPhoneCtrl.text.trim();

                                      if (name.isEmpty) {
                                        setModalState(() => formError = 'Full Legal Name is required.');
                                        return;
                                      }
                                      if (trade.isEmpty) {
                                        setModalState(() => formError = 'Craft / Trade Specification is required.');
                                        return;
                                      }
                                      if (selectedCategory == null || selectedCategory!.isEmpty) {
                                        setModalState(() => formError = 'Please select a worker category.');
                                        return;
                                      }
                                      if (rawRate.isEmpty || rate == null || rate <= 0) {
                                        setModalState(() => formError = 'Enter a valid positive wage rate in ₹ (> 0).');
                                        return;
                                      }
                                      if (selectedSiteId != null &&
                                          selectedSiteId!.isNotEmpty &&
                                          !projectSites.any((s) => s.id == selectedSiteId)) {
                                        setModalState(() => formError = 'Selected site does not belong to the chosen zone.');
                                        return;
                                      }
                                      if (phone.isNotEmpty && !isValidPhone(phone)) {
                                        setModalState(() => formError = 'Enter a valid Contact Phone (7–15 digits).');
                                        return;
                                      }
                                      if (emergPhone.isNotEmpty && !isValidPhone(emergPhone)) {
                                        setModalState(() => formError = 'Enter a valid Emergency Contact Phone (7–15 digits).');
                                        return;
                                      }

                                      setModalState(() {
                                        isSubmitting = true;
                                        formError = null;
                                      });

                                      final created = await ApiService().registerWorker(
                                        fullName: name,
                                        craftTrade: trade,
                                        category: selectedCategory!,
                                        paymentBasis: paymentBasis,
                                        wageRate: rate,
                                        projectId: selectedProjectId,
                                        siteId: selectedSiteId,
                                        phone: phone,
                                        emergencyContactName: emergNameCtrl.text.trim(),
                                        emergencyContactPhone: emergPhone,
                                      );
                                      if (!mounted) return;
                                      if (created != null) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        ScaffoldMessenger.of(this.context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF075B43),
                                            content: Text('Registered ${created.name} ($trade).'),
                                          ),
                                        );
                                        await liveState.fetchLiveData(force: true);
                                        await _loadRosterWorkers(force: true);
                                      } else {
                                        if (ctx.mounted) {
                                          setModalState(() {
                                            isSubmitting = false;
                                            formError = ApiService().lastMutationError ??
                                                'Could not register worker. Please try again.';
                                          });
                                        }
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Save Worker', style: TextStyle(fontWeight: FontWeight.bold)),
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
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: WORKER TRADE ROSTER VIEW
  // ---------------------------------------------------------------------------
  String _resolveWorkerProjectName(WorkerOption w, AppState state) {
    if (w.projectName.trim().isNotEmpty) return w.projectName.trim();
    if (w.projectId.isNotEmpty) {
      for (final p in state.projects) {
        if (p.id == w.projectId) return p.name;
      }
    }
    return 'Unassigned';
  }

  String _resolveWorkerSiteName(WorkerOption w, AppState state) {
    if (w.siteName.trim().isNotEmpty) return w.siteName.trim();
    if (w.siteId.isNotEmpty) {
      for (final s in state.sites) {
        if (s.id == w.siteId) return s.name;
      }
    }
    return '';
  }

  String _formatWorkerRate(WorkerOption w) {
    if (w.dailyRate == null || w.dailyRate! <= 0) return '—';
    final basis = w.paymentBasis.trim().toLowerCase();
    final suffix = switch (basis) {
      'hourly' => '/hr',
      'monthly' => '/mo',
      _ => '/day',
    };
    return '${formatInr(w.dailyRate!)}$suffix';
  }

  Widget _buildWorkerTradeRosterView(BuildContext context, AppState state, bool isDesktop) {
    if (_rosterLoading && _rosterWorkers.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Column(
          children: [
            CircularProgressIndicator(color: Color(0xFF075B43)),
            SizedBox(height: 14),
            Text(
              'Loading worker trade roster...',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    if (_rosterError != null && _rosterWorkers.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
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
              'Unable to load Worker Trade Roster',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              _rosterError!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF075B43),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _loadRosterWorkers(force: true),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final canManageWorkers = state.hasPermission(AppPermission.labourWorkerManage);

    if (_rosterWorkers.isEmpty) {
      return _buildEmptyState(
        icon: Icons.engineering_outlined,
        title: 'No workers in trade roster',
        subtitle: 'Register direct labour workers with their craft/trade, category, and wage rate.',
        actionLabel: canManageWorkers ? '+ Register Worker' : 'Refresh Roster',
        onAction: canManageWorkers
            ? () => _showRegisterWorkerModal(context, state)
            : () => _loadRosterWorkers(force: true),
      );
    }

    final q = _searchQuery.toLowerCase().trim();
    final filtered = _rosterWorkers.where((w) {
      final projectName = _resolveWorkerProjectName(w, state);
      final siteName = _resolveWorkerSiteName(w, state);

      if (q.isNotEmpty) {
        final matchesSearch = w.name.toLowerCase().contains(q) ||
            w.trade.toLowerCase().contains(q) ||
            w.category.toLowerCase().contains(q) ||
            w.phone.toLowerCase().contains(q) ||
            projectName.toLowerCase().contains(q) ||
            siteName.toLowerCase().contains(q);
        if (!matchesSearch) return false;
      }

      if (_selectedRosterStatus == 'Active' && !w.isActive) return false;
      if (_selectedRosterStatus == 'Inactive' && w.isActive) return false;

      if (_selectedTradeFilter != 'All Trades' &&
          w.trade.trim().toLowerCase() != _selectedTradeFilter.toLowerCase()) {
        return false;
      }

      if (_selectedProjectFilter != 'All Projects' &&
          projectName.toLowerCase() != _selectedProjectFilter.toLowerCase()) {
        return false;
      }

      return true;
    }).toList();

    final activeCount = _rosterWorkers.where((w) => w.isActive).length;
    final tradeCount = _rosterWorkers
        .map((w) => w.trade.trim().toLowerCase())
        .where((t) => t.isNotEmpty)
        .toSet()
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _rosterStatChip('Total', '${_rosterWorkers.length}', const Color(0xFF075B43)),
                  _rosterStatChip('Active', '$activeCount', const Color(0xFF059669)),
                  _rosterStatChip('Trades', '$tradeCount', const Color(0xFF0284C7)),
                  if (filtered.length != _rosterWorkers.length)
                    _rosterStatChip('Showing', '${filtered.length}', const Color(0xFF64748B)),
                ],
              ),
              if (canManageWorkers)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF075B43),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  ),
                  onPressed: () => _showRegisterWorkerModal(context, state),
                  icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                  label: const Text('Register Worker', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _buildEmptyState(
            icon: Icons.filter_list_off_rounded,
            title: 'No matching workers',
            subtitle: 'No workers match the current search, status, trade, or Zone filters.',
            actionLabel: 'Clear Filters',
            onAction: () => setState(() {
              _searchQuery = '';
              _selectedRosterStatus = 'All Workers';
              _selectedTradeFilter = 'All Trades';
              _selectedProjectFilter = 'All Zones';
            }),
          )
        else if (isDesktop)
          _buildDesktopRosterTable(context, state, filtered, canManageWorkers)
        else
          Column(
            children: filtered
                .map((w) => _buildMobileRosterCard(context, state, w, canManageWorkers))
                .toList(),
          ),
      ],
    );
  }

  Widget _rosterStatChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopRosterTable(
    BuildContext context,
    AppState state,
    List<WorkerOption> workers,
    bool canManageWorkers,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
          columns: const [
            DataColumn(label: Text('Worker', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Trade / Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Wage Rate', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Assignment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          ],
          rows: workers.map((w) {
            final projectName = _resolveWorkerProjectName(w, state);
            final siteName = _resolveWorkerSiteName(w, state);
            final assignment = siteName.isNotEmpty ? '$projectName • $siteName' : projectName;
            final isActive = w.isActive;
            return DataRow(
              cells: [
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(w.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      if (w.phone.isNotEmpty)
                        Text(w.phone, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        w.trade.isNotEmpty ? w.trade : 'General',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                      if (w.category.isNotEmpty)
                        Text(w.category, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                DataCell(
                  Text(
                    _formatWorkerRate(w),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF075B43)),
                  ),
                ),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(assignment, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                  ),
                ),
                DataCell(_workerStatusBadge(isActive)),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => _showWorkerDetailsSheet(context, state, w),
                        child: const Text('View', style: TextStyle(fontSize: 12)),
                      ),
                      if (canManageWorkers)
                        TextButton(
                          onPressed: () => _showEditWorkerModal(context, state, w),
                          child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _workerStatusBadge(bool isActive) {
    final bg = isActive ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9);
    final fg = isActive ? const Color(0xFF059669) : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(
        isActive ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildMobileRosterCard(
    BuildContext context,
    AppState state,
    WorkerOption w,
    bool canManageWorkers,
  ) {
    final projectName = _resolveWorkerProjectName(w, state);
    final siteName = _resolveWorkerSiteName(w, state);
    final assignment = siteName.isNotEmpty ? '$siteName • $projectName' : projectName;
    final initials = w.name.trim().isNotEmpty
        ? w.name.trim().split(RegExp(r'\s+')).take(2).map((p) => p[0].toUpperCase()).join()
        : 'W';

    return InkWell(
      onTap: () => _showWorkerDetailsSheet(context, state, w),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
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
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF075B43).withValues(alpha: 0.1),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF075B43),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (w.trade.isNotEmpty) w.trade else 'General Labour',
                          if (w.category.isNotEmpty) w.category,
                        ].join(' • '),
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                _workerStatusBadge(w.isActive),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.domain_rounded, size: 14, color: Color(0xFF64748B)),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    assignment,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (w.phone.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF64748B)),
                  const SizedBox(width: 5),
                  Text(w.phone, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ],
              ),
            ],
            const Divider(height: 20, color: AppColors.border),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('WAGE RATE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text(
                        _formatWorkerRate(w),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF075B43)),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canManageWorkers)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF075B43),
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () => _showEditWorkerModal(context, state, w),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () => _showWorkerDetailsSheet(context, state, w),
                        child: const Text('Details', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showWorkerDetailsSheet(BuildContext context, AppState state, WorkerOption w) {
    final canManageWorkers = state.hasPermission(AppPermission.labourWorkerManage);
    final projectName = _resolveWorkerProjectName(w, state);
    final siteName = _resolveWorkerSiteName(w, state);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          w.trade.isNotEmpty ? w.trade : 'Direct Labour Worker',
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  _workerStatusBadge(w.isActive),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),
              _workerDetailRow('Category', w.category.isNotEmpty ? w.category : '—'),
              _workerDetailRow('Wage Rate', _formatWorkerRate(w)),
              _workerDetailRow('Payment Basis', w.paymentBasis.isNotEmpty ? w.paymentBasis.toUpperCase() : 'DAILY'),
              _workerDetailRow('Zone Assignment', projectName),
              _workerDetailRow('Site Assignment', siteName.isNotEmpty ? siteName : 'All Zone Sites / Unassigned'),
              _workerDetailRow('Contact Phone', w.phone.isNotEmpty ? w.phone : '—'),
              _workerDetailRow('Emergency Contact', w.emergencyContactName.isNotEmpty ? w.emergencyContactName : '—'),
              _workerDetailRow('Emergency Phone', w.emergencyContactPhone.isNotEmpty ? w.emergencyContactPhone : '—'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ),
                  if (canManageWorkers) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showEditWorkerModal(context, state, w);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit Worker'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _workerDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditWorkerModal(BuildContext context, AppState state, WorkerOption w) {
    final nameCtrl = TextEditingController(text: w.name);
    final tradeCtrl = TextEditingController(text: w.trade);
    final rateCtrl = TextEditingController(
      text: w.dailyRate != null && w.dailyRate! > 0 ? w.dailyRate!.toStringAsFixed(0) : '',
    );
    final phoneCtrl = TextEditingController(text: w.phone);
    final emergNameCtrl = TextEditingController(text: w.emergencyContactName);
    final emergPhoneCtrl = TextEditingController(text: w.emergencyContactPhone);

    const categories = <String>[
      'Skilled Craftsman',
      'Semi-Skilled',
      'General Labour',
      'Foreman',
      'Supervisor',
      'Equipment Operator',
      'Subcontractor Crew',
    ];
    String selectedCategory = categories.contains(w.category) ? w.category : categories.first;
    String paymentBasis = ['daily', 'hourly', 'monthly'].contains(w.paymentBasis.toLowerCase())
        ? w.paymentBasis.toLowerCase()
        : 'daily';
    String workerStatus = w.isActive ? 'active' : 'inactive';
    String? selectedProjectId = state.projects.any((p) => p.id == w.projectId)
        ? w.projectId
        : (state.projects.isNotEmpty ? state.projects.first.id : '');
    String? selectedSiteId = state.sites.any((s) => s.id == w.siteId) ? w.siteId : '';
    bool isSubmitting = false;
    String? formError;

    bool isValidPhone(String raw) {
      final cleaned = raw.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
      return cleaned.length >= 7 && cleaned.length <= 15 && RegExp(r'^\d+$').hasMatch(cleaned);
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final liveState = Provider.of<AppState>(this.context);
          final projectSites = (selectedProjectId == null || selectedProjectId!.isEmpty)
              ? <SiteItem>[]
              : liveState.sites.where((s) => s.projectId == selectedProjectId).toList();
          if (selectedSiteId != null &&
              selectedSiteId!.isNotEmpty &&
              !projectSites.any((s) => s.id == selectedSiteId)) {
            selectedSiteId = '';
          }

          return Dialog(
            backgroundColor: Colors.white,
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Edit Worker Profile',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Legal Name *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: tradeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Craft / Trade Specification *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Category *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: categories
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => selectedCategory = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: paymentBasis,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Payment Basis *',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                              items: const [
                                DropdownMenuItem(value: 'daily', child: Text('Daily', overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(value: 'hourly', child: Text('Hourly', overflow: TextOverflow.ellipsis)),
                                DropdownMenuItem(value: 'monthly', child: Text('Monthly', overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (v) {
                                if (v != null) setModalState(() => paymentBasis = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: rateCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Wage Rate (₹) *',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: workerStatus,
                        decoration: const InputDecoration(
                          labelText: 'Roster Status',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'active', child: Text('Active')),
                          DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => workerStatus = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedProjectId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Primary Zone Assignment',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(value: '', child: Text('Unassigned')),
                          ...liveState.projects.map(
                            (p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(p.name, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (v) => setModalState(() {
                          selectedProjectId = v ?? '';
                          selectedSiteId = '';
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSiteId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Primary Site Assignment',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(value: '', child: Text('All Zone Sites / Unassigned')),
                          ...projectSites.map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(s.name, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (v) => setModalState(() => selectedSiteId = v ?? ''),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Contact Phone',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emergNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Emergency Contact Name',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emergPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Emergency Contact Phone',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      if (formError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          formError!,
                          style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF075B43),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final name = nameCtrl.text.trim();
                                      final trade = tradeCtrl.text.trim();
                                      final rate = double.tryParse(rateCtrl.text.trim());
                                      final phone = phoneCtrl.text.trim();
                                      final emergPhone = emergPhoneCtrl.text.trim();

                                      if (name.isEmpty) {
                                        setModalState(() => formError = 'Full Legal Name is required.');
                                        return;
                                      }
                                      if (trade.isEmpty) {
                                        setModalState(() => formError = 'Craft / Trade Specification is required.');
                                        return;
                                      }
                                      if (rate == null || rate <= 0) {
                                        setModalState(() => formError = 'Enter a valid positive wage rate in ₹ (> 0).');
                                        return;
                                      }
                                      if (phone.isNotEmpty && !isValidPhone(phone)) {
                                        setModalState(() => formError = 'Enter a valid Contact Phone (7–15 digits).');
                                        return;
                                      }
                                      if (emergPhone.isNotEmpty && !isValidPhone(emergPhone)) {
                                        setModalState(() => formError = 'Enter a valid Emergency Contact Phone (7–15 digits).');
                                        return;
                                      }

                                      setModalState(() {
                                        isSubmitting = true;
                                        formError = null;
                                      });

                                      final updated = await ApiService().updateWorker(
                                        workerId: w.id,
                                        fullName: name,
                                        craftTrade: trade,
                                        category: selectedCategory,
                                        paymentBasis: paymentBasis,
                                        wageRate: rate,
                                        status: workerStatus,
                                        projectId: selectedProjectId,
                                        siteId: selectedSiteId,
                                        phone: phone,
                                        emergencyContactName: emergNameCtrl.text.trim(),
                                        emergencyContactPhone: emergPhone,
                                      );
                                      if (!mounted) return;
                                      if (updated != null) {
                                        if (ctx.mounted) Navigator.pop(ctx);
                                        ScaffoldMessenger.of(this.context).showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF075B43),
                                            content: Text('Updated ${updated.name} ($trade).'),
                                          ),
                                        );
                                        await _loadRosterWorkers(force: true);
                                        await liveState.fetchLiveData(force: true);
                                      } else if (ctx.mounted) {
                                        setModalState(() {
                                          isSubmitting = false;
                                          formError = ApiService().lastMutationError ??
                                              'Could not update worker. Please try again.';
                                        });
                                      }
                                    },
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Text('Save Changes'),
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
      ),
    );
  }
}