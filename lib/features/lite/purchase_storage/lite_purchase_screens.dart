import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_purchase_storage_service.dart';

String _fmtInr(double amount) =>
    '₹${NumberFormat('#,##,##0.##', 'en_IN').format(amount)}';

String _fmtDate(DateTime? dt) =>
    dt == null ? '—' : DateFormat('dd MMM yyyy').format(dt);

class LitePurchaseScreen extends StatefulWidget {
  const LitePurchaseScreen({
    super.key,
    required this.persona,
    this.initialTab,
    @visibleForTesting this.service,
    @visibleForTesting this.api,
  });

  final LitePersona persona;
  final String? initialTab;
  final LitePurchaseStorageService? service;
  final LiteApi? api;

  @override
  State<LitePurchaseScreen> createState() => _LitePurchaseScreenState();
}

class _LitePurchaseScreenState extends State<LitePurchaseScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  late final LiteApi _api = widget.api ?? LiteApi();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  bool _poDisabled = false;
  List<LitePurchaseRecord> _all = const [];
  List<VendorItem> _vendors = const [];
  List<({SiteItem site, int closingBags})> _lowStockAlerts = const [];
  String _statusFilter = 'all';
  String _indentScope = 'open';
  String _projectFilter = 'all';
  late String _activeTab = _normalizeTab(widget.initialTab);

  static const int _lowStockThresholdBags = 25;

  static String _normalizeTab(String? raw) => switch (raw?.toLowerCase()) {
    'indents' || 'all' => 'indents',
    'pos' => 'pos',
    'vendors' => 'vendors',
    'alerts' => 'alerts',
    _ => 'indents',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!widget.persona.canAccessFinance) {
      setState(() {
        _loading = false;
        _error = 'Purchase Management is not authorized for ${widget.persona.title}.';
        _all = const [];
      });
      return;
    }
    final state = context.read<AppState>();
    if (widget.persona == LitePersona.projectManager) {
      final budgetAuthorized =
          state.hasPermission(AppPermission.financeBudgetView) ||
          state.hasPermission(AppPermission.procurementRequestCreate) ||
          state.hasPermission(AppPermission.procurementRequestReview) ||
          state.hasPermission(AppPermission.procurementPoCreate);
      if (!budgetAuthorized) {
        setState(() {
          _loading = false;
          _error = 'Purchase Management is not authorized for this Zone Manager.';
          _all = const [];
        });
        return;
      }
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final res = await _service.loadPurchases(state.projects);
      final vendors = await ApiService().fetchLiveVendors();
      final alerts = <({SiteItem site, int closingBags})>[];
      for (final s in state.sites.take(12)) {
        try {
          final cem = await _api.cementRegister(s.id);
          final o = (num.tryParse('${cem['opening'] ?? cem['opening_balance'] ?? 0}') ?? 0).round();
          final r = (num.tryParse('${cem['received'] ?? cem['received_qty'] ?? 0}') ?? 0).round();
          final u = (num.tryParse('${cem['used'] ?? cem['used_qty'] ?? 0}') ?? 0).round();
          final closing = (num.tryParse('${cem['closing'] ?? (o + r - u)}') ?? (o + r - u)).round();
          if (cem.isNotEmpty && closing <= _lowStockThresholdBags) {
            alerts.add((site: s, closingBags: closing));
          }
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _all = res.records;
        _poDisabled = res.purchaseOrdersDisabled;
        _vendors = vendors ?? state.vendors;
        _lowStockAlerts = alerts;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _openCreateDialog() async {
    final projects = context.read<AppState>().projects;
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a Zone before adding a purchase record.'),
        ),
      );
      return;
    }

    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _CreatePurchaseBillDialog(
        projects: projects,
        api: _api,
      ),
    );
    if (created == true && mounted) {
      await _load();
    }
  }

  Future<void> _openAddVendorDialog() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _AddVendorDialog(),
    );
    if (created == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<AppState>().projects;
    final query = _searchCtrl.text.trim().toLowerCase();
    final indentsAll = _all.where((r) => r.source != 'purchase_order').toList();
    final openIndentsList = indentsAll
        .where(
          (r) =>
              r.normalizedStatus == 'draft' ||
              r.normalizedStatus == 'submitted',
        )
        .toList();
    final poRecords = _all.where((r) => r.source == 'purchase_order').toList();
    final draftPoCount =
        poRecords.where((r) => r.normalizedStatus == 'draft').length;
    final pendingPoCount =
        poRecords.where((r) => r.normalizedStatus == 'submitted').length;
    final awaitingDeliveryCount =
        poRecords.where((r) => r.normalizedStatus == 'approved').length;
    final activeApprovedVendors = _vendors
        .where((v) {
          final st = v.status.trim().toLowerCase();
          return st.isEmpty || st == 'approved' || st == 'active';
        })
        .length;

    final filtered = _all.where((r) {
      final isPo = r.source == 'purchase_order';
      if (_activeTab == 'pos' && !isPo) {
        return false;
      }
      if (_activeTab == 'indents') {
        if (isPo) return false;
        if (_indentScope == 'open' &&
            r.normalizedStatus != 'draft' &&
            r.normalizedStatus != 'submitted') {
          return false;
        }
      }
      if (_projectFilter != 'all' && r.projectId != _projectFilter) {
        return false;
      }
      if (_statusFilter != 'all' && r.normalizedStatus != _statusFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        return r.title.toLowerCase().contains(query) ||
            r.partyName.toLowerCase().contains(query) ||
            r.referenceNumber.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    final filteredVendors = _vendors.where((v) {
      if (query.isEmpty) return true;
      return v.name.toLowerCase().contains(query) ||
          v.category.toLowerCase().contains(query) ||
          v.contactPerson.toLowerCase().contains(query) ||
          v.email.toLowerCase().contains(query);
    }).toList();

    final filteredAlerts = _lowStockAlerts.where((a) {
      if (_projectFilter != 'all' && a.site.projectId != _projectFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return a.site.name.toLowerCase().contains(query) ||
          a.site.projectName.toLowerCase().contains(query);
    }).toList();

    final summary = LitePurchaseStorageService.summarizePurchases(_all);
    final now = DateTime.now();
    final weekSummary = LitePurchaseStorageService.summarizePurchases(
      _all,
      from: LitePurchaseStorageService.startOfWeek(now),
      to: LitePurchaseStorageService.endOfWeek(now),
    );
    final monthSummary = LitePurchaseStorageService.summarizePurchases(
      _all,
      from: LitePurchaseStorageService.startOfMonth(now.year, now.month),
      to: LitePurchaseStorageService.endOfMonth(now.year, now.month),
    );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Purchase Management',
      onRefresh: _load,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _openCreateDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Purchase'),
      ),
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                IrisPageHeader(
                  eyebrow: 'IRIS Lite · Non-AI Procurement',
                  title: 'Procurement & Vendors',
                  description:
                      'Manage site material indents, deterministic Purchase Orders, approved vendors, and low-stock replenishment.',
                  actions: [
                    IrisSecondaryButton(
                      label: '+ Add Vendor',
                      icon: Icons.storefront_outlined,
                      onPressed: _loading ? null : _openAddVendorDialog,
                    ),
                    IrisPrimaryButton(
                      label: '+ Create Draft PO',
                      icon: Icons.add_rounded,
                      onPressed: _loading ? null : _openCreateDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Open Indents',
                      value: '${openIndentsList.length}',
                      icon: Icons.assignment_outlined,
                      background: AppColors.infoBg,
                      foreground: AppColors.info,
                    ),
                    IrisStatCard(
                      label: 'Draft & Pending POs',
                      value: '${draftPoCount + pendingPoCount}',
                      icon: Icons.shopping_bag_outlined,
                      background: AppColors.primaryLight,
                      foreground: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Awaiting Delivery',
                      value: '$awaitingDeliveryCount',
                      icon: Icons.local_shipping_outlined,
                      background: AppColors.kpiActualBg,
                      foreground: AppColors.kpiActual,
                    ),
                    IrisStatCard(
                      label: 'Low-Stock Alerts',
                      value: '${_lowStockAlerts.length}',
                      icon: Icons.warning_amber_rounded,
                      background: AppColors.dangerBg,
                      foreground: AppColors.danger,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'POs: $draftPoCount draft · $pendingPoCount pending · Approved Vendors: $activeApprovedVendors',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final tab in [
                        (
                          id: 'indents',
                          label: 'Material Indents (${indentsAll.length})',
                        ),
                        (
                          id: 'pos',
                          label: 'Purchase Orders (${poRecords.length})',
                        ),
                        (
                          id: 'vendors',
                          label: 'Vendors (${_vendors.length})',
                        ),
                        (
                          id: 'alerts',
                          label:
                              'Low-Stock Site Alerts (${_lowStockAlerts.length})',
                        ),
                      ]) ...[
                        ChoiceChip(
                          label: Text(tab.label),
                          selected: _activeTab == tab.id,
                          onSelected: (_) =>
                              setState(() => _activeTab = tab.id),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                if (_activeTab == 'indents') ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Site Material Indents',
                    style: AppTokens.h2,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Raised by Store Managers & Site Engineers.',
                    style: AppTokens.caption,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Open'),
                        selected: _indentScope == 'open',
                        onSelected: (_) =>
                            setState(() => _indentScope = 'open'),
                      ),
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _indentScope == 'all',
                        onSelected: (_) =>
                            setState(() => _indentScope = 'all'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (_poDisabled)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.info.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Text(
                      'ERP Purchase Orders (/purchase-orders) are disabled on the IRIS Lite plan (403). Showing authorized Zone Trade Bills & Purchases.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Total Records',
                      value: '${summary.totalCount}',
                      icon: Icons.receipt_long_outlined,
                      background: AppColors.kpiProgressBg,
                      foreground: AppColors.kpiProgress,
                    ),
                    IrisStatCard(
                      label: 'Pending',
                      value: '${summary.pendingCount}',
                      icon: Icons.hourglass_empty_rounded,
                      background: AppColors.kpiWorkforceBg,
                      foreground: AppColors.kpiWorkforce,
                    ),
                    IrisStatCard(
                      label: 'Approved',
                      value: '${summary.approvedCount}',
                      icon: Icons.check_circle_outline,
                      background: AppColors.kpiActualBg,
                      foreground: AppColors.kpiActual,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Rejected',
                      value: '${summary.rejectedCount}',
                      icon: Icons.cancel_outlined,
                      background: AppColors.dangerBg,
                      foreground: AppColors.danger,
                    ),
                    IrisStatCard(
                      label: 'Completed',
                      value: '${summary.completedCount}',
                      icon: Icons.task_alt_outlined,
                      background: AppColors.infoBg,
                      foreground: AppColors.info,
                    ),
                    IrisStatCard(
                      label: 'Authorized',
                      value: _fmtInr(summary.totalAuthorizedAmount),
                      icon: Icons.currency_rupee,
                      background: AppColors.primaryLight,
                      foreground: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'This Week: ${weekSummary.totalCount} (${_fmtInr(weekSummary.totalAuthorizedAmount)}) · This Month: ${monthSummary.totalCount} (${_fmtInr(monthSummary.totalAuthorizedAmount)})',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    IrisSecondaryButton(
                      label: 'Weekly Report',
                      icon: Icons.date_range_outlined,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LitePurchaseWeeklyReportScreen(
                            persona: widget.persona,
                          ),
                        ),
                      ),
                    ),
                    IrisSecondaryButton(
                      label: 'Monthly Report',
                      icon: Icons.calendar_month_outlined,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LitePurchaseMonthlyReportScreen(
                            persona: widget.persona,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                IrisSearchBar(
                  controller: _searchCtrl,
                  hintText: 'Search vendor, title, or reference…',
                  onChanged: (_) => setState(() {}),
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _projectFilter,
                        decoration: const InputDecoration(
                          labelText: 'Zone',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text('All Zones'),
                          ),
                          for (final p in projects)
                            DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                p.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _projectFilter = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: _statusFilter,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          isDense: true,
                        ),
                        items:
                            const [
                                  ('all', 'All Statuses'),
                                  ('draft', 'Draft'),
                                  ('submitted', 'Pending'),
                                  ('approved', 'Approved'),
                                  ('rejected', 'Rejected'),
                                  ('paid', 'Completed / Paid'),
                                ]
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.$1,
                                    child: Text(s.$2),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _statusFilter = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_activeTab == 'vendors') ...[
                  if (filteredVendors.isEmpty)
                    const LiteStateView.empty(
                      'No vendors found matching the search.',
                    )
                  else
                    for (final v in filteredVendors)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const Icon(
                            Icons.storefront_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            v.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${v.category.isEmpty ? 'General' : v.category} · ${v.contactPerson.isEmpty ? v.email : v.contactPerson}',
                            style: AppTokens.caption,
                          ),
                          trailing: IrisStatusBadge(
                            label: v.status.isEmpty ? 'Active' : v.status,
                            tone: IrisStatusBadge.toneForStatus(
                              v.status.isEmpty ? 'active' : v.status,
                            ),
                          ),
                        ),
                      ),
                ] else if (_activeTab == 'alerts') ...[
                  if (filteredAlerts.isEmpty)
                    const LiteStateView.empty(
                      'No low-stock site alerts below 25 bags.',
                    )
                  else
                    for (final alert in filteredAlerts)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.danger,
                          ),
                          title: Text(
                            '${alert.site.name} (${alert.site.projectName})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Cement stock: ${alert.closingBags} bags · Min threshold: $_lowStockThresholdBags bags · Replenish: ${(_lowStockThresholdBags * 2 - alert.closingBags).clamp(1, 500)} bags',
                            style: AppTokens.caption,
                          ),
                          trailing: TextButton(
                            onPressed: _openCreateDialog,
                            child: const Text('Draft PO'),
                          ),
                        ),
                      ),
                ] else if (filtered.isEmpty)
                  const LiteStateView.empty(
                    'No purchase records match the selected filters.',
                  )
                else
                  for (final r in filtered)
                    _PurchaseTile(
                      record: r,
                      onTap: () async {
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => LitePurchaseDetailScreen(
                              persona: widget.persona,
                              record: r,
                            ),
                          ),
                        );
                        if (changed == true) await _load();
                      },
                    ),
              ],
            ),
    );
  }
}

