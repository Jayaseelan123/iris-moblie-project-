import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/offline/lite_sync_service.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class LiteHeadcountScreen extends StatefulWidget {
  const LiteHeadcountScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteHeadcountScreen> createState() => _LiteHeadcountScreenState();
}

class _LiteHeadcountScreenState extends State<LiteHeadcountScreen> {
  final _api = LiteApi();
  final _store = LiteOfflineStore.instance;
  final _sync = LiteSyncService();
  final _controllers = <String, TextEditingController>{
    for (final trade in LiteHeadcountTrades.trades)
      trade: TextEditingController(text: '0'),
  };

  SiteItem? _site;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _statusNote;
  String? _clientEventId;

  @override
  void initState() {
    super.initState();
    assert(
      LiteHeadcountTrades.trades.length == LiteHeadcountTrades.requiredCount,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final sites = context.read<AppState>().sites;
    setState(() {
      _site = sites.isNotEmpty ? sites.first : null;
    });
    await _load();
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
        final data = await _api.dailyHeadcount(site.id);
        _applyTrades(data['trades'] ?? data['trade_counts'] ?? data['counts']);
      } else {
        final draft = await _store.headcountDraft(site.id);
        if (draft != null) {
          _applyTrades(draft['trades']);
          _clientEventId = draft['clientEventId']?.toString();
          _statusNote = 'Offline draft loaded. Will sync when online.';
        }
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      final draft = await _store.headcountDraft(site.id);
      if (draft != null) {
        _applyTrades(draft['trades']);
        _clientEventId = draft['clientEventId']?.toString();
        if (!mounted) return;
        setState(() {
          _loading = false;
          _statusNote = 'Showing offline draft after load failure.';
          _error = null;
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

  void _applyTrades(Object? trades) {
    if (trades is! Map) return;
    for (final trade in LiteHeadcountTrades.trades) {
      final value =
          trades[trade] ??
          trades[trade.toLowerCase()] ??
          trades[trade.replaceAll(' ', '_').toLowerCase()];
      _controllers[trade]!.text = '${value ?? 0}';
    }
  }

  Future<void> _save() async {
    final site = _site;
    if (site == null) return;
    final trades = <String, int>{};
    for (final trade in LiteHeadcountTrades.trades) {
      final raw = _controllers[trade]!.text.trim();
      final value = int.tryParse(raw);
      if (value == null || value < 0) {
        setState(
          () =>
              _error = 'Each trade count must be a non-negative whole number.',
        );
        return;
      }
      trades[trade] = value;
    }
    if (trades.length != LiteHeadcountTrades.requiredCount) {
      setState(() => _error = 'Headcount must include exactly 14 trades.');
      return;
    }

    final eventId = _clientEventId ?? _store.newClientEventId();
    _clientEventId = eventId;
    final date = DateTime.now().toIso8601String().split('T').first;
    final body = <String, dynamic>{
      'trades': trades,
      'date': date,
      'siteId': site.id,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };

    setState(() {
      _saving = true;
      _error = null;
      _statusNote = null;
    });

    await _store.saveHeadcountDraft(site.id, body);

    final online = await NetworkMonitor().checkOnline();
    if (!online) {
      await _store.enqueue(
        LiteOutboxEntry(
          id: eventId,
          kind: LiteOutboxKind.headcount,
          clientEventId: eventId,
          endpoint: '/sites/${Uri.encodeComponent(site.id)}/daily-headcount',
          method: 'PUT',
          body: body,
          createdAt: DateTime.now().toUtc(),
          localUpdatedAt: DateTime.now().toUtc(),
          status: LiteOutboxStatus.pending,
        ),
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusNote = 'Pending sync — headcount queued offline.';
      });
      return;
    }

    try {
      await _api.putDailyHeadcount(site.id, body, clientEventId: eventId);
      final refreshed = await _api.dailyHeadcount(site.id);
      _applyTrades(
        refreshed['trades'] ?? refreshed['trade_counts'] ?? refreshed['counts'],
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusNote = 'Completed — saved to server.';
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Headcount saved.')));
    } on AppFailure catch (e) {
      if (e is NetworkFailure) {
        await _store.enqueue(
          LiteOutboxEntry(
            id: eventId,
            kind: LiteOutboxKind.headcount,
            clientEventId: eventId,
            endpoint: '/sites/${Uri.encodeComponent(site.id)}/daily-headcount',
            method: 'PUT',
            body: body,
            createdAt: DateTime.now().toUtc(),
            localUpdatedAt: DateTime.now().toUtc(),
          ),
        );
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
      title: 'Daily Headcount',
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
                  title: 'Daily Headcount',
                  description:
                      'Enter trade-wise headcount only. Do not collect worker names or personal information.',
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
                            for (final c in _controllers.values) {
                              c.text = '0';
                            }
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
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 12),
                      for (final trade in LiteHeadcountTrades.trades) ...[
                        TextField(
                          controller: _controllers[trade],
                          enabled: !_saving,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: trade,
                            suffixText: 'workers',
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      IrisPrimaryButton(
                        label: _saving ? 'Saving…' : 'Save headcount',
                        expanded: true,
                        onPressed: _saving ? null : _save,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
