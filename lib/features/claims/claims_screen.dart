import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/models/overview_records.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/api_form_fields.dart';
import '../../shared/components/overview_widgets.dart';

/// Module 8 — Claims Module
/// Commercial Subcontract Management — Subcontractor Claims & Invoices:
/// - Super-header: Commercial Subcontract Management
/// - Header: Subcontractor Claims & Invoices
/// - Subtitle: Review progress valuation certificates, retention deductions, and invoice disbursements for Infrys Build.
/// - Action: [+ Create Subcontractor Claim]
/// - Tabs:
///     📑 Valuation Claims (0)
///     💳 Tax Invoices & Settlements (0)
/// - Filters:
///     Claim Status: All Statuses
/// - Empty state:
///     No subcontractor claims recorded.
///     Click “Create Subcontractor Claim” to submit progress payment applications.
class ClaimsScreen extends StatefulWidget {
  const ClaimsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends State<ClaimsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedStatus = 'All Statuses';
  String _searchQuery = '';

  final List<String> _statuses = [
    'All Statuses',
    'Draft',
    'Submitted',
    'Under Review',
    'Approved',
    'Rejected',
    'Closed',
  ];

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
    final valuationClaims = state.claims;
    final taxInvoices = state.subcontractorInvoices;

    final bodyContent = RefreshIndicator(
      onRefresh: () => state.fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(sources: {DataSource.claims, DataSource.subcontractorInvoices}),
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Commercial Subcontract Management',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1D5CE5),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Subcontractor Claims & Invoices',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Review progress valuation certificates, retention deductions, and invoice disbursements.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0E382F),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Create Subcontractor Claim',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () => _showCreateClaimModal(context, state),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 1b. Dynamic Financial Summary Cards
            _buildSummaryCards(state, valuationClaims, taxInvoices),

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
                  indicatorColor: const Color(0xFF0E382F),
                  indicatorWeight: 3,
                  labelColor: const Color(0xFF0E382F),
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  onTap: (_) => setState(() {}),
                  tabs: [
                    Tab(text: '📑 Valuation Claims (${state.display(DataSource.claims, valuationClaims.length)})'),
                    Tab(text: '💳 Tax Invoices & Settlements (${state.display(DataSource.subcontractorInvoices, taxInvoices.length)})'),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. Dropdown Filter (Claim Status)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Claim Status:',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedStatus,
                          isExpanded: true,
                          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                          items: _statuses
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedStatus = val);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search by claim #, subcontractor, or zone...',
                        hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4. Content Area Based on Tab Controller Index
              if (_tabController.index == 0)
                _buildValuationClaimsView(context, state, valuationClaims)
              else
                _buildTaxInvoicesView(taxInvoices),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );

    if (widget.embedded) return bodyContent;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 8),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'claims'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Data',
            onPressed: () => state.fetchLiveData(force: true),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded),
            tooltip: 'Create Subcontractor Claim',
            onPressed: () => _showCreateClaimModal(context, state),
          ),
        ],
      ),
      body: bodyContent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: const Color(0xFF0E382F),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Create Subcontractor Claim',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () => _showCreateClaimModal(context, state),
      ),
    );
  }

  Widget _buildSummaryCards(
    AppState state,
    List<ClaimItem> claims,
    List<SubcontractorInvoice> invoices,
  ) {
    if (_tabController.index == 0) {
      final pendingCount = claims
          .where((c) => metrics.StatusSets.pendingClaim
              .contains(metrics.normalizeStatus(c.status)))
          .length;
      final certifiedAmount = claims
          .where((c) => metrics.StatusSets.certifiedClaim
              .contains(metrics.normalizeStatus(c.status)))
          .fold<double>(0.0, (s, c) => s + c.amount);
      final totalRetention = claims.fold<double>(
        0.0,
        (s, c) => s + (c.amount * (c.retentionPercentage / 100.0)),
      );
      return Column(
        children: [
          Row(
            children: [
              _kpiBox('Total Claims', state.display(DataSource.claims, claims.length), const Color(0xFF1D5CE5)),
              const SizedBox(width: 8),
              _kpiBox('Pending Review', state.display(DataSource.claims, pendingCount), const Color(0xFFD97706)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _kpiBox('Certified Amount', state.has(DataSource.claims) ? formatInr(certifiedAmount) : '—', const Color(0xFF059669)),
              const SizedBox(width: 8),
              _kpiBox('Total Retention', state.has(DataSource.claims) ? formatInr(totalRetention) : '—', const Color(0xFF0E382F)),
            ],
          ),
        ],
      );
    }
    final c = state.commitments;
    final partialCount = invoices
        .where((i) => metrics.normalizeStatus(i.status) == 'partially paid')
        .length;
    return Column(
      children: [
        Row(
          children: [
            _kpiBox('Total Invoiced', state.has(DataSource.subcontractorInvoices) ? formatInr(c.subcontractorInvoiced) : '—', const Color(0xFF1D5CE5)),
            const SizedBox(width: 8),
            _kpiBox('Total Paid', state.has(DataSource.subcontractorInvoices) ? formatInr(c.subcontractorPaid) : '—', const Color(0xFF059669)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _kpiBox('Outstanding', state.has(DataSource.subcontractorInvoices) ? formatInr(c.subcontractorOutstanding) : '—', const Color(0xFFD97706)),
            const SizedBox(width: 8),
            _kpiBox('Partially Paid', state.display(DataSource.subcontractorInvoices, partialCount), const Color(0xFF0E382F)),
          ],
        ),
      ],
    );
  }

  Widget _kpiBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // VIEW: VALUATION CLAIMS
  // ==========================================
  Widget _buildValuationClaimsView(BuildContext context, AppState state, List<ClaimItem> claims) {
    final filtered = claims.where((c) {
      final matchesSearch = c.claimNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.submittedBy.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.projectName.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedStatus != 'All Statuses' &&
          metrics.normalizeStatus(c.status) != metrics.normalizeStatus(_selectedStatus)) {
        return false;
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 48,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No data available.',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            const Text(
              'No subcontractor claims recorded in the connected database.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0E382F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Create Subcontractor Claim', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              onPressed: () => _showCreateClaimModal(context, state),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) => _buildClaimCard(filtered[idx], state),
    );
  }

  Widget _buildClaimCard(ClaimItem claim, AppState state) {
    Color statusBg;
    Color statusColor;

    switch (claim.status) {
      case 'Approved':
        statusBg = const Color(0xFFECFDF5);
        statusColor = const Color(0xFF059669);
        break;
      case 'Closed':
        statusBg = const Color(0xFFEFF6FF);
        statusColor = const Color(0xFF1D5CE5);
        break;
      case 'Rejected':
        statusBg = const Color(0xFFFEE2E2);
        statusColor = const Color(0xFFDC2626);
        break;
      default:
        statusBg = const Color(0xFFFEF3C7);
        statusColor = const Color(0xFFD97706);
        break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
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
              Text(
                claim.claimNumber,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'monospace'),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  claim.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            claim.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.handyman_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(claim.submittedBy, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              ),
              const Text(' • ', style: TextStyle(color: AppColors.textSecondary)),
              Expanded(
                child: Text(
                  '${claim.projectName} (${claim.siteName})',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Claim Amount', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  Text(
                    formatInr(claim.amount),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Submitted', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  Text(
                    claim.submissionDate,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          if (metrics.pendingClaimCount([claim]) > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFDC2626)),
                  ),
                  onPressed: () => showNotSavedNotice(context, 'Claim rejection'),
                  child: const Text('Reject'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => showNotSavedNotice(context, 'Claim certification'),
                  child: const Text('Certify Claim'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // VIEW: TAX INVOICES & SETTLEMENTS
  // ==========================================
  Widget _buildTaxInvoicesView(List<SubcontractorInvoice> invoices) {
    return OverviewRecordList(
      source: DataSource.subcontractorInvoices,
      emptyText: 'No subcontractor invoices recorded.',
      maxRows: 100,
      rows: invoices
          .map((i) => OverviewRow(
                '${i.invoiceNumber} • ${titleCaseStatus(i.status)}',
                subtitle: [
                  i.projectName,
                  i.siteName,
                  if (i.dueDate != null) 'Due ${formatDate(i.dueDate)}',
                  'Paid ${formatInr(i.paidAmount)}',
                ].where((s) => s.isNotEmpty).join(' • '),
                trailing: formatInr(i.totalAmount),
              ))
          .toList(),
    );
  }

  // ==========================================
  // MODAL: CREATE SUBCONTRACTOR VALUATION CLAIM
  // ==========================================
  void _showCreateClaimModal(BuildContext context, AppState state) {
    String vendorId = '';
    final titleCtrl = TextEditingController();
    final retentionCtrl = TextEditingController(text: '5');
    final descCtrl = TextEditingController();
    String selectedSite = '';
    String? selectedProject =
        state.projects.isNotEmpty ? state.projects.first.id : null;
    DateTime? periodStart;
    DateTime? periodEnd;
    bool isSubmitting = false;
    String? formError;

    final wbsRows = <({
      TextEditingController descCtrl,
      TextEditingController qtyCtrl,
      TextEditingController rateCtrl,
      String unit,
    })>[
      (
        descCtrl: TextEditingController(),
        qtyCtrl: TextEditingController(text: '1'),
        rateCtrl: TextEditingController(),
        unit: 'nos',
      ),
    ];

    const unitOptions = [
      'nos',
      'sq.m',
      'cu.m',
      'm',
      'kg',
      'tons',
      'bags',
      'ls',
    ];

    double computeGrossValue() {
      double sum = 0;
      for (final row in wbsRows) {
        final q = double.tryParse(row.qtyCtrl.text.trim()) ?? 0;
        final r =
            double.tryParse(row.rateCtrl.text.replaceAll(',', '').trim()) ?? 0;
        if (q > 0 && r > 0) sum += q * r;
      }
      return sum;
    }

    String isoDay(DateTime d) => d.toIso8601String().split('T').first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final grossValue = computeGrossValue();
            final retentionPct =
                (double.tryParse(retentionCtrl.text.trim()) ?? 0)
                    .clamp(0, 100)
                    .toDouble();
            final retentionAmt = grossValue * (retentionPct / 100.0);
            final netCertified =
                (grossValue - retentionAmt).clamp(0.0, double.infinity);

            final ProjectBoq = selectedProject == null
                ? const <dynamic>[]
                : state.boqItems
                    .where((b) => b.projectId == selectedProject)
                    .take(6)
                    .toList();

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
                            'Create Subcontractor Valuation Claim',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed:
                              isSubmitting ? null : () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 1. Project *
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedProject,
                      decoration: InputDecoration(
                        labelText: 'Zone *',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: state.projects
                          .map((p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(p.name,
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setModalState(() {
                        selectedProject = v ?? selectedProject;
                        selectedSite = '';
                        vendorId = '';
                        formError = null;
                      }),
                    ),
                    const SizedBox(height: 12),

                    // 2. Subcontractor Trade Partner *
                    VendorDropdown(
                      key: ValueKey('claim_vendor_$selectedProject'),
                      vendors: state.vendors,
                      label: 'Subcontractor Trade Partner *',
                      preferred: 'subcontractor',
                      onChanged: (v) => setModalState(() {
                        vendorId = v;
                        formError = null;
                      }),
                    ),
                    const SizedBox(height: 12),

                    // Optional Site & Title
                    DropdownButtonFormField<String>(
                      key: ValueKey('claim_site_$selectedProject'),
                      isExpanded: true,
                      initialValue: selectedSite,
                      decoration: InputDecoration(
                        labelText: 'Construction Site (Optional)',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                            value: '', child: Text('No specific site')),
                        ...state.sites
                            .where((s) => s.projectId == selectedProject)
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name,
                                      overflow: TextOverflow.ellipsis),
                                )),
                      ],
                      onChanged: (v) =>
                          setModalState(() => selectedSite = v ?? ''),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Claim / Valuation Title *',
                        hintText:
                            'e.g. 2nd Floor Rebar Binding Valuation #2',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3 & 4. Valuation Period Start & End *
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final now = DateTime.now();
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: periodStart ??
                                    now.subtract(const Duration(days: 15)),
                                firstDate: DateTime(2020),
                                lastDate: now.add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  periodStart = picked;
                                  formError = null;
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Valuation Period Start *',
                                filled: true,
                                fillColor: AppColors.surfaceElevated,
                                suffixIcon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              child: Text(
                                periodStart == null
                                    ? 'Select start'
                                    : isoDay(periodStart!),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: periodStart == null
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final now = DateTime.now();
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate:
                                    periodEnd ?? periodStart ?? now,
                                firstDate: DateTime(2020),
                                lastDate: now.add(const Duration(days: 365)),
                              );
                              if (picked != null) {
                                setModalState(() {
                                  periodEnd = picked;
                                  formError = null;
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Valuation Period End *',
                                filled: true,
                                fillColor: AppColors.surfaceElevated,
                                suffixIcon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              child: Text(
                                periodEnd == null
                                    ? 'Select end'
                                    : isoDay(periodEnd!),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: periodEnd == null
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Work Breakdown Schedule (WBS)
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Work Breakdown Schedule (WBS) *',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setModalState(() {
                              wbsRows.add((
                                descCtrl: TextEditingController(),
                                qtyCtrl: TextEditingController(text: '1'),
                                rateCtrl: TextEditingController(),
                                unit: 'nos',
                              ));
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded,
                              size: 16),
                          label: const Text('+ Add Work Item'),
                        ),
                      ],
                    ),
                    if (ProjectBoq.isNotEmpty) ...[
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: ProjectBoq.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) {
                            final boq = ProjectBoq[idx];
                            return ActionChip(
                              label: Text(boq.description,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                setModalState(() {
                                  final last = wbsRows.last;
                                  last.descCtrl.text = boq.description;
                                  if (unitOptions.contains(boq.unit)) {
                                    wbsRows[wbsRows.length - 1] = (
                                      descCtrl: last.descCtrl,
                                      qtyCtrl: last.qtyCtrl,
                                      rateCtrl: last.rateCtrl,
                                      unit: boq.unit,
                                    );
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    for (int i = 0; i < wbsRows.length; i++) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Work Item #${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                if (wbsRows.length > 1)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: Color(0xFFDC2626)),
                                    onPressed: () =>
                                        setModalState(() => wbsRows.removeAt(i)),
                                  ),
                              ],
                            ),
                            TextField(
                              controller: wbsRows[i].descCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Work Item Description *',
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: wbsRows[i].qtyCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'Qty *',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue:
                                        unitOptions.contains(wbsRows[i].unit)
                                            ? wbsRows[i].unit
                                            : 'nos',
                                    decoration: const InputDecoration(
                                      labelText: 'Unit',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(),
                                    ),
                                    items: unitOptions
                                        .map((u) => DropdownMenuItem(
                                              value: u,
                                              child: Text(u,
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (u) {
                                      if (u == null) return;
                                      setModalState(() {
                                        final cur = wbsRows[i];
                                        wbsRows[i] = (
                                          descCtrl: cur.descCtrl,
                                          qtyCtrl: cur.qtyCtrl,
                                          rateCtrl: cur.rateCtrl,
                                          unit: u,
                                        );
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: TextField(
                                    controller: wbsRows[i].rateCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'Contract Rate (₹) *',
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                'Work Value: ${formatInr((double.tryParse(wbsRows[i].qtyCtrl.text.trim()) ?? 0) * (double.tryParse(wbsRows[i].rateCtrl.text.replaceAll(',', '').trim()) ?? 0))}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0E382F),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    TextField(
                      controller: retentionCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Retention Deduction (%)',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Valuation Summary Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text('Gross Work Value',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12)),
                              ),
                              const SizedBox(width: 8),
                              Text(formatInr(grossValue),
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Retention Deduction (${retentionPct.toStringAsFixed(1)}%)',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text('- ${formatInr(retentionAmt)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFFB45309))),
                            ],
                          ),
                          const Divider(height: 12),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Net Certified Payable',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0E382F),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatInr(netCertified),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0E382F),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Scope & Valuation Notes (Optional)',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (formError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        formError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0E382F),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if ((selectedProject ?? '').isEmpty) {
                                  setModalState(() =>
                                      formError = 'Please select a zone.');
                                  return;
                                }
                                if (vendorId.isEmpty) {
                                  setModalState(() => formError =
                                      'Please select a subcontractor trade partner.');
                                  return;
                                }
                                if (titleCtrl.text.trim().isEmpty) {
                                  setModalState(() => formError =
                                      'Claim / valuation title is required.');
                                  return;
                                }
                                if (periodStart == null || periodEnd == null) {
                                  setModalState(() => formError =
                                      'Valuation period start and end dates are required.');
                                  return;
                                }
                                if (periodEnd!.isBefore(periodStart!)) {
                                  setModalState(() => formError =
                                      'Valuation period end date cannot be earlier than start date.');
                                  return;
                                }

                                final parsedItems = <ClaimWorkItem>[];
                                for (int i = 0; i < wbsRows.length; i++) {
                                  final desc =
                                      wbsRows[i].descCtrl.text.trim();
                                  final qty = double.tryParse(
                                      wbsRows[i].qtyCtrl.text.trim());
                                  final rate = double.tryParse(wbsRows[i]
                                      .rateCtrl
                                      .text
                                      .replaceAll(',', '')
                                      .trim());
                                  if (desc.isEmpty ||
                                      qty == null ||
                                      qty <= 0 ||
                                      rate == null ||
                                      rate <= 0) {
                                    setModalState(() => formError =
                                        'Complete description, positive quantity, and contract rate for Work Item #${i + 1}.');
                                    return;
                                  }
                                  parsedItems.add(ClaimWorkItem(
                                    description: desc,
                                    unit: wbsRows[i].unit,
                                    quantity: qty,
                                    unitRate: rate,
                                  ));
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  formError = null;
                                });

                                final clmNum =
                                    'CLM-${DateTime.now().year}-${(state.claims.length + 1).toString().padLeft(3, '0')}';
                                final ok = await state.addClaim(
                                  ClaimItem(
                                    id: 'clm_${DateTime.now().millisecondsSinceEpoch}',
                                    claimNumber: clmNum,
                                    title: titleCtrl.text.trim(),
                                    vendorId: vendorId,
                                    submittedBy: state.vendors
                                        .where((v) => v.id == vendorId)
                                        .map((v) => v.name)
                                        .join(),
                                    role: 'Subcontractor',
                                    projectId: selectedProject ?? '',
                                    projectName: state.projects
                                        .where((p) => p.id == selectedProject)
                                        .map((p) => p.name)
                                        .join(),
                                    siteId: selectedSite,
                                    siteName: state.sites
                                        .where((s) => s.id == selectedSite)
                                        .map((s) => s.name)
                                        .join(),
                                    amount: grossValue,
                                    retentionPercentage: retentionPct,
                                    items: parsedItems,
                                    periodStart: isoDay(periodStart!),
                                    periodEnd: isoDay(periodEnd!),
                                    status: 'Draft',
                                    submissionDate: formatDate(DateTime.now()),
                                    category: 'Progress Valuation',
                                    description: descCtrl.text.trim(),
                                  ),
                                );

                                if (!ctx.mounted) return;
                                if (ok) {
                                  Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                      SnackBar(
                                        backgroundColor: const Color(0xFF0E382F),
                                        content: Text(
                                          'Valuation claim "$clmNum" saved as draft.',
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(() {
                                    isSubmitting = false;
                                    formError = state.lastMutationError ??
                                        'Could not create valuation claim.';
                                  });
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Create Valuation Claim',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