class LitePurchaseDetailScreen extends StatefulWidget {
  const LitePurchaseDetailScreen({
    super.key,
    required this.persona,
    required this.record,
  });

  final LitePersona persona;
  final LitePurchaseRecord record;

  @override
  State<LitePurchaseDetailScreen> createState() =>
      _LitePurchaseDetailScreenState();
}

class _LitePurchaseDetailScreenState extends State<LitePurchaseDetailScreen> {
  bool _busy = false;
  String? _error;

  bool get _canDraft =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.projectManager ||
      widget.persona == LitePersona.accountsManager;

  bool get _canDecide =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.accountsManager;

  Future<void> _transition(String action) async {
    String? utr;
    if (action == 'paid') {
      utr = await showDialog<String>(
        context: context,
        builder: (_) => const _SettlementReferenceDialog(),
      );
      if (utr == null || utr.isEmpty || !mounted) return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      if (action == 'submitted') {
        await LiteApi().submitTradeBill(
          widget.record.projectId,
          widget.record.id,
          clientEventId: eventId,
        );
      } else if (action == 'approved' || action == 'rejected') {
        await LiteApi().decideTradeBill(
          widget.record.projectId,
          widget.record.id,
          decision: action == 'approved' ? 'approve' : 'reject',
          clientEventId: eventId,
        );
      } else {
        await LiteApi().updateTradeBill(
          widget.record.projectId,
          widget.record.id,
          {
            'action': action,
            'status': action,
            if (utr != null && utr.isNotEmpty) 'utrNumber': utr,
          },
          clientEventId: eventId,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final st = r.normalizedStatus;
    return LiteScaffold(
      persona: widget.persona,
      title: 'Purchase Details',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: AppTokens.h2),
                const SizedBox(height: 4),
                Text(
                  'Ref: ${r.referenceNumber} · Status: ${st.toUpperCase()}',
                  style: AppTokens.caption,
                ),
                const Divider(height: 20),
                _DetailRow('Vendor / Party', r.partyName),
                _DetailRow('Zone', r.projectName),
                _DetailRow('Site', r.siteName),
                _DetailRow('Category', r.category),
                _DetailRow('Quantity', '${r.quantity} ${r.unit}'),
                _DetailRow('Total Amount', _fmtInr(r.totalAmount)),
                _DetailRow('Tax / GST', _fmtInr(r.taxAmount)),
                _DetailRow('Purchase Date', _fmtDate(r.billDate)),
                _DetailRow('Created At', _fmtDate(r.createdAt)),
                if (r.utrNumber.isNotEmpty)
                  _DetailRow('UTR / Ref', r.utrNumber),
                if (r.description.isNotEmpty)
                  _DetailRow('Description', r.description),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (r.source == 'trade_bill')
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (_canDraft && st == 'draft')
                  FilledButton(
                    onPressed: _busy ? null : () => _transition('submitted'),
                    child: const Text('Submit for Approval'),
                  ),
                if (_canDecide && st == 'submitted') ...[
                  FilledButton(
                    onPressed: _busy ? null : () => _transition('approved'),
                    child: const Text('Approve'),
                  ),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _transition('rejected'),
                    child: const Text('Reject'),
                  ),
                ],
                if (_canDecide && st == 'approved')
                  FilledButton(
                    onPressed: _busy ? null : () => _transition('paid'),
                    child: const Text('Mark Paid / Completed'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class LitePurchaseWeeklyReportScreen extends StatefulWidget {
  const LitePurchaseWeeklyReportScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.service,
  });

  final LitePersona persona;
  final LitePurchaseStorageService? service;

  @override
  State<LitePurchaseWeeklyReportScreen> createState() =>
      _LitePurchaseWeeklyReportScreenState();
}

class _LitePurchaseWeeklyReportScreenState
    extends State<LitePurchaseWeeklyReportScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  DateTime _anchor = DateTime.now();
  bool _loading = true;
  String? _error;
  List<LitePurchaseRecord> _all = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!widget.persona.canAccessFinance) {
      setState(() {
        _loading = false;
        _error = 'Purchase Management is not authorized for ${widget.persona.title}.';
        _all = const [];
      });
      return;
    }
    final state = context.read<AppState>();
    if (widget.persona == LitePersona.projectManager) {
      final budgetAuthorized =
          state.hasPermission(AppPermission.financeBudgetView) ||
          state.hasPermission(AppPermission.procurementRequestCreate) ||
          state.hasPermission(AppPermission.procurementRequestReview) ||
          state.hasPermission(AppPermission.procurementPoCreate);
      if (!budgetAuthorized) {
        setState(() {
          _loading = false;
          _error = 'Purchase Management is not authorized for this Zone Manager.';
          _all = const [];
        });
        return;
      }
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final res = await _service.loadPurchases(state.projects);
      if (!mounted) return;
      setState(() {
        _all = res.records;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = LitePurchaseStorageService.startOfWeek(_anchor);
    final end = LitePurchaseStorageService.endOfWeek(_anchor);
    final stats = LitePurchaseStorageService.summarizePurchases(
      _all,
      from: start,
      to: end,
    );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Purchase Weekly Report',
      activeModule: LiteModule.purchaseWeeklyReports,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                _PeriodNavigator(
                  label: '${_fmtDate(start)} – ${_fmtDate(end)}',
                  onPrev: () => setState(
                    () => _anchor = _anchor.subtract(const Duration(days: 7)),
                  ),
                  onNext: () => setState(
                    () => _anchor = _anchor.add(const Duration(days: 7)),
                  ),
                ),
                const SizedBox(height: 12),
                _PurchaseReportBody(stats: stats),
              ],
            ),
    );
  }
}

class LitePurchaseMonthlyReportScreen extends StatefulWidget {
  const LitePurchaseMonthlyReportScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.service,
  });

  final LitePersona persona;
  final LitePurchaseStorageService? service;

  @override
  State<LitePurchaseMonthlyReportScreen> createState() =>
      _LitePurchaseMonthlyReportScreenState();
}

