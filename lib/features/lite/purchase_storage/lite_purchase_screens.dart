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
    @visibleForTesting this.service,
    @visibleForTesting this.api,
  });

  final LitePersona persona;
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
  String _statusFilter = 'all';
  String _projectFilter = 'all';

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
      if (!mounted) return;
      setState(() {
        _all = res.records;
        _poDisabled = res.purchaseOrdersDisabled;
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

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<AppState>().projects;
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _all.where((r) {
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
                const IrisPageHeader(
                  title: 'Purchase Management',
                  description:
                      'Track purchase records, approvals, and authorized spend by zone.',
                ),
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
                if (filtered.isEmpty)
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
