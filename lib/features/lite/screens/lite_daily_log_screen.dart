import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_models.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../photos/site_photo_verification_screen.dart';

class LiteDailyLogScreen extends StatefulWidget {
  const LiteDailyLogScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialLog,
    @visibleForTesting this.initialHeadcount,
    @visibleForTesting this.initialCement,
    @visibleForTesting this.api,
    @visibleForTesting this.initialDate,
    @visibleForTesting this.isOnlineOverride,
  });

  final LitePersona persona;
  final Map<String, dynamic>? initialLog;
  final Map<String, dynamic>? initialHeadcount;
  final Map<String, dynamic>? initialCement;
  final LiteApi? api;
  final DateTime? initialDate;
  final bool? isOnlineOverride;

  @override
  State<LiteDailyLogScreen> createState() => _LiteDailyLogScreenState();
}

class _LiteDailyLogScreenState extends State<LiteDailyLogScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  final _store = LiteOfflineStore.instance;

  static DateTime _localDateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  late DateTime _selectedDate = _localDateOnly(widget.initialDate ?? DateTime.now());

  DateTime get _todayLocal => _localDateOnly(DateTime.now());
  String get _selectedDateIso => _isoDate(_selectedDate);
  bool get _isTodaySelected => _selectedDate == _todayLocal;
  String get _formattedSelectedDate =>
      DateFormat('dd MMMM yyyy').format(_selectedDate);
  String _draftKey(String siteId) => '$siteId|$_selectedDateIso';

  final _headcountCtrls = <String, TextEditingController>{
    for (final trade in LiteHeadcountTrades.trades)
      trade: TextEditingController(text: '0'),
  };
  final _openingCtrl = TextEditingController(text: '0');
  final _receivedCtrl = TextEditingController(text: '0');
  final _usedCtrl = TextEditingController(text: '0');

  SiteItem? _site;
  bool _loading = true;
  bool _uploading = false;
  bool _savingHeadcount = false;
  bool _savingCement = false;
  String? _error;
  String? _photoStatus;
  String? _photoError;
  String? _headcountStatus;
  String? _headcountError;
  String? _cementStatus;
  String? _cementError;
  String? _headcountEventId;
  String? _cementEventId;
  Map<String, dynamic> _log = const {};

  bool get _isOrgAdmin => widget.persona == LitePersona.organizationAdmin;
  bool get _readOnly => widget.persona == LitePersona.designTeam;

  int? get _openingInt => int.tryParse(_openingCtrl.text.trim());
  int? get _receivedInt => int.tryParse(_receivedCtrl.text.trim());
  int? get _usedInt => int.tryParse(_usedCtrl.text.trim());
  int? get _closingInt {
    final o = _openingInt;
    final r = _receivedInt;
    final u = _usedInt;
    if (o == null || r == null || u == null) return null;
    return o + r - u;
  }

  @override
  void initState() {
    super.initState();
    assert(
      LiteHeadcountTrades.trades.length == LiteHeadcountTrades.requiredCount,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sites = context.read<AppState>().sites;
      setState(() => _site = sites.isNotEmpty ? sites.first : null);
      if (widget.initialLog != null ||
          widget.initialHeadcount != null ||
          widget.initialCement != null) {
        if (widget.initialLog != null) _log = widget.initialLog!;
        if (widget.initialHeadcount != null) {
          _applyTrades(
            widget.initialHeadcount!['trades'] ??
                widget.initialHeadcount!['trade_counts'] ??
                widget.initialHeadcount!['counts'] ??
                widget.initialHeadcount!,
          );
        }
        if (widget.initialCement != null) {
          _applyCement(widget.initialCement!);
        }
        setState(() => _loading = false);
      } else {
        _load();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _headcountCtrls.values) {
      c.dispose();
    }
    _openingCtrl.dispose();
    _receivedCtrl.dispose();
    _usedCtrl.dispose();
    super.dispose();
  }

  void _applyTrades(Object? trades) {
    if (trades is! Map) return;
    for (final trade in LiteHeadcountTrades.trades) {
      final value =
          trades[trade] ??
          trades[trade.toLowerCase()] ??
          trades[trade.replaceAll(' ', '_').toLowerCase()];
      final parsed = int.tryParse('${value ?? 0}') ?? 0;
      _headcountCtrls[trade]!.text = '${parsed < 0 ? 0 : parsed}';
    }
  }

  void _applyCement(Map<String, dynamic> data) {
    int toInt(dynamic v) =>
        (num.tryParse('${v ?? 0}') ?? 0).round().clamp(0, 1 << 30);
    _openingCtrl.text =
        '${toInt(data['opening'] ?? data['opening_balance'] ?? data['openingBalance'])}';
    _receivedCtrl.text =
        '${toInt(data['received'] ?? data['received_qty'] ?? data['receivedQty'])}';
    _usedCtrl.text =
        '${toInt(data['used'] ?? data['used_qty'] ?? data['usedQty'])}';
  }

  void _resetDateData() {
    _log = const {};
    for (final c in _headcountCtrls.values) {
      c.text = '0';
    }
    _openingCtrl.text = '0';
    _receivedCtrl.text = '0';
    _usedCtrl.text = '0';
    _headcountEventId = null;
    _cementEventId = null;
  }

  Future<void> _selectDate(DateTime next) async {
    final normalized = _localDateOnly(next);
    if (normalized.isAfter(_todayLocal) || normalized == _selectedDate) return;
    setState(() {
      _selectedDate = normalized;
      _resetDateData();
    });
    await _load();
  }

  Future<void> _pickDate() async {
    final today = _todayLocal;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(today) ? today : _selectedDate,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (picked != null && mounted) {
      await _selectDate(picked);
    }
  }

  Future<void> _load() async {
    final site = _site;
    if (site == null) {
      setState(() {
        _loading = false;
        _error = _isOrgAdmin ? null : 'No assigned site available.';
      });
      return;
    }
    final dateIso = _selectedDateIso;
    setState(() {
      _loading = true;
      _error = null;
      _headcountStatus = null;
      _headcountError = null;
      _cementStatus = null;
      _cementError = null;
      _resetDateData();
    });
    try {
      if (_isOrgAdmin) {
        final online =
            widget.isOnlineOverride ?? await NetworkMonitor().checkOnline();
        if (online) {
          final results = await Future.wait([
            _api.dailyLog(site.id, date: dateIso),
            _api.dailyHeadcount(site.id, date: dateIso),
            _api.cementRegister(site.id, date: dateIso),
          ]);
          if (!mounted) return;
          _log = results[0];
          _applyTrades(
            results[1]['trades'] ??
                results[1]['trade_counts'] ??
                results[1]['counts'],
          );
          _applyCement(results[2]);
          setState(() => _loading = false);
        } else {
          final hcDraft = await _store.headcountDraft(_draftKey(site.id));
          final cemDraft = await _store.cementDraft(_draftKey(site.id));
          if (hcDraft != null) {
            _applyTrades(hcDraft['trades']);
            _headcountEventId = hcDraft['clientEventId']?.toString();
            _headcountStatus = 'Offline draft loaded. Will sync when online.';
          }
          if (cemDraft != null) {
            _applyCement(cemDraft);
            _cementEventId = cemDraft['clientEventId']?.toString();
            _cementStatus = 'Offline draft loaded. Will sync when online.';
          }
          if (!mounted) return;
          setState(() {
            _loading = false;
            _error = (hcDraft == null && cemDraft == null)
                ? 'Offline — unable to load daily site logs.'
                : null;
          });
        }
      } else {
        final data = await _api.dailyLog(site.id, date: dateIso);
        if (!mounted) return;
        setState(() {
          _log = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<Position?> _resolveGps() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  Future<void> _capturePhoto() async {
    final site = _site;
    if (site == null || _readOnly || _uploading) return;
    setState(() {
      _uploading = true;
      _photoError = null;
      _photoStatus = null;
      if (!_isOrgAdmin) _error = null;
    });
    try {
      // Live camera only — gallery/file pick is not an authorized proof workflow.
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (shot == null) {
        if (!mounted) return;
        setState(() => _uploading = false);
        return;
      }
      final bytes = await shot.readAsBytes();
      if (bytes.isEmpty) {
        throw const UnknownFailure('Camera capture produced an empty image.');
      }
      final gps = await _resolveGps();
      if (gps == null) {
        throw const UnknownFailure(
          'GPS is required for live site photos. Enable location services and try again.',
        );
      }
      final capturedAt = DateTime.now().toUtc();
      final eventId = LiteOfflineStore.instance.newClientEventId();
      final stampedName =
          'lite_${capturedAt.toIso8601String().replaceAll(':', '')}.jpg';
      final caption =
          'lat=${gps.latitude.toStringAsFixed(6)};lng=${gps.longitude.toStringAsFixed(6)};at=${capturedAt.toIso8601String()}';
      final online = await NetworkMonitor().checkOnline();
      if (!online) {
        if (kIsWeb) {
          throw const NetworkFailure(
            'Photo upload requires network connectivity.',
          );
        }
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/lite_outbox_$eventId.jpg');
        await file.writeAsBytes(bytes, flush: true);
        await LiteOfflineStore.instance.enqueue(
          LiteOutboxEntry(
            id: eventId,
            kind: LiteOutboxKind.photo,
            clientEventId: eventId,
            endpoint: '/sites/${Uri.encodeComponent(site.id)}/photos',
            method: 'POST',
            body: {
              'siteId': site.id,
              'projectId': site.projectId,
              'filePath': file.path,
              'fileName': stampedName,
              'category': 'work_progress',
              'title': 'Daily site photo',
              'caption': caption,
              'latitude': gps.latitude,
              'longitude': gps.longitude,
              'capturedAt': capturedAt.toIso8601String(),
            },
            createdAt: DateTime.now().toUtc(),
            localUpdatedAt: DateTime.now().toUtc(),
          ),
        );
        if (!mounted) return;
        setState(() {
          _uploading = false;
          _photoStatus =
              'Pending sync — live photo queued offline with GPS (${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)}).';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pending sync — photo queued offline with clientEventId.',
            ),
          ),
        );
        return;
      }

      final uploaded = await ApiService().uploadSiteMaterialAttachment(
        site.id,
        fileName: stampedName,
        bytes: bytes,
        projectId: site.projectId.isNotEmpty ? site.projectId : null,
        category: 'work_progress',
        title: 'Daily site photo',
        caption: caption,
        latitude: gps.latitude,
        longitude: gps.longitude,
        capturedAt: capturedAt,
        clientEventId: eventId,
      );
      if (!mounted) return;
      setState(() => _uploading = false);
      if (uploaded == null) {
        final msg =
            ApiService().lastMutationError ??
            'Photo upload failed. GPS/timestamp validation may have rejected it.';
        setState(() {
          _photoError = msg;
          if (!_isOrgAdmin) _error = msg;
        });
        return;
      }
      final gpsLabel =
          '${gps.latitude.toStringAsFixed(5)}, ${gps.longitude.toStringAsFixed(5)}';
      setState(() {
        _photoStatus =
            'Verified & uploaded · GPS $gpsLabel · ${capturedAt.toLocal()}';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Photo uploaded. Timestamp ${capturedAt.toLocal()} · $gpsLabel',
          ),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      final msg = AppFailure.fromAny(e).userMessage;
      setState(() {
        _uploading = false;
        _photoError = msg;
        if (!_isOrgAdmin) _error = msg;
      });
    }
  }

  Future<void> _saveHeadcount() async {
    final site = _site;
    if (site == null || _savingHeadcount) return;
    final trades = <String, int>{};
    for (final trade in LiteHeadcountTrades.trades) {
      final raw = _headcountCtrls[trade]!.text.trim();
      final value = int.tryParse(raw);
      if (value == null || value < 0) {
        setState(() {
          _headcountError = 'Each trade count must be a non-negative whole integer (0 or more).';
        });
        return;
      }
      trades[trade] = value;
    }
    if (trades.length != LiteHeadcountTrades.requiredCount) {
      setState(() {
        _headcountError = 'Headcount must include exactly 14 trades.';
      });
      return;
    }

    final eventId = _headcountEventId ?? _store.newClientEventId();
    _headcountEventId = eventId;
    final date = _selectedDateIso;
    final body = <String, dynamic>{
      'trades': trades,
      'date': date,
      'siteId': site.id,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };

    setState(() {
      _savingHeadcount = true;
      _headcountError = null;
      _headcountStatus = null;
    });

    await _store.saveHeadcountDraft(_draftKey(site.id), body);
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
        _savingHeadcount = false;
        _headcountStatus = 'Pending sync — headcount queued offline.';
      });
      return;
    }

    try {
      await _api.putDailyHeadcount(site.id, body, clientEventId: eventId);
      final refreshed = await _api.dailyHeadcount(site.id, date: date);
      _applyTrades(
        refreshed['trades'] ?? refreshed['trade_counts'] ?? refreshed['counts'],
      );
      if (!mounted) return;
      setState(() {
        _savingHeadcount = false;
        _headcountStatus = 'Saved & verified from server.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('14-trade headcount saved.')),
      );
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
          _savingHeadcount = false;
          _headcountStatus = 'Pending sync — network failed, queued for retry.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _savingHeadcount = false;
        _headcountError = e.userMessage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savingHeadcount = false;
        _headcountError = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _saveCement() async {
    final site = _site;
    if (site == null || _savingCement) return;
    final opening = _openingInt;
    final received = _receivedInt;
    final used = _usedInt;
    if (opening == null || received == null || used == null) {
      setState(() {
        _cementError = 'Opening, received, and used quantities must be valid whole integers.';
      });
      return;
    }
    if (opening < 0 || received < 0 || used < 0) {
      setState(() => _cementError = 'Cement quantities cannot be negative.');
      return;
    }
    final closing = opening + received - used;
    if (closing < 0) {
      setState(() {
        _cementError = 'Closing Stock cannot be negative (Opening + Received − Used must be ≥ 0).';
      });
      return;
    }

    final eventId = _cementEventId ?? _store.newClientEventId();
    _cementEventId = eventId;
    final date = _selectedDateIso;
    final body = <String, dynamic>{
      'opening': opening,
      'received': received,
      'used': used,
      'closing': closing,
      'date': date,
      'siteId': site.id,
      'clientEventId': eventId,
      'client_event_id': eventId,
    };

    setState(() {
      _savingCement = true;
      _cementError = null;
      _cementStatus = null;
    });

    await _store.saveCementDraft(_draftKey(site.id), body);
    final online = await NetworkMonitor().checkOnline();
    if (!online) {
      await _store.enqueue(
        LiteOutboxEntry(
          id: eventId,
          kind: LiteOutboxKind.cement,
          clientEventId: eventId,
          endpoint: '/sites/${Uri.encodeComponent(site.id)}/cement-register',
          method: 'PUT',
          body: body,
          createdAt: DateTime.now().toUtc(),
          localUpdatedAt: DateTime.now().toUtc(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _savingCement = false;
        _cementStatus = 'Pending sync — cement entry queued offline.';
      });
      return;
    }

    try {
      await _api.putCementRegister(site.id, body, clientEventId: eventId);
      final refreshed = await _api.cementRegister(site.id, date: date);
      _applyCement(refreshed);
      if (!mounted) return;
      setState(() {
        _savingCement = false;
        _cementStatus = 'Saved & verified from server.';
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Cement balance saved.')));
    } on AppFailure catch (e) {
      if (e is NetworkFailure) {
        await _store.enqueue(
          LiteOutboxEntry(
            id: eventId,
            kind: LiteOutboxKind.cement,
            clientEventId: eventId,
            endpoint: '/sites/${Uri.encodeComponent(site.id)}/cement-register',
            method: 'PUT',
            body: body,
            createdAt: DateTime.now().toUtc(),
            localUpdatedAt: DateTime.now().toUtc(),
          ),
        );
        if (!mounted) return;
        setState(() {
          _savingCement = false;
          _cementStatus = 'Pending sync — network failed, queued for retry.';
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _savingCement = false;
        _cementError = e.userMessage;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savingCement = false;
        _cementError = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOrgAdmin) {
      return _buildOrgAdminDailyLogs(context);
    }
    return _buildStandardDailyLogs(context);
  }

  Widget _buildOrgAdminDailyLogs(BuildContext context) {
    final state = context.watch<AppState>();
    final sites = state.sites;
    final syncError = state.membershipError;
    if (_site == null && sites.isNotEmpty) {
      _site = sites.first;
    } else if (_site != null && !sites.any((s) => s.id == _site!.id)) {
      _site = sites.isNotEmpty ? sites.first : null;
    }

    final totalHeadcount = _headcountCtrls.values.fold<int>(
      0,
      (sum, c) => sum + (int.tryParse(c.text.trim()) ?? 0),
    );
    final closing = _closingInt;
    final summary =
        '${_log['summary'] ?? _log['notes'] ?? _log['description'] ?? ''}';
    final activities = _log['activities'] ?? _log['items'] ?? _log['entries'];

    return LiteScaffold(
      persona: widget.persona,
      title: 'Daily Site Logs',
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : (sites.isEmpty && syncError != null && syncError.isNotEmpty)
          ? LiteStateView.error(
              syncError,
              onRetry: () => state.fetchLiveData(force: true),
            )
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                const IrisPageHeader(
                  eyebrow: 'Daily Site Verification',
                  title: 'Daily Site Logs',
                  description:
                      'Verify live-camera GPS site photos, 14-trade integer headcounts (zero worker names), and daily cement balance.',
                ),
                const SizedBox(height: 16),

                // 3. Site Availability
                if (sites.isEmpty)
                  IrisEmptyState(
                    message:
                        'No sites available yet. Create a site under Zones first.',
                    icon: Icons.location_off_outlined,
                    actionLabel: 'Go to Zones',
                    onAction: () => LiteNavigator.open(
                      context,
                      persona: widget.persona,
                      module: LiteModule.projects,
                    ),
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    initialValue: _site?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Select Site',
                      border: OutlineInputBorder(),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: [
                      for (final s in sites)
                        DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.projectName.isNotEmpty
                                ? '${s.name} (${s.projectName})'
                                : s.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      final match = sites.where((s) => s.id == id).toList();
                      if (match.isEmpty) return;
                      setState(() => _site = match.first);
                      _load();
                    },
                  ),
                  const SizedBox(height: 12),
                  _DateSelectorCard(
                    formattedDate: _formattedSelectedDate,
                    isToday: _isTodaySelected,
                    onPreviousDay: () => _selectDate(
                      _selectedDate.subtract(const Duration(days: 1)),
                    ),
                    onNextDay: _isTodaySelected
                        ? null
                        : () => _selectDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                    onPickDate: _pickDate,
                  ),
                  const SizedBox(height: 14),
                  if (_error != null) ...[
                    LiteStateView.error(_error!, onRetry: _load),
                    const SizedBox(height: 12),
                  ],

                  // 4. Daily Site Logs Summary
                  IrisModuleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Daily Site Logs', style: AppTokens.h2),
                        const SizedBox(height: 8),
                        Text(
                          summary.trim().isEmpty
                              ? 'No daily log recorded for this site and date yet.'
                              : summary,
                          style: AppTokens.body,
                        ),
                        if (activities is List && activities.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          for (final item in activities)
                            if (item is Map)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${item['title'] ?? item['activity'] ?? item['name'] ?? 'Activity'}',
                                ),
                                subtitle: Text(
                                  '${item['notes'] ?? item['description'] ?? ''}',
                                  style: AppTokens.caption,
                                ),
                              ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DateSelectorCard(
                    formattedDate: _formattedSelectedDate,
                    isToday: _isTodaySelected,
                    onPreviousDay: () => _selectDate(
                      _selectedDate.subtract(const Duration(days: 1)),
                    ),
                    onNextDay: _isTodaySelected
                        ? null
                        : () => _selectDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                    onPickDate: _pickDate,
                  ),
                  const SizedBox(height: 14),

                  // A. Site Photo Verification
                  IrisModuleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Site Photo Verification',
                          style: AppTokens.h2,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Live camera capture only with GPS coordinate verification.',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            IrisPrimaryButton(
                              label: _uploading
                                  ? 'Capturing & Verifying…'
                                  : 'Capture Live-Camera GPS Photo',
                              icon: Icons.photo_camera_outlined,
                              onPressed: _uploading ? null : _capturePhoto,
                            ),
                            IrisSecondaryButton(
                              label: 'Guided Photo Verification',
                              icon: Icons.verified_outlined,
                              onPressed: () async {
                                await Navigator.of(context).push<void>(
                                  MaterialPageRoute<void>(
                                    builder: (_) => SitePhotoVerificationScreen(
                                      persona: widget.persona,
                                      initialProjectId: _site?.projectId,
                                      initialSiteId: _site?.id,
                                    ),
                                  ),
                                );
                                if (mounted) await _load();
                              },
                            ),
                          ],
                        ),
                        if (_photoStatus != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _photoStatus!,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_photoError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _photoError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DateSelectorCard(
                    formattedDate: _formattedSelectedDate,
                    isToday: _isTodaySelected,
                    onPreviousDay: () => _selectDate(
                      _selectedDate.subtract(const Duration(days: 1)),
                    ),
                    onNextDay: _isTodaySelected
                        ? null
                        : () => _selectDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                    onPickDate: _pickDate,
                  ),
                  const SizedBox(height: 14),

                  // B. Daily Trade Headcount (14 trades, integer only, zero worker names)
                  IrisModuleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Daily Trade Headcount',
                                style: AppTokens.h2,
                              ),
                            ),
                            Text(
                              'Total: $totalHeadcount',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '14 backend trade categories · Integer counts only · Zero worker names.',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 12),
                        for (final trade in LiteHeadcountTrades.trades)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    trade,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 96,
                                  child: TextField(
                                    controller: _headcountCtrls[trade],
                                    enabled: !_savingHeadcount,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    textAlign: TextAlign.right,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (_headcountStatus != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _headcountStatus!,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_headcountError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _headcountError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        IrisPrimaryButton(
                          label: _savingHeadcount
                              ? 'Saving Headcount…'
                              : 'Save 14-Trade Headcount',
                          expanded: true,
                          onPressed: _savingHeadcount ? null : _saveHeadcount,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _DateSelectorCard(
                    formattedDate: _formattedSelectedDate,
                    isToday: _isTodaySelected,
                    onPreviousDay: () => _selectDate(
                      _selectedDate.subtract(const Duration(days: 1)),
                    ),
                    onNextDay: _isTodaySelected
                        ? null
                        : () => _selectDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                    onPickDate: _pickDate,
                  ),
                  const SizedBox(height: 14),

                  // C. Daily Cement Balance
                  IrisModuleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Daily Cement Balance', style: AppTokens.h2),
                        const SizedBox(height: 4),
                        const Text(
                          'Closing Stock = Opening Stock + Received − Used',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 12),
                        _CementIntField(
                          label: 'Opening Stock (bags)',
                          controller: _openingCtrl,
                          enabled: !_savingCement,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 8),
                        _CementIntField(
                          label: 'Received (bags)',
                          controller: _receivedCtrl,
                          enabled: !_savingCement,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 8),
                        _CementIntField(
                          label: 'Used (bags)',
                          controller: _usedCtrl,
                          enabled: !_savingCement,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (closing != null && closing < 0)
                                ? AppColors.dangerBg
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (closing != null && closing < 0)
                                  ? AppColors.danger
                                  : AppColors.border,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Closing Stock',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                closing == null ? '—' : '$closing bags',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: (closing != null && closing < 0)
                                      ? AppColors.danger
                                      : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_cementStatus != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _cementStatus!,
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_cementError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _cementError!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        IrisPrimaryButton(
                          label: _savingCement
                              ? 'Saving Cement Balance…'
                              : 'Save Cement Balance',
                          expanded: true,
                          onPressed: _savingCement ? null : _saveCement,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildStandardDailyLogs(BuildContext context) {
    final sites = context.watch<AppState>().sites;
    final summary =
        '${_log['summary'] ?? _log['notes'] ?? _log['description'] ?? ''}';
    final activities = _log['activities'] ?? _log['items'] ?? _log['entries'];
    final title = widget.persona == LitePersona.siteEngineer
        ? 'Daily Site Summary'
        : 'Daily Logs';

    return LiteScaffold(
      persona: widget.persona,
      title: title,
      onRefresh: _load,
      floatingActionButton: _readOnly
          ? null
          : FloatingActionButton.extended(
              heroTag: 'lite_daily_log_fab',
              onPressed: _uploading ? null : _capturePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(_uploading ? 'Uploading…' : 'Live photo'),
            ),
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                IrisPageHeader(
                  title: title,
                  description: 'Site activity summary for the selected day.',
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
                          setState(() => _site = match);
                          _load();
                        },
                      ),
                      const SizedBox(height: 12),
                      _DateSelectorCard(
                        formattedDate: _formattedSelectedDate,
                        isToday: _isTodaySelected,
                        onPreviousDay: () => _selectDate(
                          _selectedDate.subtract(const Duration(days: 1)),
                        ),
                        onNextDay: _isTodaySelected
                            ? null
                            : () => _selectDate(
                                _selectedDate.add(const Duration(days: 1)),
                              ),
                        onPickDate: _pickDate,
                      ),
                      if (_readOnly) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.infoBg,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                          ),
                          child: const Text(
                            'Design Team access is read-only for site updates.',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                  _DateSelectorCard(
                    formattedDate: _formattedSelectedDate,
                    isToday: _isTodaySelected,
                    onPreviousDay: () => _selectDate(
                      _selectedDate.subtract(const Duration(days: 1)),
                    ),
                    onNextDay: _isTodaySelected
                        ? null
                        : () => _selectDate(
                            _selectedDate.add(const Duration(days: 1)),
                          ),
                    onPickDate: _pickDate,
                  ),
                  const SizedBox(height: 14),
                      Text(
                        summary.trim().isEmpty
                            ? 'No daily summary returned for this site/date.'
                            : summary,
                        style: AppTokens.body,
                      ),
                      if (activities is List && activities.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Activities', style: AppTokens.h2),
                        const SizedBox(height: 8),
                        for (final item in activities)
                          if (item is Map)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${item['title'] ?? item['activity'] ?? item['name'] ?? 'Activity'}',
                              ),
                              subtitle: Text(
                                '${item['notes'] ?? item['description'] ?? ''}',
                                style: AppTokens.caption,
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CementIntField extends StatelessWidget {
  const _CementIntField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
    );
  }
}

class _DateSelectorCard extends StatelessWidget {
  const _DateSelectorCard({
    required this.formattedDate,
    required this.isToday,
    required this.onPreviousDay,
    required this.onNextDay,
    required this.onPickDate,
  });

  final String formattedDate;
  final bool isToday;
  final VoidCallback onPreviousDay;
  final VoidCallback? onNextDay;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous day',
            visualDensity: VisualDensity.compact,
            onPressed: onPreviousDay,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onPickDate,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formattedDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isToday ? 'Today · Tap to change date' : 'Tap to change date',
                      style: AppTokens.caption.copyWith(
                        fontSize: 11,
                        color: isToday
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next day',
            visualDensity: VisualDensity.compact,
            onPressed: onNextDay,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