class _LitePurchaseMonthlyReportScreenState
    extends State<LitePurchaseMonthlyReportScreen> {
  late final LitePurchaseStorageService _service =
      widget.service ?? LitePurchaseStorageService();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _loading = true;
  String? _error;
  List<LitePurchaseRecord> _all = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!widget.persona.canAccessFinance) {
      setState(() {
        _loading = false;
        _error = 'Purchase Management is not authorized for ${widget.persona.title}.';
        _all = const [];
      });
      return;
    }
    final state = context.read<AppState>();
    if (widget.persona == LitePersona.projectManager) {
      final budgetAuthorized =
          state.hasPermission(AppPermission.financeBudgetView) ||
          state.hasPermission(AppPermission.procurementRequestCreate) ||
          state.hasPermission(AppPermission.procurementRequestReview) ||
          state.hasPermission(AppPermission.procurementPoCreate);
      if (!budgetAuthorized) {
        setState(() {
          _loading = false;
          _error = 'Purchase Management is not authorized for this Zone Manager.';
          _all = const [];
        });
        return;
      }
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (state.projects.isEmpty) {
        await state.fetchLiveData(silent: true, liteOnly: true);
      }
      final res = await _service.loadPurchases(state.projects);
      if (!mounted) return;
      setState(() {
        _all = res.records;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = LitePurchaseStorageService.startOfMonth(
      _month.year,
      _month.month,
    );
    final end = LitePurchaseStorageService.endOfMonth(
      _month.year,
      _month.month,
    );
    final stats = LitePurchaseStorageService.summarizePurchases(
      _all,
      from: start,
      to: end,
    );

    final prevMonth = DateTime(_month.year, _month.month - 1, 1);
    final prevStats = LitePurchaseStorageService.summarizePurchases(
      _all,
      from: LitePurchaseStorageService.startOfMonth(
        prevMonth.year,
        prevMonth.month,
      ),
      to: LitePurchaseStorageService.endOfMonth(
        prevMonth.year,
        prevMonth.month,
      ),
    );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Purchase Monthly Report',
      activeModule: LiteModule.purchaseMonthlyReports,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                _PeriodNavigator(
                  label: DateFormat('MMMM yyyy').format(_month),
                  onPrev: () => setState(
                    () => _month = DateTime(_month.year, _month.month - 1, 1),
                  ),
                  onNext: () => setState(
                    () => _month = DateTime(_month.year, _month.month + 1, 1),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    prevStats.totalCount == 0
                        ? 'Previous month (${DateFormat('MMM yyyy').format(prevMonth)}): No historical purchase records found for comparison.'
                        : 'vs ${DateFormat('MMM yyyy').format(prevMonth)}: ${_fmtInr(stats.totalAuthorizedAmount - prevStats.totalAuthorizedAmount)} (${stats.totalCount} vs ${prevStats.totalCount} records)',
                    style: AppTokens.caption,
                  ),
                ),
                _PurchaseReportBody(stats: stats),
              ],
            ),
    );
  }
}

