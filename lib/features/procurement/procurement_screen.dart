import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/api_form_fields.dart';
import '../../shared/components/overview_widgets.dart';

/// Module 6 — Procurement Module
/// Commercial & Supply Chain — Procurement & Purchase Orders:
/// - Super-header: Commercial & Supply Chain
/// - Header: Procurement & Purchase Orders
/// - Subtitle: Manage approved suppliers, purchase order commitments, and goods fulfillment for Infrys Build.
/// - Actions: [+ Register Vendor] and [+ Create Purchase Order]
/// - Tabs:
///     📋 Purchase Orders (0)
///     🏢 Approved Vendors & Suppliers (0)
/// - Filters:
///     Status: All Statuses
///     Project: All Projects
/// - Empty state:
///     No purchase orders found.
///     Create a purchase order to associate supplier commitments with your construction sites.
class ProcurementScreen extends StatefulWidget {
  const ProcurementScreen({super.key});

  @override
  State<ProcurementScreen> createState() => _ProcurementScreenState();
}

class _ProcurementScreenState extends State<ProcurementScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedStatus = 'All Statuses';
  String _selectedProject = 'All Zones';
  String _searchQuery = '';

  final List<String> _statuses = [
    'All Statuses',
    'Draft',
    'Submitted',
    'Approved',
    'Rejected',
    'Cancelled',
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
    final procurementsCount = state.procurements.length;
    final vendorsCount = state.vendors.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 6),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'procurement'),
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
          if (state.hasPermission(AppPermission.procurementPoCreate))
            IconButton(
              icon: const Icon(Icons.add_shopping_cart_rounded),
              tooltip: 'Create Purchase Order',
              onPressed: () => _showCreatePOModal(context, state),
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
              const OverviewStatusBanner(sources: {DataSource.purchaseOrders, DataSource.vendors, DataSource.projects}),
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
                        'Commercial & Supply Chain',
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
                      'Procurement & Purchase Orders',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Manage approved suppliers, purchase order commitments, and goods fulfillment.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (state.hasPermission(AppPermission.procurementVendorManage))
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0E382F),
                              side: const BorderSide(color: Color(0xFF0E382F)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            icon: const Icon(Icons.business_outlined, size: 16),
                            label: const Text(
                              '+ Register Vendor',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: () => _showRegisterVendorModal(context, state),
                          ),
                        if (state.hasPermission(AppPermission.procurementPoCreate))
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0E382F),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text(
                              '+ Create Purchase Order',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: () => _showCreatePOModal(context, state),
                          ),
                      ],
                    ),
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
                  indicatorColor: const Color(0xFF0E382F),
                  indicatorWeight: 3,
                  labelColor: const Color(0xFF0E382F),
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  onTap: (_) => setState(() {}),
                  tabs: [
                    Tab(text: '📋 Purchase Orders (${state.display(DataSource.purchaseOrders, procurementsCount)})'),
                    Tab(text: '🏢 Approved Vendors & Suppliers (${state.display(DataSource.vendors, vendorsCount)})'),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. Dropdown Filters (Status & Project)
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
                    Row(
                      children: [
                        // Status Filter
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status:',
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
                                        .map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) setState(() => _selectedStatus = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Project Filter
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Zone:',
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
                                    value: _selectedProject,
                                    isExpanded: true,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                                    items: {
                                      'All Zones',
                                      ...state.projects.map((p) => p.name),
                                    }.map((p) => DropdownMenuItem(value: p, child: Text(p, overflow: TextOverflow.ellipsis))).toList(),
                                    onChanged: (val) {
                                      if (val != null) setState(() => _selectedProject = val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'Search by PO #, vendor, or material...',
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
                _buildPurchaseOrdersView(context, state)
              else
                _buildVendorsView(context, state),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        backgroundColor: const Color(0xFF0E382F),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Create Purchase Order',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        onPressed: () => _showCreatePOModal(context, state),
      ),
    );
  }

  // ==========================================
  // VIEW: PURCHASE ORDERS
  // ==========================================
  Widget _buildPurchaseOrdersView(BuildContext context, AppState state) {
    final filtered = state.procurements.where((p) {
      final matchesSearch = p.poNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.vendor.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.projectName.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedStatus != 'All Statuses' && p.status != _selectedStatus) {
        return false;
      }
      if (_selectedProject != 'All Projects' && p.projectName != _selectedProject) {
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
              'No purchase orders recorded in the connected database.',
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
              label: const Text('Create Purchase Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              onPressed: () => _showCreatePOModal(context, state),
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
      itemBuilder: (ctx, idx) => _buildPOCard(filtered[idx], state),
    );
  }

  Widget _buildPOCard(ProcurementItem po, AppState state) {
    Color statusBg;
    Color statusColor;

    switch (po.status) {
      case 'Closed':
        statusBg = const Color(0xFFECFDF5);
        statusColor = const Color(0xFF059669);
        break;
      case 'Submitted':
        statusBg = const Color(0xFFEFF6FF);
        statusColor = const Color(0xFF1D5CE5);
        break;
      case 'Approved':
        statusBg = const Color(0xFFFEF3C7);
        statusColor = const Color(0xFFD97706);
        break;
      default:
        statusBg = const Color(0xFFF3F4F6);
        statusColor = const Color(0xFF6B7280);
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
                po.poNumber,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, fontFamily: 'monospace'),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  po.status.toUpperCase(),
                  style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            po.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.business_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(po.vendor, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              ),
              const Text(' • ', style: TextStyle(color: AppColors.textSecondary)),
              Expanded(
                child: Text(
                  '${po.projectName} (${po.siteName})',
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
                  const Text('PO Value', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  Text(
                    '₹${po.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Delivery Date', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  Text(
                    po.deliveryDate,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VIEW: APPROVED VENDORS & SUPPLIERS
  // ==========================================
  Widget _buildVendorsView(BuildContext context, AppState state) {
    final vendors = state.vendors.where((v) {
      return v.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          v.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          v.contactPerson.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    if (vendors.isEmpty) {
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
                Icons.domain_outlined,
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
              'No approved vendors or suppliers recorded in the connected database.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Register your first supplier or subcontractor to manage material deliveries and procurement commitments.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0E382F),
                side: const BorderSide(color: Color(0xFF0E382F)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Register Vendor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              onPressed: () => _showRegisterVendorModal(context, state),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: vendors.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) {
        final v = vendors[idx];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      v.status.toUpperCase(),
                      style: const TextStyle(color: Color(0xFF059669), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Category: ${titleCaseStatus(v.category)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              if (v.contactPerson.isNotEmpty)
                Text('Contact: ${v.contactPerson} • ${v.phone}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // MODAL: CREATE PURCHASE ORDER
  // ==========================================
  void _showCreatePOModal(BuildContext context, AppState state) {
    final titleController = TextEditingController();
    final taxRateController = TextEditingController(text: '18');
    final discountController = TextEditingController(text: '0');
    final itemsSummaryController = TextEditingController();
    final poNum =
        'PO-${DateTime.now().year}-${(state.procurements.length + 1).toString().padLeft(3, '0')}';

    String vendorId = '';
    String selectedSite = '';
    String? selectedProject =
        state.projects.isNotEmpty ? state.projects.first.id : null;
    DateTime? expectedDeliveryDate;
    bool isSubmitting = false;
    String? formError;

    final lineRows = <({
      TextEditingController descCtrl,
      TextEditingController qtyCtrl,
      TextEditingController priceCtrl,
      String unit,
    })>[
      (
        descCtrl: TextEditingController(),
        qtyCtrl: TextEditingController(text: '1'),
        priceCtrl: TextEditingController(),
        unit: 'nos',
      ),
    ];

    const unitOptions = [
      'nos',
      'kg',
      'tons',
      'bags',
      'cu.m',
      'sq.m',
      'm',
      'ltr',
      'ls',
    ];

    double computeSubtotal() {
      double sum = 0;
      for (final row in lineRows) {
        final q = double.tryParse(row.qtyCtrl.text.trim()) ?? 0;
        final p =
            double.tryParse(row.priceCtrl.text.replaceAll(',', '').trim()) ?? 0;
        if (q > 0 && p > 0) sum += q * p;
      }
      return sum;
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
          builder: (ctx, setModalState) {
            final subtotal = computeSubtotal();
            final taxPct =
                (double.tryParse(taxRateController.text.trim()) ?? 0)
                    .clamp(0, 100)
                    .toDouble();
            final taxAmt = subtotal * (taxPct / 100.0);
            final discount =
                (double.tryParse(discountController.text.replaceAll(',', '').trim()) ??
                        0)
                    .clamp(0, double.infinity)
                    .toDouble();
            final finalTotal =
                (subtotal + taxAmt - discount).clamp(0.0, double.infinity);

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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Create Purchase Order',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Auto PO #: $poNum • Initial Status: Draft',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Purchase Order Title *',
                        hintText: 'e.g. Ready Mix Concrete M30 Supply',
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    VendorDropdown(
                      vendors: state.vendors,
                      label: 'Supplier / Vendor *',
                      onChanged: (v) => setModalState(() {
                        vendorId = v;
                        formError = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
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
                            }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(selectedProject),
                            isExpanded: true,
                            initialValue: selectedSite,
                            decoration: InputDecoration(
                              labelText: 'Site',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: '', child: Text('No site')),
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
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate:
                              expectedDeliveryDate ?? now.add(const Duration(days: 7)),
                          firstDate: now.subtract(const Duration(days: 1)),
                          lastDate: now.add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setModalState(() => expectedDeliveryDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Expected Delivery Date',
                          filled: true,
                          fillColor: AppColors.surfaceElevated,
                          suffixIcon: const Icon(Icons.calendar_today_rounded,
                              size: 18),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        child: Text(
                          expectedDeliveryDate == null
                              ? 'Select delivery date (optional)'
                              : expectedDeliveryDate!
                                  .toIso8601String()
                                  .split('T')
                                  .first,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: expectedDeliveryDate == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Purchase Order Items *',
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
                              lineRows.add((
                                descCtrl: TextEditingController(),
                                qtyCtrl: TextEditingController(text: '1'),
                                priceCtrl: TextEditingController(),
                                unit: 'nos',
                              ));
                            });
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded,
                              size: 16),
                          label: const Text('Add Item'),
                        ),
                      ],
                    ),
                    if (state.materials.isNotEmpty) ...[
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: state.materials.take(6).length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, idx) {
                            final mat = state.materials[idx];
                            return ActionChip(
                              label: Text(mat.name,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                setModalState(() {
                                  final target = lineRows.last;
                                  target.descCtrl.text = mat.name;
                                  if (unitOptions.contains(mat.unit)) {
                                    lineRows[lineRows.length - 1] = (
                                      descCtrl: target.descCtrl,
                                      qtyCtrl: target.qtyCtrl,
                                      priceCtrl: target.priceCtrl,
                                      unit: mat.unit,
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
                    for (int i = 0; i < lineRows.length; i++) ...[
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
                                    'Item #${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                if (lineRows.length > 1)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: Color(0xFFDC2626)),
                                    onPressed: () => setModalState(
                                        () => lineRows.removeAt(i)),
                                  ),
                              ],
                            ),
                            TextField(
                              controller: lineRows[i].descCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Item / Material Description *',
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
                                    controller: lineRows[i].qtyCtrl,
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
                                    initialValue: unitOptions
                                            .contains(lineRows[i].unit)
                                        ? lineRows[i].unit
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
                                        final cur = lineRows[i];
                                        lineRows[i] = (
                                          descCtrl: cur.descCtrl,
                                          qtyCtrl: cur.qtyCtrl,
                                          priceCtrl: cur.priceCtrl,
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
                                    controller: lineRows[i].priceCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'Unit Price (₹) *',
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
                                'Line Total: ${formatInr((double.tryParse(lineRows[i].qtyCtrl.text.trim()) ?? 0) * (double.tryParse(lineRows[i].priceCtrl.text.replaceAll(',', '').trim()) ?? 0))}',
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
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: taxRateController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModalState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Tax (%)',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: discountController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setModalState(() {}),
                            decoration: InputDecoration(
                              labelText: 'Discount (₹)',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Subtotal',
                                  style: TextStyle(fontSize: 12)),
                              Text(formatInr(subtotal),
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Tax (${taxPct.toStringAsFixed(1)}%)',
                                  style: const TextStyle(fontSize: 12)),
                              Text(formatInr(taxAmt),
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          if (discount > 0) ...[
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Discount',
                                    style: TextStyle(fontSize: 12)),
                                Text('- ${formatInr(discount)}',
                                    style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                          ],
                          const Divider(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Final Total',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0E382F),
                                ),
                              ),
                              Text(
                                formatInr(finalTotal),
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
                      controller: itemsSummaryController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Delivery Location & Notes (Optional)',
                        hintText: 'e.g. Gate 2 batching plant, 4-hr slump',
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
                                final title = titleController.text.trim();
                                if (title.isEmpty) {
                                  setModalState(() => formError =
                                      'Purchase order title is required.');
                                  return;
                                }
                                if (vendorId.isEmpty) {
                                  setModalState(() => formError =
                                      'Please select a registered vendor.');
                                  return;
                                }
                                if ((selectedProject ?? '').isEmpty) {
                                  setModalState(() =>
                                      formError = 'Please select a zone.');
                                  return;
                                }

                                final parsedLines = <PurchaseOrderLineItem>[];
                                for (int i = 0; i < lineRows.length; i++) {
                                  final desc =
                                      lineRows[i].descCtrl.text.trim();
                                  final qty = double.tryParse(
                                      lineRows[i].qtyCtrl.text.trim());
                                  final price = double.tryParse(lineRows[i]
                                      .priceCtrl
                                      .text
                                      .replaceAll(',', '')
                                      .trim());
                                  if (desc.isEmpty ||
                                      qty == null ||
                                      qty <= 0 ||
                                      price == null ||
                                      price <= 0) {
                                    setModalState(() => formError =
                                        'Complete description, positive quantity, and unit price for Item #${i + 1}.');
                                    return;
                                  }
                                  parsedLines.add(PurchaseOrderLineItem(
                                    description: desc,
                                    quantity: qty,
                                    unit: lineRows[i].unit,
                                    unitPrice: price,
                                  ));
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  formError = null;
                                });

                                final deliveryStr = expectedDeliveryDate != null
                                    ? expectedDeliveryDate!
                                        .toIso8601String()
                                        .split('T')
                                        .first
                                    : '';

                                final ok = await state.addProcurementItem(
                                  ProcurementItem(
                                    id: 'pr_${DateTime.now().millisecondsSinceEpoch}',
                                    poNumber: poNum,
                                    title: title,
                                    vendorId: vendorId,
                                    vendor: state.vendors
                                        .where((v) => v.id == vendorId)
                                        .map((v) => v.name)
                                        .join(),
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
                                    amount: finalTotal,
                                    taxRate: taxPct,
                                    discountAmount: discount,
                                    items: parsedLines,
                                    status: 'Draft',
                                    requestDate: '',
                                    deliveryDate: deliveryStr,
                                    itemsSummary:
                                        itemsSummaryController.text.trim(),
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
                                          'Purchase order "$title" ($poNum) saved as draft.',
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(() {
                                    isSubmitting = false;
                                    formError = state.lastMutationError ??
                                        'Could not create purchase order.';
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
                                'Save Draft Purchase Order',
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

  // ==========================================
  // MODAL: REGISTER VENDOR
  // ==========================================
  void _showRegisterVendorModal(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final gstinCtrl = TextEditingController();
    final vendorCode =
        'VND-${DateTime.now().year}-${(state.vendors.length + 1).toString().padLeft(3, '0')}';
    String category = 'Materials Supplier';
    String status = 'Active';
    String? nameError;
    String? phoneError;
    String? emailError;
    String? formError;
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
          builder: (ctx, setModalState) {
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Register Vendor / Supplier',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                'Vendor Code: $vendorCode',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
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
                    TextField(
                      controller: nameCtrl,
                      onChanged: (_) {
                        if (nameError != null) {
                          setModalState(() => nameError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Supplier / Vendor Name *',
                        hintText: 'e.g. Tata Tiscon Distributors',
                        errorText: nameError,
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: category,
                            decoration: InputDecoration(
                              labelText: 'Supply Category',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: [
                              'Materials Supplier',
                              'Equipment Rental',
                              'Subcontractor',
                              'Services',
                              'Other',
                            ]
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c,
                                          overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) => setModalState(
                                () => category = v ?? 'Materials Supplier'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: status,
                            decoration: InputDecoration(
                              labelText: 'Status',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'Active', child: Text('Active')),
                              DropdownMenuItem(
                                  value: 'Inactive', child: Text('Inactive')),
                            ],
                            onChanged: (v) =>
                                setModalState(() => status = v ?? 'Active'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: contactCtrl,
                            decoration: InputDecoration(
                              labelText: 'Contact Person',
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            keyboardType: TextInputType.phone,
                            onChanged: (_) {
                              if (phoneError != null) {
                                setModalState(() => phoneError = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Phone',
                              errorText: phoneError,
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (_) {
                        if (emailError != null) {
                          setModalState(() => emailError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        errorText: emailError,
                        filled: true,
                        fillColor: AppColors.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: gstinCtrl,
                      decoration: InputDecoration(
                        labelText: 'GSTIN / Tax ID',
                        hintText: '33AAAAA0000A1Z5',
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
                    const SizedBox(height: 18),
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
                                final cleanName = nameCtrl.text.trim();
                                final cleanEmail = emailCtrl.text.trim();
                                final cleanPhone = phoneCtrl.text.trim();
                                final cleanGstin = gstinCtrl.text.trim();

                                String? nErr;
                                String? pErr;
                                String? eErr;

                                if (cleanName.isEmpty) {
                                  nErr = 'Vendor name is required.';
                                } else if (state.vendors.any((v) =>
                                    v.name.trim().toLowerCase() ==
                                    cleanName.toLowerCase())) {
                                  nErr = 'A vendor with this name already exists.';
                                }

                                if (cleanPhone.isNotEmpty) {
                                  final digits = cleanPhone.replaceAll(
                                      RegExp(r'[\s\-\+\(\)]'), '');
                                  if (!RegExp(r'^\d{10,15}$').hasMatch(digits)) {
                                    pErr = 'Enter a valid 10–15 digit phone.';
                                  }
                                }

                                if (cleanEmail.isNotEmpty &&
                                    !RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$')
                                        .hasMatch(cleanEmail)) {
                                  eErr = 'Enter a valid email address.';
                                }

                                if (cleanGstin.isNotEmpty &&
                                    state.vendors.any((v) =>
                                        v.gstin.trim().isNotEmpty &&
                                        v.gstin.trim().toLowerCase() ==
                                            cleanGstin.toLowerCase())) {
                                  formError =
                                      'A vendor with this GSTIN / Tax ID is already registered.';
                                }

                                if (nErr != null ||
                                    pErr != null ||
                                    eErr != null ||
                                    formError != null) {
                                  setModalState(() {
                                    nameError = nErr;
                                    phoneError = pErr;
                                    emailError = eErr;
                                  });
                                  return;
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  formError = null;
                                });

                                final ok = await state.addVendorItem(
                                  VendorItem(
                                    id: 'v_${DateTime.now().millisecondsSinceEpoch}',
                                    name: cleanName,
                                    category: category,
                                    contactPerson: contactCtrl.text.trim(),
                                    email: cleanEmail,
                                    phone: cleanPhone,
                                    gstin: cleanGstin,
                                    status: status,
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
                                          'Vendor "$cleanName" ($vendorCode) registered.',
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(() {
                                    isSubmitting = false;
                                    formError = state.lastMutationError ??
                                        'Could not register vendor.';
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
                                'Register Vendor',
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
