import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/auth/rbac_permissions.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../trade_bills/trade_bill_workflow_screens.dart';

class _TradeFilterOption {
  const _TradeFilterOption({
    required this.id,
    required this.label,
    required this.aliases,
  });

  final String id;
  final String label;
  final List<String> aliases;
}

const List<_TradeFilterOption> _kTradeFilters = [
  _TradeFilterOption(id: 'all', label: 'All Trades', aliases: ['all']),
  _TradeFilterOption(
    id: 'shuttering_formwork',
    label: 'Shuttering / Formwork',
    aliases: [
      'shuttering_formwork',
      'shuttering / formwork',
      'shuttering',
      'formwork',
    ],
  ),
  _TradeFilterOption(
    id: 'procurement_materials',
    label: 'Procurement / Materials',
    aliases: [
      'procurement_materials',
      'procurement / materials',
      'procurement',
      'materials',
    ],
  ),
  _TradeFilterOption(
    id: 'ceiling_plastering',
    label: 'Ceiling Plastering',
    aliases: ['ceiling_plastering', 'ceiling plastering'],
  ),
  _TradeFilterOption(
    id: 'wall_plastering',
    label: 'Wall Plastering',
    aliases: ['wall_plastering', 'wall plastering'],
  ),
  _TradeFilterOption(
    id: 'waterproofing_tile_laying',
    label: 'Waterproofing / Tile Laying',
    aliases: [
      'waterproofing_tile_laying',
      'waterproofing / tile laying',
      'waterproofing',
      'tile_laying',
      'tile laying',
    ],
  ),
];

const List<({String id, String label})> _kBackendTradeCategories = [
  (id: 'shuttering', label: 'Shuttering / Formwork'),
  (id: 'procurement', label: 'Procurement / Materials'),
  (id: 'ceiling_plastering', label: 'Ceiling Plastering'),
  (id: 'wall_plastering', label: 'Wall Plastering'),
  (id: 'waterproofing', label: 'Waterproofing'),
  (id: 'tile_laying', label: 'Tile Laying'),
];

class LiteTradeBillsScreen extends StatefulWidget {
  const LiteTradeBillsScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialBills,
    @visibleForTesting this.api,
  });

  final LitePersona persona;
  final List<Map<String, dynamic>>? initialBills;
  final LiteApi? api;

  @override
  State<LiteTradeBillsScreen> createState() => _LiteTradeBillsScreenState();
}