class _PurchaseReportBody extends StatelessWidget {
  const _PurchaseReportBody({required this.stats});
  final PurchaseSummaryStats stats;

  @override
  Widget build(BuildContext context) {
    if (stats.totalCount == 0) {
      return const LiteStateView.empty(
        'No purchase records found in this reporting period.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _KpiPill('Total Records', '${stats.totalCount}'),
            _KpiPill('Purchase Orders', '${stats.poCount}'),
            _KpiPill(
              'Pending',
              '${stats.pendingCount} (${_fmtInr(stats.pendingAmount)})',
            ),
            _KpiPill(
              'Approved',
              '${stats.approvedCount} (${_fmtInr(stats.approvedAmount)})',
            ),
            _KpiPill('Rejected', '${stats.rejectedCount}'),
            _KpiPill(
              'Completed',
              '${stats.completedCount} (${_fmtInr(stats.completedAmount)})',
            ),
            _KpiPill('Authorized Total', _fmtInr(stats.totalAuthorizedAmount)),
          ],
        ),
        const SizedBox(height: 16),
        _BreakdownCard('Vendor / Party Breakdown', stats.byVendor),
        const SizedBox(height: 12),
        _BreakdownCard('Zone Breakdown', stats.byProject),
        const SizedBox(height: 12),
        _BreakdownCard('Material / Trade Category Breakdown', stats.byCategory),
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard(this.title, this.groups);
  final String title;
  final Map<String, ({int count, double amount})> groups;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTokens.h2),
          const SizedBox(height: 8),
          for (final entry in groups.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${entry.key} (${entry.value.count})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    _fmtInr(entry.value.amount),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PurchaseTile extends StatelessWidget {
  const _PurchaseTile({required this.record, required this.onTap});
  final LitePurchaseRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        title: Text(
          record.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${record.partyName} · ${record.projectName} · ${_fmtDate(record.effectiveDate)}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _fmtInr(record.totalAmount),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Text(
              record.normalizedStatus.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodNavigator extends StatelessWidget {
  const _PeriodNavigator({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _KpiPill extends StatelessWidget {
  const _KpiPill(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTokens.caption),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: AppTokens.caption)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

const List<({String id, String label})> _kPurchaseTradeCategories = [
  (id: 'procurement', label: 'Procurement / Materials'),
  (id: 'shuttering', label: 'Shuttering / Formwork'),
  (id: 'ceiling_plastering', label: 'Ceiling Plastering'),
  (id: 'wall_plastering', label: 'Wall Plastering'),
  (id: 'waterproofing', label: 'Waterproofing'),
  (id: 'tile_laying', label: 'Tile Laying'),
];

class _CreatePurchaseBillDialog extends StatefulWidget {
  const _CreatePurchaseBillDialog({
    required this.projects,
    required this.api,
  });

  final List<Project> projects;
  final LiteApi api;

  @override
  State<_CreatePurchaseBillDialog> createState() =>
      _CreatePurchaseBillDialogState();
}

class _CreatePurchaseBillDialogState extends State<_CreatePurchaseBillDialog> {
  late String _selectedProjectId = widget.projects.first.id;
  String _selectedCategory = _kPurchaseTradeCategories.first.id;
  final _partyCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  late final _dateCtrl = TextEditingController(
    text: DateTime.now().toIso8601String().split('T').first,
  );
  String? _formError;
  bool _submitting = false;

  @override
  void dispose() {
    _partyCtrl.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final party = _partyCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final amt = double.tryParse(_amountCtrl.text.trim());
    final dateStr = _dateCtrl.text.trim();
    final allowedCategories = {
      for (final c in _kPurchaseTradeCategories) c.id,
    };

    if (party.isEmpty) {
      setState(() => _formError = 'Vendor / Party name is required.');
      return;
    }
    if (title.isEmpty) {
      setState(() => _formError = 'Material / Purchase title is required.');
      return;
    }
    if (!allowedCategories.contains(_selectedCategory)) {
      setState(() => _formError = 'Select a valid trade category.');
      return;
    }
    if (amt == null || amt <= 0) {
      setState(() => _formError = 'Amount must be greater than 0.');
      return;
    }
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr) ||
        DateTime.tryParse(dateStr) == null) {
      setState(() => _formError = 'Date must be valid YYYY-MM-DD.');
      return;
    }
    if (desc.isEmpty) {
      setState(() => _formError = 'Description is required.');
      return;
    }

    setState(() {
      _submitting = true;
      _formError = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      await widget.api.createTradeBill(_selectedProjectId, {
        'partyName': party,
        'title': title,
        'amount': amt,
        'baseAmount': amt,
        'tradeCategory': _selectedCategory,
        'description': desc,
        'billDate': dateStr,
        'status': 'draft',
      }, clientEventId: eventId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _formError = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Purchase / Trade Bill'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedProjectId,
              decoration: const InputDecoration(labelText: 'Zone *'),
              items: widget.projects
                  .map(
                    (p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: _submitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedProjectId = v);
                    },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _partyCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Vendor / Party Name *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Material / Purchase Title *',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedCategory,
              decoration: const InputDecoration(labelText: 'Category *'),
              items: _kPurchaseTradeCategories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.label),
                    ),
                  )
                  .toList(),
              onChanged: _submitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              enabled: !_submitting,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount (₹) *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dateCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(
                labelText: 'Purchase Date (YYYY-MM-DD) *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              enabled: !_submitting,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Material Description *',
              ),
            ),
            if (_formError != null) ...[
              const SizedBox(height: 10),
              Text(
                _formError!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Saving…' : 'Save Draft'),
        ),
      ],
    );
  }
}

class _SettlementReferenceDialog extends StatefulWidget {
  const _SettlementReferenceDialog();

  @override
  State<_SettlementReferenceDialog> createState() =>
      _SettlementReferenceDialogState();
}

class _SettlementReferenceDialogState
    extends State<_SettlementReferenceDialog> {
  final _utrCtrl = TextEditingController();

  @override
  void dispose() {
    _utrCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Record Settlement'),
      content: TextField(
        controller: _utrCtrl,
        decoration: const InputDecoration(
          labelText: 'UTR / Payment Reference *',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_utrCtrl.text.trim().isEmpty) return;
            Navigator.pop(context, _utrCtrl.text.trim());
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}

class _AddVendorDialog extends StatefulWidget {
  const _AddVendorDialog();

  @override
  State<_AddVendorDialog> createState() => _AddVendorDialogState();
}

class _AddVendorDialogState extends State<_AddVendorDialog> {
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _category = 'materials';
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Vendor name is required.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final ok = await ApiService().createLiveVendor(
      VendorItem(
        id: '',
        name: name,
        category: _category,
        contactPerson: _contactCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      ),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _error = ApiService().lastMutationError ?? 'Could not create vendor.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Vendor'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: 'Vendor Name *'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'materials', child: Text('Materials')),
                DropdownMenuItem(
                  value: 'subcontractor',
                  child: Text('Subcontractor'),
                ),
                DropdownMenuItem(value: 'equipment', child: Text('Equipment')),
              ],
              onChanged: _submitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _category = v);
                    },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contactCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: 'Contact Person'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              enabled: !_submitting,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.danger,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Saving…' : 'Add Vendor'),
        ),
      ],
    );
  }
}
