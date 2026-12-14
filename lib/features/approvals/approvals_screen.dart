import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/overview/overview_metrics.dart' as metrics;
import '../../core/providers/app_state.dart';
import '../../shared/components/main_app_drawer.dart';
import '../../shared/components/overview_widgets.dart';
/// Module 9 — Approvals
///
/// The database exposes no approvals table to this app, so approve / reject
/// decisions are made in the web console. This screen lists the records whose
/// own status shows they are still awaiting a decision.
class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  String _selectedTab = 'Pending Review';
  String? _selectedProjectId;
  String _selectedResourceType = 'All Resource Types';

  static const List<String> _tabs = [
    'Pending Review',
    'Approved',
    'Rejected',
    'All Records',
  ];

  static const List<String> _resourceTypes = [
    'All Resource Types',
    'Subcontractor Claims',
    'Purchase Orders',
    'Site Expenses',
    'Wage Payables',
    'Supplier Bills',
    'Cash Float',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppState>().fetchLiveData(silent: true);
      }
    });
  }

  String _classifyStatus(String raw) {
    final s = metrics.normalizeStatus(raw);
    if (s == 'rejected' || s == 'cancelled' || s == 'voided') {
      return 'Rejected';
    }
    if (s == 'approved' ||
        s == 'certified' ||
        s == 'settled' ||
        s == 'paid' ||
        s == 'reconciled' ||
        s == 'closed') {
      return 'Approved';
    }
    return 'Pending Review';
  }

  List<_ApprovalItem> _collectItems(AppState state) {
    final items = <_ApprovalItem>[
      for (final c in state.claims)
        _ApprovalItem(
          title: c.claimNumber.isNotEmpty ? c.claimNumber : c.title,
          resourceType: 'Subcontractor Claims',
          projectId: c.projectId,
          projectName: c.projectName,
          rawStatus: c.status,
          bucket: _classifyStatus(c.status),
          amount: c.amount,
          subtitle: [c.title, c.submittedBy].where((s) => s.isNotEmpty).join(' • '),
        ),
      for (final p in state.procurements)
        _ApprovalItem(
          title: p.poNumber.isNotEmpty ? p.poNumber : p.title,
          resourceType: 'Purchase Orders',
          projectId: p.projectId,
          projectName: p.projectName,
          rawStatus: p.status,
          bucket: _classifyStatus(p.status),
          amount: p.amount,
          subtitle: p.title,
        ),
      for (final e in state.siteExpenses)
        _ApprovalItem(
          title: e.description.isNotEmpty ? e.description : 'Site expense',
          resourceType: 'Site Expenses',
          projectId: e.projectId,
          projectName: e.projectName,
          rawStatus: e.status,
          bucket: _classifyStatus(e.status),
          amount: e.amount,
          subtitle: [e.siteName, e.category].where((s) => s.isNotEmpty).join(' • '),
        ),
      for (final w in state.wagePayables)
        _ApprovalItem(
          title: w.payableNumber.isNotEmpty ? w.payableNumber : w.workerOrTradeGroup,
          resourceType: 'Wage Payables',
          projectId: w.projectId,
          projectName: w.projectName,
          rawStatus: w.status,
          bucket: _classifyStatus(w.status),
          amount: w.amount,
          subtitle: w.workerOrTradeGroup,
        ),
      for (final b in state.supplierBills)
        _ApprovalItem(
          title: b.billNumber.isNotEmpty ? b.billNumber : 'Supplier Bill',
          resourceType: 'Supplier Bills',
          projectId: b.projectId,
          projectName: b.projectName,
          rawStatus: b.status,
          bucket: _classifyStatus(b.status),
          amount: b.totalAmount,
          subtitle: b.vendorName,
        ),
      for (final f in state.pettyCash)
        _ApprovalItem(
          title: f.title.isNotEmpty ? f.title : titleCaseStatus(f.normalizedType),
          resourceType: 'Cash Float',
          projectId: f.projectId,
          projectName: f.projectName,
          rawStatus: f.status,
          bucket: _classifyStatus(f.status),
          amount: f.amount,
          subtitle: [f.siteName, titleCaseStatus(f.normalizedType)]
              .where((s) => s.isNotEmpty)
              .join(' • '),
        ),
    ];

    return items.where((item) {
      if (_selectedTab != 'All Records' && item.bucket != _selectedTab) {
        return false;
      }
      if (_selectedProjectId != null && item.projectId != _selectedProjectId) {
        return false;
      }
      if (_selectedResourceType != 'All Resource Types' &&
          item.resourceType != _selectedResourceType) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final filtered = _collectItems(state);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const MainAppDrawer(activeModuleIndex: 9),
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.primary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'approvals'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Approvals',
            onPressed: () => state.fetchLiveData(force: true),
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
              const OverviewStatusBanner(sources: {
                DataSource.claims,
                DataSource.purchaseOrders,
                DataSource.siteExpenses,
                DataSource.wages,
                DataSource.supplierBills,
                DataSource.pettyCash,
              }),
              // 1. Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'ERP WORKFLOWS',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1D5CE5),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Organization',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0E382F),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Unified Decision & Approval Inbox',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Review, verify evidence, and execute binding approvals across all Zone sites with strict separation of duties.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0E382F),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text(
                        'Refresh',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      onPressed: () => state.fetchLiveData(force: true),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. Status Tabs + Project / Resource Type Filters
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
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _tabs.map((tab) {
                          final selected = _selectedTab == tab;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                tab,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                  color: selected ? Colors.white : AppColors.textPrimary,
                                ),
                              ),
                              selected: selected,
                              selectedColor: const Color(0xFF0E382F),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                  color: selected ? const Color(0xFF0E382F) : AppColors.border,
                                ),
                              ),
                              onSelected: (v) {
                                if (v) setState(() => _selectedTab = tab);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            isExpanded: true,
                            initialValue: _selectedProjectId,
                            decoration: InputDecoration(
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
                                  child: Text(
                                    p.name,
                                    style: const TextStyle(fontSize: 12),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _selectedProjectId = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: _selectedResourceType,
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: AppColors.surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: _resourceTypes
                                .map(
                                  (r) => DropdownMenuItem<String>(
                                    value: r,
                                    child: Text(
                                      r,
                                      style: const TextStyle(fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setState(
                              () => _selectedResourceType = v ?? 'All Resource Types',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. Approval Records or Empty State
              if (filtered.isEmpty)
                _buildEmptyState()
              else
                ...filtered.map(_buildApprovalCard),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isPending = _selectedTab == 'Pending Review';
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
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFFECFDF5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 28,
              color: Color(0xFF059669),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isPending
                ? 'All caught up! No pending approvals.'
                : 'No ${_selectedTab.toLowerCase()} records found.',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          const Text(
            'New engineering change requests, expense receipts, and drawing revisions submitted by site engineers will appear here for review.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalCard(_ApprovalItem item) {
    final statusColor = switch (item.bucket) {
      'Approved' => const Color(0xFF059669),
      'Rejected' => const Color(0xFFDC2626),
      _ => const Color(0xFFD97706),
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
                  item.title,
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
                  titleCaseStatus(item.rawStatus).toUpperCase(),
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
              item.resourceType,
              if (item.projectName.isNotEmpty) item.projectName,
              if (item.subtitle.isNotEmpty) item.subtitle,
            ].join(' • '),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              formatInr(item.amount),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalItem {
  const _ApprovalItem({
    required this.title,
    required this.resourceType,
    required this.projectId,
    required this.projectName,
    required this.rawStatus,
    required this.bucket,
    required this.amount,
    required this.subtitle,
  });

  final String title;
  final String resourceType;
  final String projectId;
  final String projectName;
  final String rawStatus;
  final String bucket;
  final double amount;
  final String subtitle;
}