class _LiteTradeBillsScreenState extends State<LiteTradeBillsScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _actionError;
  List<Map<String, dynamic>> _bills = const [];
  String _selectedFilterId = 'all';
  String? _lastProjectId;

  bool get _isOrgAdmin => widget.persona == LitePersona.organizationAdmin;

  bool get _canDecide =>
      widget.persona == LitePersona.accountsManager ||
      widget.persona == LitePersona.organizationAdmin;

  bool get _canDraft =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.projectManager ||
      widget.persona == LitePersona.accountsManager;

  @override
  void initState() {
    super.initState();
    if (!widget.persona.canAccessFinance) {
      _loading = false;
      _error = 'Trade Bills are not available for your role.';
      _bills = const [];
      return;
    }
    if (widget.initialBills != null) {
      _bills = List<Map<String, dynamic>>.from(widget.initialBills!);
      _loading = false;
    } else {
      _load();
    }
  }

  Project? _activeProject(AppState state) {
    if (state.projects.isEmpty) return null;
    final selected = state.selectedProject;
    if (selected != null && state.projects.any((p) => p.id == selected.id)) {
      return selected;
    }
    return state.projects.first;
  }

  Future<void> _load() async {
    if (!widget.persona.canAccessFinance) {
      setState(() {
        _loading = false;
        _error = 'Trade Bills are not available for your role.';
        _bills = const [];
      });
      return;
    }
    if (widget.persona == LitePersona.projectManager) {
      final state = context.read<AppState>();
      final financeAuthorized =
          state.hasPermission(AppPermission.financeBudgetView) ||
          state.hasPermission(AppPermission.financeInvoiceCreate) ||
          state.hasPermission(AppPermission.financeInvoiceReview) ||
          state.hasPermission(AppPermission.financeInvoiceApprove);
      if (!financeAuthorized) {
        setState(() {
          _loading = false;
          _error = 'Trade Bills are not authorized for this Zone Manager.';
          _bills = const [];
        });
        return;
      }
    }
    setState(() {
      _loading = true;
      _error = null;
      _actionError = null;
    });
    try {
      final state = context.read<AppState>();
      if (state.projects.isEmpty && widget.initialBills == null) {
        try {
          await state.fetchLiveData(silent: true, liteOnly: true);
        } catch (_) {}
      }
      final projects = state.projects;
      final all = <Map<String, dynamic>>[];

      if (_isOrgAdmin) {
        final activeProj = _activeProject(state);
        if (activeProj != null) {
          _lastProjectId = activeProj.id;
          final rows = await _api.tradeBills(activeProj.id);
          for (final row in rows) {
            all.add({
              ...row,
              'project_id': row['project_id'] ?? activeProj.id,
              'project_name': row['project_name'] ?? activeProj.name,
            });
          }
        }
      } else {
        for (final project in projects.take(8)) {
          final rows = await _api.tradeBills(project.id);
          for (final row in rows) {
            all.add({
              ...row,
              'project_id': row['project_id'] ?? project.id,
              'project_name': row['project_name'] ?? project.name,
            });
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _bills = all;
        _loading = false;
      });
    } on AppFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.userMessage;
        if (e is ForbiddenFinancialAccessFailure) {
          _bills = const [];
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  double _billAmount(Map<String, dynamic> bill) {
    final raw =
        bill['amount'] ??
        bill['totalAmount'] ??
        bill['total_amount'] ??
        bill['total'] ??
        bill['grandTotal'] ??
        bill['grand_total'] ??
        bill['billAmount'] ??
        bill['bill_amount'] ??
        0;
    if (raw is num) return raw.toDouble();
    return (num.tryParse('$raw'.replaceAll(',', '').trim()) ?? 0).toDouble();
  }

  String _billStatus(Map<String, dynamic> bill) =>
      '${bill['status'] ?? bill['decision'] ?? ''}'.trim().toLowerCase();

  String _paymentStatus(Map<String, dynamic> bill) =>
      '${bill['payment_status'] ?? bill['paymentStatus'] ?? ''}'
          .trim()
          .toLowerCase();

  String _billUtr(Map<String, dynamic> bill) =>
      '${bill['utr'] ?? bill['utr_number'] ?? bill['utrNumber'] ?? bill['payment_reference'] ?? bill['paymentReference'] ?? ''}'
          .trim();

  bool _isSettled(Map<String, dynamic> bill) {
    final st = _billStatus(bill);
    final pst = _paymentStatus(bill);
    return st == 'paid' || st == 'settled' || pst == 'paid' || pst == 'settled';
  }

  bool _isApprovedUnpaid(Map<String, dynamic> bill) {
    final st = _billStatus(bill);
    return st == 'approved' && !_isSettled(bill);
  }

  bool _isPendingApproval(Map<String, dynamic> bill) {
    final st = _billStatus(bill);
    return st == 'submitted' || st == 'pending' || st == 'pending_approval';
  }

  String _formatInr(double amount) {
    final hasFraction = (amount - amount.truncateToDouble()).abs() >= 0.005;
    final fmt = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: hasFraction ? 2 : 0,
    );
    return fmt.format(amount);
  }

  bool _matchesSelectedFilter(Map<String, dynamic> bill) {
    if (_selectedFilterId == 'all') return true;
    final filter = _kTradeFilters.firstWhere((f) => f.id == _selectedFilterId);
    final rawCat =
        '${bill['trade_category'] ?? bill['tradeCategory'] ?? bill['category'] ?? bill['trade'] ?? ''}'
            .trim()
            .toLowerCase();
    if (rawCat.isEmpty) return false;
    return filter.aliases.any((a) => rawCat == a || rawCat.contains(a));
  }

  Future<void> _submitTradeBill({
    required String projectId,
    required String partyName,
    required String title,
    required double amount,
    required String tradeCategory,
    required String description,
    required String successMessage,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      await _api.createTradeBill(projectId, {
        'partyName': partyName,
        'title': title,
        'amount': amount,
        'baseAmount': amount,
        'tradeCategory': tradeCategory,
        'description': description,
        'billDate': DateTime.now().toIso8601String().split('T').first,
        'status': 'draft',
      }, clientEventId: eventId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionError = AppFailure.fromAny(e).userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openNewTradeBillDialog() async {
    if (_busy || !_canDraft) return;
    final state = context.read<AppState>();
    final project = _activeProject(state);
    if (project == null) {
      setState(() => _actionError = 'No active Zone available.');
      return;
    }

    final draft = await showDialog<_TradeBillFormResult>(
      context: context,
      builder: (_) => _TradeBillFormDialog(
        dialogTitle: 'New Trade Bill',
        submitLabel: 'Create Bill',
        projectName: project.name,
      ),
    );
    if (draft == null) return;

    await _submitTradeBill(
      projectId: project.id,
      partyName: draft.partyName,
      title: draft.title,
      amount: draft.amount,
      tradeCategory: draft.tradeCategory,
      description: draft.description,
      successMessage: 'Trade bill created.',
    );
  }

  Future<void> _createDraft() async {
    if (_busy || !_canDraft) return;
    final state = context.read<AppState>();
    final project = _activeProject(state);
    if (project == null) {
      setState(() => _actionError = 'No active Zone available.');
      return;
    }

    final draft = await showDialog<_TradeBillFormResult>(
      context: context,
      builder: (_) => const _TradeBillFormDialog(
        dialogTitle: 'Draft trade bill',
        submitLabel: 'Create',
      ),
    );
    if (draft == null) return;

    await _submitTradeBill(
      projectId: project.id,
      partyName: draft.partyName,
      title: draft.title,
      amount: draft.amount,
      tradeCategory: draft.tradeCategory,
      description: draft.description,
      successMessage: 'Trade bill draft created.',
    );
  }

  Future<void> _decision(
    Map<String, dynamic> bill,
    String action, {
    Map<String, dynamic> extra = const {},
  }) async {
    if (_busy) return;
    final projectId = '${bill['project_id'] ?? ''}';
    final billId = '${bill['id'] ?? bill['bill_id'] ?? ''}';
    if (projectId.isEmpty || billId.isEmpty) {
      setState(() {
        _actionError = 'Bill identifiers missing from server payload.';
        if (!_isOrgAdmin) _error = _actionError;
      });
      return;
    }
    setState(() {
      _busy = true;
      _actionError = null;
      if (!_isOrgAdmin) _error = null;
    });
    try {
      final eventId = LiteOfflineStore.instance.newClientEventId();
      await _api.updateTradeBill(projectId, billId, {
        'action': action,
        'status': action,
        'decision': action,
        ...extra,
      }, clientEventId: eventId);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Trade bill $action confirmed.')));
    } catch (e) {
      if (!mounted) return;
      final msg = AppFailure.fromAny(e).userMessage;
      setState(() {
        _actionError = msg;
        if (!_isOrgAdmin) _error = msg;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordSettlement(Map<String, dynamic> bill) async {
    final utrCtrl = TextEditingController();
    String mode = 'NEFT';
    String? dialogErr;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Record Settlement / UTR'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: mode,
                decoration: const InputDecoration(
                  labelText: 'Payment Mode',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: 'NEFT', child: Text('NEFT')),
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => mode = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: utrCtrl,
                decoration: const InputDecoration(
                  labelText: 'UTR / Payment Reference *',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (dialogErr != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogErr!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (utrCtrl.text.trim().isEmpty) {
                  setDialogState(
                    () => dialogErr = 'UTR or payment reference is required.',
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Confirm Settlement'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _decision(
      bill,
      'settled',
      extra: {
        'payment_status': 'paid',
        'payment_mode': mode,
        'utr': utrCtrl.text.trim(),
        'payment_reference': utrCtrl.text.trim(),
      },
    );
  }

  Future<void> _openReceipt(Map<String, dynamic> bill) async {
    final url = '${bill['receipt_url'] ?? bill['receiptUrl'] ?? ''}';
    if (url.isEmpty) return;
    // Never log private receipt URLs.
    final uri = Uri.tryParse(url);
    if (uri == null) {
      setState(() {
        _actionError = 'Receipt URL is invalid.';
        if (!_isOrgAdmin) _error = _actionError;
      });
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openBillDetails(Map<String, dynamic> bill) {
    final title =
        '${bill['title'] ?? bill['bill_number'] ?? bill['number'] ?? 'Trade bill'}';
    final amount = _formatInr(_billAmount(bill));
    final status = _billStatus(bill);
    final settled = _isSettled(bill);
    final approvedUnpaid = _isApprovedUnpaid(bill);
    final pending = _isPendingApproval(bill);
    final utr = _billUtr(bill);
    final tradeCat =
        '${bill['trade_category'] ?? bill['tradeCategory'] ?? bill['category'] ?? ''}';
    final submittedAt =
        '${bill['submitted_at'] ?? bill['created_at'] ?? bill['createdAt'] ?? ''}';
    final currentUserId = context.read<AppState>().user?.id.trim() ?? '';
    final submittedById =
        '${bill['submitted_by'] ?? bill['submittedBy'] ?? bill['created_by'] ?? bill['createdBy'] ?? ''}'
            .trim();
    final isSelfSubmission =
        currentUserId.isNotEmpty &&
        submittedById.isNotEmpty &&
        currentUserId == submittedById;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(title, style: AppTokens.h2),
              const SizedBox(height: 8),
              if (tradeCat.isNotEmpty) Text('Trade Category: $tradeCat'),
              Text('Amount: $amount'),
              Text(
                'Approval Status: ${status.isEmpty ? '—' : status.toUpperCase()}',
              ),
              Text(
                'Payment Status: ${settled ? 'SETTLED / PAID' : (approvedUnpaid ? 'APPROVED (UNPAID)' : 'NOT SETTLED')}',
              ),
              if (utr.isNotEmpty) Text('UTR / Payment Ref: $utr'),
              if (submittedAt.isNotEmpty) Text('Date: $submittedAt'),
              const SizedBox(height: 8),
              Text(
                '${bill['notes'] ?? bill['description'] ?? bill['summary'] ?? 'No additional details.'}',
                style: AppTokens.caption,
              ),
              const SizedBox(height: 14),
              if (bill['receipt_url'] != null || bill['receiptUrl'] != null)
                FilledButton.tonal(
                  onPressed: () => _openReceipt(bill),
                  child: const Text('View receipt'),
                ),
              if (_canDraft && status == 'draft')
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          _decision(bill, 'submit');
                        },
                  child: const Text('Submit for Accounts Review'),
                ),
              if (_canDecide && pending) ...[
                if (isSelfSubmission)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Self-approval is blocked: a different authorized approver must decide this bill.',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else ...[
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () {
                            Navigator.pop(ctx);
                            _decision(bill, 'approve');
                          },
                    child: const Text('Approve (Checker)'),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () {
                            Navigator.pop(ctx);
                            _decision(bill, 'reject');
                          },
                    child: const Text('Reject'),
                  ),
                ],
              ],
              if (_canDecide && approvedUnpaid)
                FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          _recordSettlement(bill);
                        },
                  child: const Text('Record Settlement / UTR'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.persona.canAccessFinance) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Trade Bills',
        body: LiteStateView.error(
          _error ?? 'Trade Bills are not available for your role.',
        ),
      );
    }
    if (_isOrgAdmin) {
      return _buildOrgAdminTradeBills(context);
    }
    return _buildStandardTradeBills(context);
  }

  Widget _buildOrgAdminTradeBills(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final activeProject = _activeProject(state);

    if (widget.initialBills == null &&
        activeProject != null &&
        _lastProjectId != null &&
        _lastProjectId != activeProject.id &&
        !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    final pendingAmount = _bills
        .where(_isPendingApproval)
        .fold<double>(0, (sum, b) => sum + _billAmount(b));
    final approvedUnpaidAmount = _bills
        .where(_isApprovedUnpaid)
        .fold<double>(0, (sum, b) => sum + _billAmount(b));
    final settledAmount = _bills
        .where(_isSettled)
        .fold<double>(0, (sum, b) => sum + _billAmount(b));
    final filteredBills = _bills.where(_matchesSelectedFilter).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Trade Bills',
      onRefresh: _load,
      actions: [
        if (_canDecide)
          IconButton(
            tooltip: 'Site Approval Queue',
            onPressed: _busy
                ? null
                : () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => SiteApprovalQueueScreen(
                          persona: widget.persona,
                          api: _api,
                        ),
                      ),
                    );
                    await _load();
                  },
            icon: const Icon(Icons.verified_user_outlined),
          ),
        if (_canDraft)
          IconButton(
            tooltip: 'Quick Draft',
            onPressed: _busy ? null : _createDraft,
            icon: const Icon(Icons.note_add_outlined),
          ),
      ],
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _bills.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                // 2. Page Header
                const Text(
                  'PM → Accounts · 6 Trade Categories',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Trade Bills',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Strict financial privacy (hidden from Site Engineers & Design Team) with maker-checker approval and UTR tracking.',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 14),

                // 3. Project Selection & 4. New Trade Bill Action
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (projects.isEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'No active Zone selected',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: _busy ? null : _load,
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Retry'),
                          ),
                        ],
                      )
                    else if (projects.length == 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.folder_outlined,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                activeProject!.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        width: 260,
                        child: DropdownButtonFormField<String>(
                          initialValue: activeProject?.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Zone',
                            border: OutlineInputBorder(),
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: [
                            for (final p in projects)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (projId) {
                            if (projId == null) return;
                            final target = projects.firstWhere(
                              (p) => p.id == projId,
                            );
                            state.selectProject(target);
                            _load();
                          },
                        ),
                      ),
                    if (_canDraft)
                      FilledButton.icon(
                        onPressed: _busy || activeProject == null
                            ? null
                            : _openNewTradeBillDialog,
                        icon: const Icon(Icons.add),
                        label: Text(_busy ? 'Submitting…' : 'New Trade Bill'),
                      ),
                    if (_canDraft)
                      OutlinedButton.icon(
                        onPressed: _busy || activeProject == null
                            ? null
                            : () async {
                                final ok = await Navigator.of(context)
                                    .push<bool>(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            NewTradeBillWithEvidenceScreen(
                                              persona: widget.persona,
                                              api: _api,
                                            ),
                                      ),
                                    );
                                if (ok == true) await _load();
                              },
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Photo & Sign Bill'),
                      ),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              await Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => SiteApprovalQueueScreen(
                                    persona: widget.persona,
                                    api: _api,
                                  ),
                                ),
                              );
                              await _load();
                            },
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: const Text('Site Approval Queue'),
                    ),
                  ],
                ),
                if (_actionError != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      _actionError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // 5. Three Financial Summary Cards
                _FinancialSummaryCard(
                  title: 'Pending Approval',
                  value: _formatInr(pendingAmount),
                  supportingText: 'Submitted by PM · Awaiting Accounts',
                  accentColor: AppColors.amberDark,
                ),
                const SizedBox(height: 10),
                _FinancialSummaryCard(
                  title: 'Approved (Unpaid)',
                  value: _formatInr(approvedUnpaidAmount),
                  supportingText: 'Ready for NEFT / UPI settlement',
                  accentColor: AppColors.info,
                ),
                const SizedBox(height: 10),
                _FinancialSummaryCard(
                  title: 'Settled / Paid',
                  value: _formatInr(settledAmount),
                  supportingText: 'Recorded with UTR / payment ref',
                  accentColor: AppColors.success,
                ),
                const SizedBox(height: 16),

                // 6. Six Trade Category Filters
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final filter in _kTradeFilters)
                      ChoiceChip(
                        label: Text(filter.label),
                        selected: _selectedFilterId == filter.id,
                        onSelected: (_) {
                          setState(() => _selectedFilterId = filter.id);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // 7. Trade Bills List
                if (filteredBills.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'No trade bills recorded in this filter yet.',
                      textAlign: TextAlign.center,
                      style: AppTokens.caption,
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < filteredBills.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildOrgAdminBillCard(filteredBills[i]),
                      ],
                    ],
                  ),
              ],
            ),
    );
  }

  Widget _buildOrgAdminBillCard(Map<String, dynamic> bill) {
    final title =
        '${bill['title'] ?? bill['bill_number'] ?? bill['number'] ?? 'Trade bill'}';
    final amount = _formatInr(_billAmount(bill));
    final status = _billStatus(bill);
    final settled = _isSettled(bill);
    final approvedUnpaid = _isApprovedUnpaid(bill);
    final utr = _billUtr(bill);
    final tradeCat =
        '${bill['trade_category'] ?? bill['tradeCategory'] ?? bill['category'] ?? ''}';

    final statusLabel = settled
        ? 'SETTLED / PAID'
        : approvedUnpaid
        ? 'APPROVED (UNPAID)'
        : (status.isEmpty ? 'DRAFT' : status.toUpperCase());
    final statusColor = settled
        ? AppColors.success
        : approvedUnpaid
        ? AppColors.info
        : (status == 'rejected' ? AppColors.danger : AppColors.amberDark);

    return InkWell(
      onTap: () => _openBillDetails(bill),
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  amount,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                if (tradeCat.isNotEmpty)
                  Text(tradeCat, style: AppTokens.caption),
                if (utr.isNotEmpty) Text('UTR: $utr', style: AppTokens.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandardTradeBills(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Trade Bills',
      onRefresh: _load,
      actions: [
        if (_canDecide)
          IconButton(
            tooltip: 'Site Approval Queue',
            onPressed: _busy
                ? null
                : () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => SiteApprovalQueueScreen(
                          persona: widget.persona,
                          api: _api,
                        ),
                      ),
                    );
                    await _load();
                  },
            icon: const Icon(Icons.verified_user_outlined),
          ),
        if (_canDraft)
          IconButton(
            tooltip: 'Quick Draft',
            onPressed: _busy ? null : _createDraft,
            icon: const Icon(Icons.note_add_outlined),
          ),
      ],
      floatingActionButton: _canDraft
          ? FloatingActionButton.extended(
              heroTag: 'lite_trade_bills_fab',
              onPressed:
                  _busy || _activeProject(context.read<AppState>()) == null
                  ? null
                  : () async {
                      final ok = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => NewTradeBillWithEvidenceScreen(
                            persona: widget.persona,
                            api: _api,
                          ),
                        ),
                      );
                      if (ok == true) await _load();
                    },
              icon: const Icon(Icons.add),
              label: const Text('New Trade Bill'),
            )
          : null,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _bills.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : _bills.isEmpty
          ? const LiteStateView.empty('No trade bills returned.')
          : ListView.separated(
              padding: const EdgeInsets.all(AppTokens.md),
              itemCount: _bills.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final bill = _bills[index];
                final title =
                    '${bill['title'] ?? bill['bill_number'] ?? bill['number'] ?? 'Trade bill'}';
                final amount =
                    '${bill['amount'] ?? bill['total'] ?? bill['grand_total'] ?? '—'}';
                final status = '${bill['status'] ?? bill['decision'] ?? '—'}'
                    .toLowerCase();
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${bill['project_name'] ?? ''} · $status',
                    style: AppTokens.caption,
                  ),
                  trailing: Text(
                    amount,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  onTap: () => _openBillDetails(bill),
                );
              },
            ),
    );
  }
}

