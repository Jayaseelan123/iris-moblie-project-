import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/messaging/iris_messages.dart';
import '../../../core/messaging/iris_messenger.dart';
import '../../../core/models/models.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/offline/lite_sync_service.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class LiteCementScreen extends StatefulWidget {
  const LiteCementScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteCementScreen> createState() => _LiteCementScreenState();
}

class _LiteCementScreenState extends State<LiteCementScreen> {
  final _api = LiteApi();
  final _store = LiteOfflineStore.instance;
  final _sync = LiteSyncService();
  final _opening = TextEditingController(text: '0');
  final _received = TextEditingController(text: '0');
  final _used = TextEditingController(text: '0');

  SiteItem? _site;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _statusNote;
  String? _clientEventId;

  double get _openingVal => double.tryParse(_opening.text.trim()) ?? double.nan;
  double get _receivedVal => double.tryParse(_received.text.trim()) ?? double.nan;
  double get _usedVal => double.tryParse(_used.text.trim()) ?? double.nan;
  double get _closing => _openingVal + _receivedVal - _usedVal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final sites = context.read<AppState>().sites;
      setState(() => _site = sites.isNotEmpty ? sites.first : null);
      _load();
    });
  }

  @override
  void dispose() {
    _opening.dispose();
    _received.dispose();
    _used.dispose();
    super.dispose();
  }

  void _apply(Map<String, dynamic> data) {
    _opening.text =
        '${data['opening'] ?? data['opening_balance'] ?? data['openingBalance'] ?? 0}';
    _received.text =
        '${data['received'] ?? data['received_qty'] ?? data['receivedQty'] ?? 0}';
    _used.text = '${data['used'] ?? data['used_qty'] ?? data['usedQty'] ?? 0}';
  }

  Future<void> _load() async {
    final site = _site;
    if (site == null) {
      setState(() {
        _loading = false;
        _error = 'No assigned site available.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _statusNote = null;
    });
    try {
      final online = await NetworkMonitor().checkOnline();
      if (online) {
        final data = await _api.cementRegister(site.id);
        _apply(data);
      } else {
        final draft = await _store.cementDraft(site.id);
        if (draft != null) {
          _apply(draft);
          _clientEventId = draft['clientEventId']?.toString();
          _statusNote = 'Offline draft loaded. Will sync when online.';
        }
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      final draft = await _store.cementDraft(site.id);
      if (draft != null) {
        _apply(draft);
        if (!mounted) return;
        setState(() {
          _loading = false;
          _statusNote = 'Showing offline draft after load failure.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _save() async {
    final site = _site;
    if (site == null) return;
    if (_openingVal.isNaN || _receivedVal.isNaN || _usedVal.isNaN) {
      setState(() => _error = 'Opening, received, and used must be valid numbers.');
      return;
    }
    if (_openingVal < 0 || _receivedVal < 0 || _usedVal < 0) {
      setState(() => _error = 'Quantities cannot be negative.');
      return;
    }
    if (_closing < 0) {
      setState(() {
        _error = IrisMessages.negativeClosingStock;
      });
      return;
    }

    final eventId = _clientEventId ?? _store.newClientEventId();
    _clientEventId = eventId;
    final body = <String, dynamic>{
      'opening': _openingVal,
      'received': _receivedVal,
      'used': _usedVal,
      'closing': _closing,
      'date': DateTime.now().toIso8601String().split('T').first,
      'siteId': site.id,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };

    setState(() {
      _saving = true;
      _error = null;
      _statusNote = null;
    });
    await _store.saveCementDraft(site.id, body);

    final online = await NetworkMonitor().checkOnline();
    if (!online) {
      await _store.enqueue(LiteOutboxEntry(
        id: eventId,
        kind: LiteOutboxKind.cement,
        clientEventId: eventId,
        endpoint: '/sites/${Uri.encodeComponent(site.id)}/cement-register',
        method: 'PUT',
        body: body,
        createdAt: DateTime.now().toUtc(),
        localUpdatedAt: DateTime.now().toUtc(),
      ));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusNote = 'Pending sync — cement entry queued offline.';
      });
      return;
    }

    try {
      await _api.putCementRegister(site.id, body, clientEventId: eventId);
      final refreshed = await _api.cementRegister(site.id);
      _apply(refreshed);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusNote = 'Completed — saved values refreshed from server.';
      });
      IrisMessenger.success(
        context,
        IrisMessages.roleSuccess(widget.persona, 'cement'),
      );
    } on AppFailure catch (e) {
      if (e is NetworkFailure) {
        await _store.enqueue(LiteOutboxEntry(
          id: eventId,
          kind: LiteOutboxKind.cement,
          clientEventId: eventId,
          endpoint: '/sites/${Uri.encodeComponent(site.id)}/cement-register',
          method: 'PUT',
          body: body,
          createdAt: DateTime.now().toUtc(),
          localUpdatedAt: DateTime.now().toUtc(),
        ));
        if (!mounted) return;
        setState(() {
          _saving = false;
          _statusNote = 'Pending sync — network failed, queued for retry.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.userMessage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sites = context.watch<AppState>().sites;

    return LiteScaffold(
      persona: widget.persona,
      title: 'Cement Register',
      onRefresh: () async {
        await _sync.flush();
        await _load();
      },
      body: _loading
          ? const LiteStateView.loading()
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                const IrisPageHeader(
                  title: 'Cement Register',
                  description:
                      'Track opening, received, used, and closing cement balance by site.',
                ),
                const SizedBox(height: 14),
                IrisModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: _site?.id,
                        decoration: const InputDecoration(labelText: 'Site'),
                        items: [
                          for (final s in sites)
                            DropdownMenuItem(value: s.id, child: Text(s.name)),
                        ],
                        onChanged: (id) {
                          SiteItem? match;
                          for (final s in sites) {
                            if (s.id == id) match = s;
                          }
                          setState(() {
                            _site = match;
                            _clientEventId = null;
                          });
                          _load();
                        },
                      ),
                      if (_statusNote != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _statusNote!,
                          style: const TextStyle(
                            color: AppColors.info,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _opening,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Opening'),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _received,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            const InputDecoration(labelText: 'Received'),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _used,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Used'),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: (!_closing.isNaN && _closing < 0)
                              ? AppColors.dangerBg
                              : AppColors.primaryLight,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusMd),
                        ),
                        child: Text(
                          _closing.isNaN
                              ? 'Closing = Opening + Received − Used'
                              : 'Closing = Opening + Received − Used\nClosing balance: ${_closing.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: (!_closing.isNaN && _closing < 0)
                                ? AppColors.danger
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 14),
                      IrisPrimaryButton(
                        label: _saving ? 'Saving…' : 'Save cement register',
                        expanded: true,
                        onPressed: _saving || _closing.isNaN || _closing < 0
                            ? null
                            : _save,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
