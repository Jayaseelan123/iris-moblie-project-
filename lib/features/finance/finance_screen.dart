import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/models/overview_records.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/overview_widgets.dart';
import '../claims/claims_screen.dart';

/// Module 5 — Finance Module
/// Accounts Receivable & Client Invoices:
/// - Super-header: Accounts Receivable
/// - Header: Client Invoices
/// - Subtitle: Manage billing valuations, monitor payment collections, and track AR aging schedules.
/// - Action: [+ New Client Invoice]
/// - 4 Key Performance Indicators:
///     1. Total Invoiced (₹0.00, 0 total invoices)
///     2. Outstanding Balance (₹0.00, Awaiting settlement)
///     3. Total Collected (₹0.00, Reconciled receipts)
///     4. Overdue Invoices (0, Requires follow-up)
/// - Status Filters: all, draft, sent, paid, partially paid, overdue
/// - Search bar: "Search by invoice # or client..."
/// - Empty state:
///     📄
///     No client invoices found
///     Create your first invoice to start billing.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedStatusFilter = 'all';
  String _searchQuery = '';
  String _selectedBillFilter = 'all';
  String _billSearchQuery = '';
  String _floatSearchQuery = '';
  String _selectedFloatType = 'all';
  String _selectedFloatStatus = 'all';
  String? _selectedFloatProjectId;
  String? _selectedFloatSiteId;
  String _paymentSearchQuery = '';
  String _selectedPaymentTarget = 'All';
  String _selectedPaymentStatus = 'All';

  final List<String> _filters = [
    'all',
    'draft',
    'sent',
    'paid',
    'partially paid',
    'overdue',
  ];

  final List<String> _billFilters = [
    'all',
    'received',
    'under review',
    'approved',
    'partially paid',
    'paid',
    'rejected',
  ];

  final List<String> _floatTypeFilters = [
    'all',
    'expense',
    'replenishment',
    'reconciliation',
  ];

  final List<String> _floatStatusFilters = [
    'all',
    'approved',
    'pending',
    'reconciled',
    'voided',
  ];

  final List<String> _paymentTargetFilters = [
    'All',
    'Supplier Bills',
    'Invoices',
    'Claims',
    'Payroll',
  ];

  final List<String> _paymentStatusFilters = [
    'All',
    'Completed',
    'Pending',
    'Failed',
    'Reversed',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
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

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 5),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'finances'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Financial Data',
            onPressed: () => state.fetchLiveData(force: true),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded),
            tooltip: switch (_tabController.index) {
              1 => 'Record Supplier Bill',
              2 => 'Record Float Entry',
              3 => 'Record Payment',
              _ => 'New Client Invoice',
            },
            onPressed: () => switch (_tabController.index) {
              1 => _showRecordSupplierBillModal(context, state),
              2 => _showRecordFloatEntryModal(context, state),
              3 => _showRecordPaymentModal(context, state),
              _ => _showCreateInvoiceModal(context, state),
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: const Color(0xFF075B43),
          indicatorWeight: 3,
          labelColor: const Color(0xFF075B43),
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'Client Invoices (AR)'),
            Tab(text: 'Supplier Bills (AP)'),
            Tab(text: 'Cash Float'),
            Tab(text: 'Payments'),
            Tab(text: 'Subcontracts'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Accounts Receivable / Client Invoices (Primary specification)
          _buildClientInvoicesTab(context, state),
          // Tab 2: Accounts Payable / Supplier Bills
          _buildSupplierBillsTab(context, state),
          // Tab 3: Site Finance & Cash Float
          _buildCashFloatTab(context, state),
          // Tab 4: Treasury & Settlements / Payments
          _buildPaymentsTab(context, state),
          // Tab 5: Commercial Subcontract Management (Claims & Invoices)
          const ClaimsScreen(embedded: true),
        ],
      ),
      floatingActionButton: _tabController.index == 4
          ? null
          : FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: const Color(0xFF075B43),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          switch (_tabController.index) {
            1 => 'Record Supplier Bill',
            2 => 'Record Float Entry',
            3 => 'Record Payment',
            _ => 'New Client Invoice',
          },
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () => switch (_tabController.index) {
          1 => _showRecordSupplierBillModal(context, state),
          2 => _showRecordFloatEntryModal(context, state),
          3 => _showRecordPaymentModal(context, state),
          _ => _showCreateInvoiceModal(context, state),
        },
      ),
    );
  }

  // ==========================================
  // TAB 1: ACCOUNTS RECEIVABLE / CLIENT INVOICES
  // ==========================================
  Widget _buildClientInvoicesTab(BuildContext context, AppState state) {
    final invoices = state.clientInvoices;

    final filteredInvoices = invoices.where((inv) {
      final matchesSearch = inv.invoiceNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inv.clientName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          inv.projectName.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedStatusFilter != 'all') {
        return inv.status.toLowerCase() == _selectedStatusFilter.toLowerCase();
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => state.fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(sources: {DataSource.invoices, DataSource.projects}),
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
                      'Accounts Receivable',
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
                    'Client Invoices',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Manage billing valuations, monitor payment collections, and track AR aging schedules.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075B43),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'New Client Invoice',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () => _showCreateInvoiceModal(context, state),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. 4 Key Performance Indicators (KPI Cards)
            Row(
              children: [
                _buildKpiCard(
                  title: 'Total Invoiced',
                  value: _money(state, DataSource.invoices, state.totalInvoiced),
                  subtext: '${state.display(DataSource.invoices, state.receivables.invoiceCount)} total invoices',
                  color: const Color(0xFF1D5CE5),
                  bgTint: const Color(0xFFEFF6FF),
                  icon: Icons.receipt_long_rounded,
                  filter: 'all',
                ),
                const SizedBox(width: 8),
                _buildKpiCard(
                  title: 'Outstanding Balance',
                  value: _money(state, DataSource.invoices, state.totalOutstandingBalance),
                  subtext: 'Awaiting settlement',
                  color: const Color(0xFFD97706),
                  bgTint: const Color(0xFFFEF3C7),
                  icon: Icons.pending_actions_rounded,
                  filter: 'all',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildKpiCard(
                  title: 'Total Collected',
                  value: _money(state, DataSource.invoices, state.totalCollected),
                  subtext: 'Reconciled receipts',
                  color: const Color(0xFF059669),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.check_circle_outline_rounded,
                  filter: 'paid',
                ),
                const SizedBox(width: 8),
                _buildKpiCard(
                  title: 'Overdue Invoices',
                  value: state.display(DataSource.invoices, state.overdueInvoicesCount),
                  subtext: 'Requires follow-up',
                  color: const Color(0xFFDC2626),
                  bgTint: const Color(0xFFFEE2E2),
                  icon: Icons.warning_amber_rounded,
                  filter: 'overdue',
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3. Search and Status Filters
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
                  TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search by invoice # or client...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((filter) => _buildFilterChip(filter)).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. Invoices List or Empty State
            if (filteredInvoices.isEmpty)
              _buildEmptyState(context, state)
            else
              ...filteredInvoices.map((inv) => _buildInvoiceCard(context, state, inv)),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _money(AppState state, DataSource source, double value) =>
      state.has(source) ? formatInr(value) : '—';

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtext,
    required Color color,
    required Color bgTint,
    required IconData icon,
    required String filter,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedStatusFilter = filter),
        borderRadius: BorderRadius.circular(16),
        child: Container(
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: bgTint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: color,
                letterSpacing: -0.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtext,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildFilterChip(String filter) {
    final isSelected = _selectedStatusFilter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          filter,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
        selected: isSelected,
        selectedColor: const Color(0xFF075B43),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: isSelected ? const Color(0xFF075B43) : AppColors.border),
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedStatusFilter = filter);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppState state) {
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
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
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
          ),
          const SizedBox(height: 4),
          const Text(
            'No client invoices found. Create your first invoice to start billing.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF075B43),
              side: const BorderSide(color: Color(0xFF075B43)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create Invoice', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            onPressed: () => _showCreateInvoiceModal(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(BuildContext context, AppState state, ClientInvoice inv) {
    Color statusColor;
    Color statusBg;

    switch (inv.status.toLowerCase()) {
      case 'paid':
        statusColor = const Color(0xFF059669);
        statusBg = const Color(0xFFECFDF5);
        break;
      case 'sent':
        statusColor = const Color(0xFF1D5CE5);
        statusBg = const Color(0xFFEFF6FF);
        break;
      case 'overdue':
        statusColor = const Color(0xFFDC2626);
        statusBg = const Color(0xFFFEE2E2);
        break;
      case 'partially paid':
        statusColor = const Color(0xFFD97706);
        statusBg = const Color(0xFFFEF3C7);
        break;
      case 'draft':
      default:
        statusColor = const Color(0xFF6B7280);
        statusBg = const Color(0xFFF3F4F6);
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              Expanded(
                child: Text(
                  inv.invoiceNumber,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'monospace'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  inv.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            inv.clientName,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'Zone: ${inv.projectName}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Invoice Amount', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                    Text(
                      '₹${inv.amount.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Due Date', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  Text(
                    inv.dueDate,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
          if (inv.status.toLowerCase() != 'paid') ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => reportSave(
                    context,
                    state.updateClientInvoiceStatus(inv.id, 'paid'),
                    'Invoice ${inv.invoiceNumber} marked as Paid',
                  ),
                  child: const Text('Mark as Paid', style: TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // CREATE INVOICE MODAL
  // ==========================================
  void _showCreateInvoiceModal(BuildContext context, AppState state) {
    final invNumCtrl = TextEditingController(
      text: 'INV-2026-${(state.clientInvoices.length + 1).toString().padLeft(3, '0')}',
    );
    final clientCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? selectedProject = state.projects.isNotEmpty ? state.projects.first.id : null;
    String status = 'draft';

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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'New Client Invoice',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: invNumCtrl,
                      decoration: InputDecoration(
                        labelText: 'Invoice Number',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: clientCtrl,
                      decoration: InputDecoration(
                        labelText: 'Client Name *',
                        hintText: 'e.g. Client Organization Ltd.',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedProject,
                      decoration: InputDecoration(
                        labelText: 'Associated Zone',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: state.projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) => setModalState(() => selectedProject = v ?? selectedProject),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Invoice Amount (₹) *',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: status,
                      decoration: InputDecoration(
                        labelText: 'Status',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      // 'partially paid' needs a paid amount this form does not ask for.
                      items: ['draft', 'sent', 'paid', 'overdue']
                          .map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase(), overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setModalState(() => status = v ?? 'draft'),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Notes / Valuation Milestone',
                        hintText: 'e.g. 50% Slab Completion Milestone Billing',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (clientCtrl.text.trim().isEmpty || amountCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter client name and amount.')),
                            );
                            return;
                          }

                          final amount = parseAmount(amountCtrl.text);
                          if (amount == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Enter a valid amount greater than zero.')),
                            );
                            return;
                          }

                          final nowIso = DateTime.now().toIso8601String().substring(0, 10);
                          final dueIso = DateTime.now().add(const Duration(days: 30)).toIso8601String().substring(0, 10);
                          final newUuid = ApiService().generateUuidV4();

                          final write = state.addClientInvoice(
                            ClientInvoice(
                              id: newUuid,
                              invoiceNumber: invNumCtrl.text.trim(),
                              clientName: clientCtrl.text.trim(),
                              projectId: selectedProject ?? '',
                              projectName: state.projects.where((p) => p.id == selectedProject).map((p) => p.name).join(),
                              amount: amount,
                              amountPaid: status == 'paid' ? amount : 0.0,
                              status: status,
                              issueDate: nowIso,
                              dueDate: dueIso,
                              notes: notesCtrl.text.trim(),
                            ),
                          );

                          Navigator.pop(ctx);
                          reportSave(this.context, write, 'Client Invoice ${invNumCtrl.text.trim()} saved');
                        },
                        child: const Text(
                          'Create Invoice',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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

  // ==========================================
  // TAB 2: ACCOUNTS PAYABLE / SUPPLIER BILLS
  // ==========================================
  Widget _buildSupplierBillsTab(BuildContext context, AppState state) {
    final bills = state.supplierBills;

    final totalBilled = bills.fold<double>(0.0, (s, b) => s + b.totalAmount);
    final outstandingPayable = bills
        .where((b) => b.normalizedStatus != 'rejected')
        .fold<double>(0.0, (s, b) => s + b.outstandingAmount);
    final approvedForPayment = bills
        .where((b) => b.normalizedStatus == 'approved')
        .fold<double>(0.0, (s, b) => s + b.outstandingAmount);
    final totalDisbursed = bills.fold<double>(0.0, (s, b) => s + b.paidAmount);

    final query = _billSearchQuery.trim().toLowerCase();
    final filteredBills = bills.where((b) {
      final matchesSearch = query.isEmpty ||
          b.billNumber.toLowerCase().contains(query) ||
          b.referenceNumber.toLowerCase().contains(query) ||
          b.vendorName.toLowerCase().contains(query) ||
          b.projectName.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedBillFilter != 'all') {
        return b.normalizedStatus == _selectedBillFilter;
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => state.fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(
              sources: {DataSource.supplierBills, DataSource.vendors},
            ),
            // 1. Header Banner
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
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Accounts Payable',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFB45309),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Supplier Bills',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Process vendor invoices, verify goods receipts matching, and authorize disbursement settlements.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075B43),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Record Supplier Bill',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () => _showRecordSupplierBillModal(context, state),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. 4 Key Performance Indicators
            Row(
              children: [
                _buildBillKpiCard(
                  title: 'Total AP Billed',
                  value: _money(state, DataSource.supplierBills, totalBilled),
                  subtext: '${state.display(DataSource.supplierBills, bills.length)} total bills',
                  color: const Color(0xFF1D5CE5),
                  bgTint: const Color(0xFFEFF6FF),
                  icon: Icons.receipt_long_rounded,
                  filter: 'all',
                ),
                const SizedBox(width: 8),
                _buildBillKpiCard(
                  title: 'Outstanding Payable',
                  value: _money(state, DataSource.supplierBills, outstandingPayable),
                  subtext: 'Pending disbursement',
                  color: const Color(0xFFD97706),
                  bgTint: const Color(0xFFFEF3C7),
                  icon: Icons.pending_actions_rounded,
                  filter: 'received',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildBillKpiCard(
                  title: 'Approved For Payment',
                  value: _money(state, DataSource.supplierBills, approvedForPayment),
                  subtext: 'Ready for settlement',
                  color: const Color(0xFF075B43),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.verified_outlined,
                  filter: 'approved',
                ),
                const SizedBox(width: 8),
                _buildBillKpiCard(
                  title: 'Total Disbursed',
                  value: _money(state, DataSource.supplierBills, totalDisbursed),
                  subtext: 'Settled with vendors',
                  color: const Color(0xFF059669),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.check_circle_outline_rounded,
                  filter: 'paid',
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3. Search and Status Filters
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
                  TextField(
                    onChanged: (val) => setState(() => _billSearchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search by bill # or reference...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _billFilters.map(_buildBillFilterChip).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. Bills List or Empty State
            if (filteredBills.isEmpty)
              _buildSupplierBillsEmptyState(context, state)
            else
              ...filteredBills.map((b) => _buildSupplierBillCard(b)),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildBillKpiCard({
    required String title,
    required String value,
    required String subtext,
    required Color color,
    required Color bgTint,
    required IconData icon,
    required String filter,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedBillFilter = filter),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtext,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBillFilterChip(String filter) {
    final isSelected = _selectedBillFilter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          filter,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
        selected: isSelected,
        selectedColor: const Color(0xFF075B43),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: isSelected ? const Color(0xFF075B43) : AppColors.border),
        ),
        onSelected: (val) {
          if (val) setState(() => _selectedBillFilter = filter);
        },
      ),
    );
  }

  Widget _buildSupplierBillsEmptyState(BuildContext context, AppState state) {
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
          const Text('📋', style: TextStyle(fontSize: 38)),
          const SizedBox(height: 12),
          const Text(
            'No supplier bills found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Record your first supplier bill to track accounts payable.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF075B43),
              side: const BorderSide(color: Color(0xFF075B43)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Record Supplier Bill',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            onPressed: () => _showRecordSupplierBillModal(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildSupplierBillCard(SupplierBill bill) {
    final statusColor = switch (bill.normalizedStatus) {
      'paid' => const Color(0xFF059669),
      'approved' => const Color(0xFF075B43),
      'partially paid' => const Color(0xFF1D5CE5),
      'under review' => const Color(0xFFD97706),
      'rejected' => const Color(0xFFDC2626),
      _ => AppColors.textSecondary,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
              Expanded(
                child: Text(
                  bill.billNumber.isNotEmpty
                      ? bill.billNumber
                      : (bill.referenceNumber.isNotEmpty
                          ? bill.referenceNumber
                          : 'Supplier Bill'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  bill.normalizedStatus.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          if (bill.vendorName.isNotEmpty || bill.projectName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (bill.vendorName.isNotEmpty) bill.vendorName,
                if (bill.projectName.isNotEmpty) bill.projectName,
              ].join(' • '),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
          if (bill.referenceNumber.isNotEmpty && bill.billNumber.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Ref: ${bill.referenceNumber}',
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatInr(bill.totalAmount),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                bill.paidAmount > 0
                    ? 'Paid: ${formatInr(bill.paidAmount)} • Due: ${formatInr(bill.outstandingAmount)}'
                    : 'Outstanding: ${formatInr(bill.outstandingAmount)}',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRecordSupplierBillModal(BuildContext context, AppState state) {
    final billNumCtrl = TextEditingController(
      text: 'BILL-2026-${(state.supplierBills.length + 1).toString().padLeft(3, '0')}',
    );
    final refCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? selectedVendor = state.vendors.isNotEmpty ? state.vendors.first.id : null;
    String? selectedProject = state.projects.isNotEmpty ? state.projects.first.id : null;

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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Record Supplier Bill',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (state.vendors.isNotEmpty)
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedVendor,
                        decoration: InputDecoration(
                          labelText: 'Vendor *',
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        items: state.vendors
                            .map((v) => DropdownMenuItem(value: v.id, child: Text(v.name, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedVendor = v),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warningBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'No vendors loaded yet. Add a vendor in Procurement first.',
                          style: TextStyle(fontSize: 12, color: AppColors.warning),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: billNumCtrl,
                      decoration: InputDecoration(
                        labelText: 'Bill Number',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: refCtrl,
                      decoration: InputDecoration(
                        labelText: 'Vendor Reference / Invoice #',
                        hintText: 'e.g. SUP-INV-8842',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (state.projects.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedProject,
                        decoration: InputDecoration(
                          labelText: 'Associated Zone',
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        items: state.projects
                            .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedProject = v),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Bill Amount (₹) *',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Notes / GRN Reference',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (selectedVendor == null || selectedVendor!.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please select a vendor.')),
                            );
                            return;
                          }
                          final amount = parseAmount(amountCtrl.text);
                          if (amount == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Enter a valid amount greater than zero.')),
                            );
                            return;
                          }
                          final vendorName = state.vendors
                              .where((v) => v.id == selectedVendor)
                              .map((v) => v.name)
                              .join();
                          final projectName = state.projects
                              .where((p) => p.id == selectedProject)
                              .map((p) => p.name)
                              .join();

                          final write = state.addSupplierBill(
                            SupplierBill(
                              id: ApiService().generateUuidV4(),
                              billNumber: billNumCtrl.text.trim(),
                              referenceNumber: refCtrl.text.trim(),
                              vendorId: selectedVendor!,
                              vendorName: vendorName,
                              projectId: selectedProject ?? '',
                              projectName: projectName,
                              totalAmount: amount,
                              status: 'received',
                              billDate: DateTime.now(),
                              dueDate: DateTime.now().add(const Duration(days: 30)),
                              notes: notesCtrl.text.trim(),
                            ),
                          );
                          Navigator.pop(ctx);
                          reportSave(this.context, write, 'Supplier Bill ${billNumCtrl.text.trim()} recorded');
                        },
                        child: const Text(
                          'Record Supplier Bill',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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

  // ==========================================
  // TAB 3: SITE FINANCE & CASH FLOAT
  // ==========================================
  Widget _buildCashFloatTab(BuildContext context, AppState state) {
    final allEntries = state.pettyCash;
    final ProjectScoped = _selectedFloatProjectId == null
        ? allEntries
        : allEntries.where((e) => e.projectId == _selectedFloatProjectId).toList();
    final siteScoped = _selectedFloatSiteId == null
        ? ProjectScoped
        : ProjectScoped.where((e) => e.siteId == _selectedFloatSiteId).toList();

    final summary = metrics.CashFloatSummary.fromEntries(siteScoped);

    final query = _floatSearchQuery.trim().toLowerCase();
    final filtered = siteScoped.where((e) {
      final matchesSearch = query.isEmpty ||
          e.title.toLowerCase().contains(query) ||
          e.referenceNumber.toLowerCase().contains(query) ||
          e.projectName.toLowerCase().contains(query) ||
          e.siteName.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedFloatType != 'all' && e.normalizedType != _selectedFloatType) {
        return false;
      }
      if (_selectedFloatStatus != 'all' &&
          e.normalizedStatus != _selectedFloatStatus) {
        return false;
      }
      return true;
    }).toList();

    final availableSites = _selectedFloatProjectId == null
        ? state.sites
        : state.sites.where((s) => s.projectId == _selectedFloatProjectId).toList();

    return RefreshIndicator(
      onRefresh: () => state.fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(
              sources: {DataSource.pettyCash, DataSource.projects, DataSource.sites},
            ),
            // 1. Header Banner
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
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Petty Cash & Float Register',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF075B43),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Site Finance & Cash Float',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Track site float disbursements, direct field expenses, replenishments, and audit reconciliations in real-time.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075B43),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Record Float Entry',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () => _showRecordFloatEntryModal(context, state),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. 4 Financial Summary Cards
            Row(
              children: [
                _buildFloatKpiCard(
                  title: 'Estimated Net Float',
                  value: _money(state, DataSource.pettyCash, summary.netFloat),
                  subtext: 'Available site float balance',
                  color: const Color(0xFF075B43),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: () => setState(() {
                    _selectedFloatType = 'all';
                    _selectedFloatStatus = 'approved';
                  }),
                ),
                const SizedBox(width: 8),
                _buildFloatKpiCard(
                  title: 'Total Replenished',
                  value: _money(state, DataSource.pettyCash, summary.approvedReplenishments),
                  subtext: 'Approved replenishments',
                  color: const Color(0xFF059669),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.arrow_downward_rounded,
                  onTap: () => setState(() => _selectedFloatType = 'replenishment'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildFloatKpiCard(
                  title: 'Total Field Expenses',
                  value: _money(state, DataSource.pettyCash, summary.approvedExpenses),
                  subtext: 'Approved field expenses',
                  color: const Color(0xFFD97706),
                  bgTint: const Color(0xFFFEF3C7),
                  icon: Icons.arrow_upward_rounded,
                  onTap: () => setState(() => _selectedFloatType = 'expense'),
                ),
                const SizedBox(width: 8),
                _buildFloatKpiCard(
                  title: 'Ledger Records',
                  value: state.display(DataSource.pettyCash, summary.totalRecords),
                  subtext: 'Registered movements',
                  color: const Color(0xFF1D5CE5),
                  bgTint: const Color(0xFFEFF6FF),
                  icon: Icons.list_alt_rounded,
                  onTap: () => setState(() {
                    _selectedFloatType = 'all';
                    _selectedFloatStatus = 'all';
                  }),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3. Search, Project/Site, Type & Status Filters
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
                  TextField(
                    onChanged: (val) => setState(() => _floatSearchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search by title or reference #...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: _selectedFloatProjectId,
                          decoration: InputDecoration(
                            labelText: 'Zone',
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Zones', style: TextStyle(fontSize: 12)),
                            ),
                            ...state.projects.map(
                              (p) => DropdownMenuItem<String?>(
                                value: p.id,
                                child: Text(p.name, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (val) => setState(() {
                            _selectedFloatProjectId = val;
                            _selectedFloatSiteId = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          isExpanded: true,
                          initialValue: _selectedFloatSiteId,
                          decoration: InputDecoration(
                            labelText: 'Site',
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Sites', style: TextStyle(fontSize: 12)),
                            ),
                            ...availableSites.map(
                              (s) => DropdownMenuItem<String?>(
                                value: s.id,
                                child: Text(s.name, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (val) => setState(() => _selectedFloatSiteId = val),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _floatTypeFilters.map((type) {
                        final selected = _selectedFloatType == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              type,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                color: selected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF075B43),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? const Color(0xFF075B43) : AppColors.border),
                            ),
                            onSelected: (v) {
                              if (v) setState(() => _selectedFloatType = type);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _floatStatusFilters.map((st) {
                        final selected = _selectedFloatStatus == st;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              st,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                color: selected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF1D5CE5),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? const Color(0xFF1D5CE5) : AppColors.border),
                            ),
                            onSelected: (v) {
                              if (v) setState(() => _selectedFloatStatus = st);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. Ledger Records List or Empty State
            if (filtered.isEmpty)
              _buildCashFloatEmptyState(context, state)
            else
              ...filtered.map((entry) => _buildCashFloatCard(context, entry)),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatKpiCard({
    required String title,
    required String value,
    required String subtext,
    required Color color,
    required Color bgTint,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: -0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: color),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: -0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtext,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashFloatEmptyState(BuildContext context, AppState state) {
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
          const Icon(Icons.account_balance_wallet_outlined, size: 42, color: AppColors.textMuted),
          const SizedBox(height: 12),
          const Text(
            'No float ledger records found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Record a petty cash disbursement, replenishment, or reconciliation entry.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF075B43),
              side: const BorderSide(color: Color(0xFF075B43)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Record Float Entry',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            onPressed: () => _showRecordFloatEntryModal(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildCashFloatCard(BuildContext context, PettyCashEntry entry) {
    final typeColor = switch (entry.normalizedType) {
      'replenishment' => const Color(0xFF059669),
      'reconciliation' => const Color(0xFF1D5CE5),
      _ => const Color(0xFFD97706),
    };
    final statusColor = switch (entry.normalizedStatus) {
      'approved' => const Color(0xFF059669),
      'reconciled' => const Color(0xFF075B43),
      'voided' => const Color(0xFFDC2626),
      _ => const Color(0xFFD97706),
    };

    return InkWell(
      onTap: () => _showFloatEntryDetails(context, entry),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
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
                Expanded(
                  child: Text(
                    entry.title.isNotEmpty ? entry.title : titleCaseStatus(entry.normalizedType),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    entry.normalizedStatus.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (entry.projectName.isNotEmpty) entry.projectName,
                if (entry.siteName.isNotEmpty) entry.siteName,
                if (entry.transactionDate != null) formatDate(entry.transactionDate, ''),
              ].where((s) => s.isNotEmpty).join(' • '),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    entry.normalizedType.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: typeColor,
                    ),
                  ),
                ),
                Row(
                  children: [
                    if (entry.receiptUrl.isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: Icon(Icons.attach_file_rounded, size: 15, color: AppColors.primary),
                      ),
                    Text(
                      formatInr(entry.amount),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: entry.normalizedStatus == 'voided'
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        decoration: entry.normalizedStatus == 'voided'
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showFloatEntryDetails(BuildContext context, PettyCashEntry entry) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    entry.title.isNotEmpty ? entry.title : 'Float Ledger Entry',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            _detailLine('Type', titleCaseStatus(entry.normalizedType)),
            _detailLine('Status', titleCaseStatus(entry.normalizedStatus)),
            _detailLine('Amount', formatInr(entry.amount)),
            if (entry.projectName.isNotEmpty) _detailLine('Zone', entry.projectName),
            if (entry.siteName.isNotEmpty) _detailLine('Site', entry.siteName),
            if (entry.paymentMethod.isNotEmpty) _detailLine('Payment Method', titleCaseStatus(entry.paymentMethod)),
            if (entry.referenceNumber.isNotEmpty) _detailLine('Reference #', entry.referenceNumber),
            if (entry.transactionDate != null) _detailLine('Date', formatDate(entry.transactionDate, '')),
            if (entry.description.isNotEmpty) _detailLine('Remarks', entry.description),
            if (entry.createdBy.isNotEmpty) _detailLine('Created By', entry.createdBy),
            if (entry.approvedBy.isNotEmpty) _detailLine('Approved By', entry.approvedBy),
            if (entry.reconciledBy.isNotEmpty) _detailLine('Reconciled By', entry.reconciledBy),
            if (entry.voidReason.isNotEmpty) _detailLine('Void Reason', entry.voidReason),
            if (entry.receiptUrl.isNotEmpty) _detailLine('Receipt', entry.receiptUrl),
          ],
        ),
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          ),
        ],
      ),
    );
  }

  void _showRecordFloatEntryModal(BuildContext context, AppState state) {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final receiptCtrl = TextEditingController();
    String? selectedProject = state.projects.isNotEmpty ? state.projects.first.id : null;
    List<SiteItem> projectSites = selectedProject == null
        ? const []
        : state.sites.where((s) => s.projectId == selectedProject).toList();
    String? selectedSite = projectSites.isNotEmpty ? projectSites.first.id : null;
    String entryType = 'expense';
    String paymentMethod = 'cash';
    DateTime transactionDate = DateTime.now();
    bool isSubmitting = false;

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
            projectSites = selectedProject == null
                ? const []
                : state.sites.where((s) => s.projectId == selectedProject).toList();
            if (selectedSite != null && !projectSites.any((s) => s.id == selectedSite)) {
              selectedSite = projectSites.isNotEmpty ? projectSites.first.id : null;
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Record Float Entry',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedProject,
                      decoration: InputDecoration(
                        labelText: 'Zone *',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: state.projects
                          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setModalState(() {
                        selectedProject = v;
                        final nextSites = state.sites.where((s) => s.projectId == v).toList();
                        selectedSite = nextSites.isNotEmpty ? nextSites.first.id : null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedSite,
                      decoration: InputDecoration(
                        labelText: 'Site *',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: projectSites
                          .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setModalState(() => selectedSite = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: entryType,
                      decoration: InputDecoration(
                        labelText: 'Entry Type *',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'expense', child: Text('Expense Disbursement')),
                        DropdownMenuItem(value: 'replenishment', child: Text('Replenishment')),
                        DropdownMenuItem(value: 'reconciliation', child: Text('Reconciliation')),
                      ],
                      onChanged: (v) => setModalState(() => entryType = v ?? 'expense'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Title / Details *',
                        hintText: 'e.g. Site Diesel & Consumables',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount (₹) *',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: transactionDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (picked != null) {
                                setModalState(() => transactionDate = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Transaction Date *',
                                filled: true,
                                fillColor: AppColors.surfaceElevated,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                              child: Text(formatDate(transactionDate, '')),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: paymentMethod,
                            decoration: InputDecoration(
                              labelText: 'Payment Method *',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'cash', child: Text('Cash')),
                              DropdownMenuItem(value: 'upi', child: Text('UPI')),
                              DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer')),
                              DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                              DropdownMenuItem(value: 'card', child: Text('Card')),
                            ],
                            onChanged: (v) => setModalState(() => paymentMethod = v ?? 'cash'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      decoration: InputDecoration(
                        labelText: entryType == 'reconciliation'
                            ? 'Description / Audit Reason *'
                            : 'Description / Remarks',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: refCtrl,
                      decoration: InputDecoration(
                        labelText: 'Reference Number (optional)',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: receiptCtrl,
                      decoration: InputDecoration(
                        labelText: 'Receipt Attachment URL (optional)',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (selectedProject == null || selectedSite == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Zone and Site are mandatory.')),
                                  );
                                  return;
                                }
                                if (titleCtrl.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Enter a title or details.')),
                                  );
                                  return;
                                }
                                if (entryType == 'reconciliation' && descCtrl.text.trim().isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Reconciliation entries require an auditable reason.')),
                                  );
                                  return;
                                }
                                final amount = parseAmount(amountCtrl.text);
                                if (amount == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Amount must be greater than zero.')),
                                  );
                                  return;
                                }
                                if (entryType == 'expense' &&
                                    state.has(DataSource.pettyCash) &&
                                    amount > state.cashFloatSummary.netFloat) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Expense exceeds available approved site float balance.'),
                                    ),
                                  );
                                  return;
                                }

                                setModalState(() => isSubmitting = true);
                                final projectName = state.projects
                                    .where((p) => p.id == selectedProject)
                                    .map((p) => p.name)
                                    .join();
                                final siteName = state.sites
                                    .where((s) => s.id == selectedSite)
                                    .map((s) => s.name)
                                    .join();

                                final write = state.addPettyCashEntry(
                                  PettyCashEntry(
                                    id: ApiService().generateUuidV4(),
                                    projectId: selectedProject!,
                                    siteId: selectedSite!,
                                    projectName: projectName,
                                    siteName: siteName,
                                    entryType: entryType,
                                    title: titleCtrl.text.trim(),
                                    amount: amount,
                                    transactionDate: transactionDate,
                                    paymentMethod: paymentMethod,
                                    description: descCtrl.text.trim(),
                                    referenceNumber: refCtrl.text.trim(),
                                    receiptUrl: receiptCtrl.text.trim(),
                                    status: 'pending',
                                  ),
                                );
                                Navigator.pop(ctx);
                                reportSave(this.context, write, 'Float entry "${titleCtrl.text.trim()}" recorded');
                              },
                        child: const Text(
                          'Record Float Entry',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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

  // ==========================================
  // TAB 4: TREASURY & SETTLEMENTS / PAYMENTS
  // ==========================================
  Widget _buildPaymentsTab(BuildContext context, AppState state) {
    final payments = state.payments;
    final summary = state.paymentLedgerSummary;

    final query = _paymentSearchQuery.trim().toLowerCase();
    final filtered = payments.where((p) {
      final matchesSearch = query.isEmpty ||
          p.paymentNumber.toLowerCase().contains(query) ||
          p.targetId.toLowerCase().contains(query) ||
          p.referenceNumber.toLowerCase().contains(query);
      if (!matchesSearch) return false;
      if (_selectedPaymentTarget != 'All' &&
          p.normalizedTarget != _selectedPaymentTarget) {
        return false;
      }
      if (_selectedPaymentStatus != 'All' &&
          p.normalizedStatus != _selectedPaymentStatus) {
        return false;
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => state.fetchLiveData(force: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const OverviewStatusBanner(sources: {DataSource.payments}),
            // 1. Header Banner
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
                      'Treasury & Settlements',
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
                    'Payments & Settlement Ledger',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Audit-compliant settlement tracking for accounts receivable collections, supplier bills, subcontractor progress claims, and payroll.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075B43),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Record Payment',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    onPressed: () => _showRecordPaymentModal(context, state),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. 4 KPI Cards
            Row(
              children: [
                _buildFloatKpiCard(
                  title: 'Client Inflow (Receipts)',
                  value: _money(state, DataSource.payments, summary.clientInflow),
                  subtext: 'Completed collections',
                  color: const Color(0xFF059669),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.south_west_rounded,
                  onTap: () => setState(() => _selectedPaymentTarget = 'Invoices'),
                ),
                const SizedBox(width: 8),
                _buildFloatKpiCard(
                  title: 'Outflow (Disbursements)',
                  value: _money(state, DataSource.payments, summary.outflowDisbursements),
                  subtext: 'Settled bills, claims & payroll',
                  color: const Color(0xFFD97706),
                  bgTint: const Color(0xFFFEF3C7),
                  icon: Icons.north_east_rounded,
                  onTap: () => setState(() => _selectedPaymentTarget = 'Supplier Bills'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildFloatKpiCard(
                  title: 'Net Cash Flow',
                  value: _money(state, DataSource.payments, summary.netCashFlow),
                  subtext: 'Receipts minus disbursements',
                  color: const Color(0xFF075B43),
                  bgTint: const Color(0xFFECFDF5),
                  icon: Icons.compare_arrows_rounded,
                  onTap: () => setState(() {
                    _selectedPaymentTarget = 'All';
                    _selectedPaymentStatus = 'Completed';
                  }),
                ),
                const SizedBox(width: 8),
                _buildFloatKpiCard(
                  title: 'Settled Items',
                  value: state.has(DataSource.payments)
                      ? '${summary.settledCount} / ${summary.totalCount}'
                      : '—',
                  subtext: 'Completed settlement rate',
                  color: const Color(0xFF1D5CE5),
                  bgTint: const Color(0xFFEFF6FF),
                  icon: Icons.verified_outlined,
                  onTap: () => setState(() {
                    _selectedPaymentTarget = 'All';
                    _selectedPaymentStatus = 'All';
                  }),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3. Search, Target & Status Filters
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
                  TextField(
                    onChanged: (val) => setState(() => _paymentSearchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search payment #, target ID, reference...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Target:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _paymentTargetFilters.map((t) {
                        final selected = _selectedPaymentTarget == t;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              t,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                color: selected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF075B43),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? const Color(0xFF075B43) : AppColors.border),
                            ),
                            onSelected: (v) {
                              if (v) setState(() => _selectedPaymentTarget = t);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Status:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _paymentStatusFilters.map((st) {
                        final selected = _selectedPaymentStatus == st;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              st,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                color: selected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF1D5CE5),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: selected ? const Color(0xFF1D5CE5) : AppColors.border),
                            ),
                            onSelected: (v) {
                              if (v) setState(() => _selectedPaymentStatus = st);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 4. Payments List or Empty State
            if (filtered.isEmpty)
              _buildPaymentsEmptyState(context, state)
            else
              ...filtered.map(_buildPaymentCard),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentsEmptyState(BuildContext context, AppState state) {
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
          const Text('💳', style: TextStyle(fontSize: 38)),
          const SizedBox(height: 12),
          const Text(
            'No payment records found',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Record a disbursement or collection to initialize the treasury ledger.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF075B43),
              side: const BorderSide(color: Color(0xFF075B43)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add, size: 16),
            label: const Text(
              'Record Payment',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
            onPressed: () => _showRecordPaymentModal(context, state),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(PaymentRecord payment) {
    final statusColor = switch (payment.normalizedStatus) {
      'Completed' => const Color(0xFF059669),
      'Failed' => const Color(0xFFDC2626),
      'Reversed' => const Color(0xFF6B7280),
      _ => const Color(0xFFD97706),
    };
    final flowColor = payment.isInflow ? const Color(0xFF059669) : const Color(0xFFD97706);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
              Expanded(
                child: Text(
                  payment.paymentNumber.isNotEmpty
                      ? payment.paymentNumber
                      : payment.normalizedTarget,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  payment.normalizedStatus.toUpperCase(),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              payment.normalizedTarget,
              if (payment.referenceNumber.isNotEmpty) 'Ref: ${payment.referenceNumber}',
              if (payment.paymentDate != null) formatDate(payment.paymentDate, ''),
            ].join(' • '),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                titleCaseStatus(payment.paymentMethod),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted),
              ),
              Text(
                '${payment.isInflow ? '+' : '-'}${formatInr(payment.amount)}',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: flowColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showRecordPaymentModal(BuildContext context, AppState state) {
    final amountCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final targetIdCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String targetType = 'supplier_bill';
    String paymentMethod = 'bank_transfer';
    DateTime paymentDate = DateTime.now();
    String? selectedTargetId;
    bool isSubmitting = false;

    List<DropdownMenuItem<String>> buildTargetItems(String type) {
      return switch (type) {
        'client_invoice' => state.clientInvoices
            .map((i) => DropdownMenuItem(value: i.id, child: Text('${i.invoiceNumber} (${i.clientName})', overflow: TextOverflow.ellipsis)))
            .toList(),
        'supplier_bill' => state.supplierBills
            .map((b) => DropdownMenuItem(value: b.id, child: Text('${b.billNumber.isEmpty ? b.id : b.billNumber} (${formatInr(b.outstandingAmount)})', overflow: TextOverflow.ellipsis)))
            .toList(),
        'subcontractor_claim' => state.claims
            .map((c) => DropdownMenuItem(value: c.id, child: Text('${c.title} (${formatInr(c.amount)})', overflow: TextOverflow.ellipsis)))
            .toList(),
        'wage_payable' => state.wagePayables
            .map((w) => DropdownMenuItem(value: w.id, child: Text('${w.workerOrTradeGroup} (${formatInr(w.amount)})', overflow: TextOverflow.ellipsis)))
            .toList(),
        _ => const [],
      };
    }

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
            final items = buildTargetItems(targetType);
            if (selectedTargetId != null && !items.any((i) => i.value == selectedTargetId)) {
              selectedTargetId = items.isNotEmpty ? items.first.value : null;
            }
            selectedTargetId ??= items.isNotEmpty ? items.first.value : null;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Record Payment',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: targetType,
                      decoration: InputDecoration(
                        labelText: 'Settlement Target *',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'supplier_bill', child: Text('Supplier Bills (Outflow)')),
                        DropdownMenuItem(value: 'client_invoice', child: Text('Client Invoices (Inflow)')),
                        DropdownMenuItem(value: 'subcontractor_claim', child: Text('Subcontractor Claims (Outflow)')),
                        DropdownMenuItem(value: 'wage_payable', child: Text('Payroll / Wage Payables (Outflow)')),
                      ],
                      onChanged: (v) => setModalState(() {
                        targetType = v ?? 'supplier_bill';
                        selectedTargetId = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    if (items.isNotEmpty)
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: selectedTargetId,
                        decoration: InputDecoration(
                          labelText: 'Target Record *',
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        items: items,
                        onChanged: (v) => setModalState(() => selectedTargetId = v),
                      )
                    else
                      TextField(
                        controller: targetIdCtrl,
                        decoration: InputDecoration(
                          labelText: 'Target Record ID *',
                          hintText: 'Enter target UUID',
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount (₹) *',
                        prefixText: '₹ ',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: paymentDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (picked != null) {
                                setModalState(() => paymentDate = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Payment Date *',
                                filled: true,
                                fillColor: AppColors.surfaceElevated,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                              child: Text(formatDate(paymentDate, '')),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: paymentMethod,
                            decoration: InputDecoration(
                              labelText: 'Method *',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer / NEFT')),
                              DropdownMenuItem(value: 'upi', child: Text('UPI')),
                              DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                              DropdownMenuItem(value: 'cash', child: Text('Cash')),
                            ],
                            onChanged: (v) => setModalState(() => paymentMethod = v ?? 'bank_transfer'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: refCtrl,
                      decoration: InputDecoration(
                        labelText: 'UTR / Reference Number',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Notes / Settlement Remarks',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () {
                                final resolvedTargetId = items.isNotEmpty
                                    ? (selectedTargetId ?? '')
                                    : targetIdCtrl.text.trim();
                                if (resolvedTargetId.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Select or enter a target record.')),
                                  );
                                  return;
                                }
                                final amount = parseAmount(amountCtrl.text);
                                if (amount == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Enter a payment amount greater than zero.')),
                                  );
                                  return;
                                }
                                setModalState(() => isSubmitting = true);
                                final write = state.addPaymentRecord(
                                  PaymentRecord(
                                    id: ApiService().generateUuidV4(),
                                    targetType: targetType,
                                    targetId: resolvedTargetId,
                                    referenceNumber: refCtrl.text.trim(),
                                    amount: amount,
                                    paymentMethod: paymentMethod,
                                    status: 'completed',
                                    paymentDate: paymentDate,
                                    notes: notesCtrl.text.trim(),
                                  ),
                                );
                                Navigator.pop(ctx);
                                reportSave(this.context, write, 'Payment recorded');
                              },
                        child: const Text(
                          'Record Payment',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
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