class _FinancialSummaryCard extends StatelessWidget {
  const _FinancialSummaryCard({
    required this.title,
    required this.value,
    required this.supportingText,
    required this.accentColor,
  });

  final String title;
  final String value;
  final String supportingText;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTokens.caption),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(supportingText, style: AppTokens.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TradeBillFormResult {
  const _TradeBillFormResult({
    required this.partyName,
    required this.title,
    required this.amount,
    required this.tradeCategory,
    required this.description,
  });

  final String partyName;
  final String title;
  final double amount;
  final String tradeCategory;
  final String description;
}

class _TradeBillFormDialog extends StatefulWidget {
  const _TradeBillFormDialog({
    required this.dialogTitle,
    required this.submitLabel,
    this.projectName,
  });

  final String dialogTitle;
  final String submitLabel;
  final String? projectName;

  @override
  State<_TradeBillFormDialog> createState() => _TradeBillFormDialogState();
}

class _TradeBillFormDialogState extends State<_TradeBillFormDialog> {
  final _partyNameCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  String _selectedCategoryId = _kBackendTradeCategories.first.id;
  String? _dialogError;

  @override
  void dispose() {
    _partyNameCtrl.dispose();
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  void _clearErrorOnEdit() {
    if (_dialogError != null) {
      setState(() => _dialogError = null);
    }
  }

  void _submit() {
    final partyName = _partyNameCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    final parsedAmt = double.tryParse(_amountCtrl.text.trim());
    final description = _descriptionCtrl.text.trim();
    if (partyName.isEmpty) {
      setState(() => _dialogError = 'Party / Contractor Name is required.');
      return;
    }
    if (title.isEmpty) {
      setState(() => _dialogError = 'Bill title is required.');
      return;
    }
    if (parsedAmt == null || parsedAmt <= 0) {
      setState(() => _dialogError = 'Enter a valid positive amount.');
      return;
    }
    if (description.isEmpty) {
      setState(() => _dialogError = 'Description is required.');
      return;
    }
    Navigator.of(context).pop(
      _TradeBillFormResult(
        partyName: partyName,
        title: title,
        amount: parsedAmt,
        tradeCategory: _selectedCategoryId,
        description: description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.dialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.projectName != null) ...[
              Text(
                'Zone: ${widget.projectName}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
            ],
            DropdownButtonFormField<String>(
              initialValue: _selectedCategoryId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Trade Category',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final t in _kBackendTradeCategories)
                  DropdownMenuItem(
                    value: t.id,
                    child: Text(t.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedCategoryId = v);
                }
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _partyNameCtrl,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => _clearErrorOnEdit(),
              decoration: const InputDecoration(
                labelText: 'Party / Contractor Name *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearErrorOnEdit(),
              decoration: const InputDecoration(
                labelText: 'Bill Title / Reference *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _clearErrorOnEdit(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount (₹) *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionCtrl,
              maxLines: 2,
              onChanged: (_) => _clearErrorOnEdit(),
              decoration: const InputDecoration(
                labelText: 'Description *',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (_dialogError != null) ...[
              const SizedBox(height: 8),
              Text(
                _dialogError!,
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.submitLabel)),
      ],
    );
  }
}
