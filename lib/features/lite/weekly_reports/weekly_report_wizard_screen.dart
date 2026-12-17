import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class WeeklyReportWizardScreen extends StatefulWidget {
  const WeeklyReportWizardScreen({
    super.key,
    required this.persona,
    this.existingReport,
    this.existingReports = const [],
    this.api,
    @visibleForTesting this.uploadAttachment,
  });

  final LitePersona persona;
  final Map<String, dynamic>? existingReport;
  final List<Map<String, dynamic>> existingReports;
  final LiteApi? api;
  final Future<({String id, String url})?> Function({
    required String projectId,
    required String siteId,
    required String fileName,
    required Uint8List bytes,
  })?
  uploadAttachment;

  @override
  State<WeeklyReportWizardScreen> createState() =>
      _WeeklyReportWizardScreenState();
}

class _WeeklyReportWizardScreenState extends State<WeeklyReportWizardScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();

  int _step = 0; // 0..9 (Steps 1..10)
  bool _saving = false;
  bool _loadingSiteData = false;
  bool _uploadingAttachment = false;
  String? _error;

  String? _projectId;
  String? _siteId;
  DateTime _weekStart = _mondayOf(DateTime.now());

  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();

  // Step 2: Work Progress
  final _progressActivityCtrl = TextEditingController();
  final _progressDescCtrl = TextEditingController();
  final _progressZoneCtrl = TextEditingController();
  final _plannedWorkCtrl = TextEditingController();
  final _actualWorkCtrl = TextEditingController();
  final _progressPctCtrl = TextEditingController();
  final _progressUnitCtrl = TextEditingController(text: 'm³');
  final _progressRemarksCtrl = TextEditingController();

  // Step 3: Daily Summaries (Mon..Sun)
  final List<TextEditingController> _dailyCtrls = List.generate(
    7,
    (_) => TextEditingController(),
  );

  // Step 4: Material & Cement Balance
  final _cementOpenCtrl = TextEditingController(text: '0');
  final _cementRecCtrl = TextEditingController(text: '0');
  final _cementUsedCtrl = TextEditingController(text: '0');
  final _materialRemarksCtrl = TextEditingController();

  // Step 5: Labour & Manpower Summary
  final Map<String, int> _tradeManDays = {};
  final _manpowerRemarksCtrl = TextEditingController();

  // Step 6: Attachments (verified backend uploads only)
  final List<({String id, String name, String url})> _attachments = [];

  // Step 7: Quality & Safety
  final _qualityObsCtrl = TextEditingController();
  final _qualityActionsCtrl = TextEditingController();
  final _safetyObsCtrl = TextEditingController();
  final _safetyIncidentsCtrl = TextEditingController();

  // Step 8: Issues, Delays & Risks
  final _issueDescCtrl = TextEditingController();
  final _issueDelayReasonCtrl = TextEditingController();
  final _issueImpactCtrl = TextEditingController();
  final _issueActionCtrl = TextEditingController();

  // Step 9: Next Week Work Plan
  final _nextActivityCtrl = TextEditingController();
  final _nextZoneCtrl = TextEditingController();
  final _nextTargetQtyCtrl = TextEditingController();
  final _nextUnitCtrl = TextEditingController(text: 'm³');
  final _nextMaterialsCtrl = TextEditingController();
  final _nextRemarksCtrl = TextEditingController();

  static DateTime _mondayOf(DateTime d) {
    final base = DateTime(d.year, d.month, d.day);
    return base.subtract(Duration(days: base.weekday - 1));
  }

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 6));
  String get _weekStartStr => _weekStart.toIso8601String().split('T').first;
  String get _weekEndStr => _weekEnd.toIso8601String().split('T').first;
  String get _draftPrefsKey =>
      'iris_wr_draft_${_projectId ?? 'none'}_$_weekStartStr';

  double? get _cementClosing {
    final o = double.tryParse(_cementOpenCtrl.text.trim()) ?? 0;
    final r = double.tryParse(_cementRecCtrl.text.trim()) ?? 0;
    final u = double.tryParse(_cementUsedCtrl.text.trim()) ?? 0;
    return o + r - u;
  }

  static const _stepTitles = [
    '1. Basic Info',
    '2. Work Progress',
    '3. Daily Summary',
    '4. Materials',
    '5. Manpower',
    '6. Photos & Docs',
    '7. Quality & Safety',
    '8. Issues & Delays',
    '9. Next Week Plan',
    '10. Final Review',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initFromContext());
  }

  Future<void> _initFromContext() async {
    final state = context.read<AppState>();
    final ex = widget.existingReport;
    if (ex != null) {
      setState(() {
        _projectId =
            '${ex['project_id'] ?? ex['projectId'] ?? state.selectedProject?.id ?? ''}';
        _siteId = '${ex['site_id'] ?? ex['siteId'] ?? ''}';
        final ws = DateTime.tryParse(
          '${ex['weekStartDate'] ?? ex['week_start'] ?? ''}',
        );
        if (ws != null) _weekStart = _mondayOf(ws);
        _titleCtrl.text = '${ex['title'] ?? ''}';
        _summaryCtrl.text = '${ex['summary'] ?? ''}';
        final sec = ex['sections'];
        if (sec is Map) {
          _applySectionsMap(Map<String, dynamic>.from(sec));
        }
      });
      return;
    }

    if (state.projects.isNotEmpty) {
      final p = state.selectedProject ?? state.projects.first;
      final sites = state.sites.where((s) => s.projectId == p.id).toList();
      setState(() {
        _projectId = p.id;
        _siteId = sites.isNotEmpty ? sites.first.id : null;
        _titleCtrl.text = 'Weekly Report ($_weekStartStr – $_weekEndStr)';
      });
      await _restoreLocalDraft();
    }
  }

  void _applySectionsMap(Map<String, dynamic> sec) {
    _progressActivityCtrl.text = '${sec['progressActivity'] ?? ''}';
    _progressDescCtrl.text = '${sec['progressDescription'] ?? ''}';
    _progressZoneCtrl.text = '${sec['progressZone'] ?? ''}';
    _plannedWorkCtrl.text = '${sec['plannedWork'] ?? ''}';
    _actualWorkCtrl.text = '${sec['actualWork'] ?? ''}';
    _progressPctCtrl.text = '${sec['completionPct'] ?? ''}';
    if ('${sec['progressUnit'] ?? ''}'.isNotEmpty) {
      _progressUnitCtrl.text = '${sec['progressUnit']}';
    }
    _progressRemarksCtrl.text = '${sec['progressRemarks'] ?? ''}';
    final daily = sec['dailySummaries'];
    if (daily is List) {
      for (var i = 0; i < 7 && i < daily.length; i++) {
        _dailyCtrls[i].text = '${daily[i] ?? ''}';
      }
    }
    _cementOpenCtrl.text = '${sec['cementOpening'] ?? '0'}';
    _cementRecCtrl.text = '${sec['cementReceived'] ?? '0'}';
    _cementUsedCtrl.text = '${sec['cementUsed'] ?? '0'}';
    _materialRemarksCtrl.text = '${sec['materialRemarks'] ?? ''}';
    _manpowerRemarksCtrl.text = '${sec['manpowerRemarks'] ?? ''}';
    _qualityObsCtrl.text = '${sec['qualityObservations'] ?? ''}';
    _qualityActionsCtrl.text = '${sec['qualityActions'] ?? ''}';
    _safetyObsCtrl.text = '${sec['safetyObservations'] ?? ''}';
    _safetyIncidentsCtrl.text = '${sec['safetyIncidents'] ?? ''}';
    _issueDescCtrl.text = '${sec['issueDescription'] ?? ''}';
    _issueDelayReasonCtrl.text = '${sec['issueDelayReason'] ?? ''}';
    _issueImpactCtrl.text = '${sec['issueImpact'] ?? ''}';
    _issueActionCtrl.text = '${sec['issueAction'] ?? ''}';
    _nextActivityCtrl.text = '${sec['nextActivity'] ?? ''}';
    _nextZoneCtrl.text = '${sec['nextZone'] ?? ''}';
    _nextTargetQtyCtrl.text = '${sec['nextTargetQty'] ?? ''}';
    if ('${sec['nextUnit'] ?? ''}'.isNotEmpty) {
      _nextUnitCtrl.text = '${sec['nextUnit']}';
    }
    _nextMaterialsCtrl.text = '${sec['nextMaterials'] ?? ''}';
    _nextRemarksCtrl.text = '${sec['nextRemarks'] ?? ''}';
  }

  Map<String, dynamic> _collectSectionsMap() => {
    'progressActivity': _progressActivityCtrl.text.trim(),
    'progressDescription': _progressDescCtrl.text.trim(),
    'progressZone': _progressZoneCtrl.text.trim(),
    'plannedWork': _plannedWorkCtrl.text.trim(),
    'actualWork': _actualWorkCtrl.text.trim(),
    'completionPct': _progressPctCtrl.text.trim(),
    'progressUnit': _progressUnitCtrl.text.trim(),
    'progressRemarks': _progressRemarksCtrl.text.trim(),
    'dailySummaries': [for (final c in _dailyCtrls) c.text.trim()],
    'cementOpening': _cementOpenCtrl.text.trim(),
    'cementReceived': _cementRecCtrl.text.trim(),
    'cementUsed': _cementUsedCtrl.text.trim(),
    'materialRemarks': _materialRemarksCtrl.text.trim(),
    'manpowerRemarks': _manpowerRemarksCtrl.text.trim(),
    'qualityObservations': _qualityObsCtrl.text.trim(),
    'qualityActions': _qualityActionsCtrl.text.trim(),
    'safetyObservations': _safetyObsCtrl.text.trim(),
    'safetyIncidents': _safetyIncidentsCtrl.text.trim(),
    'issueDescription': _issueDescCtrl.text.trim(),
    'issueDelayReason': _issueDelayReasonCtrl.text.trim(),
    'issueImpact': _issueImpactCtrl.text.trim(),
    'issueAction': _issueActionCtrl.text.trim(),
    'nextActivity': _nextActivityCtrl.text.trim(),
    'nextZone': _nextZoneCtrl.text.trim(),
    'nextTargetQty': _nextTargetQtyCtrl.text.trim(),
    'nextUnit': _nextUnitCtrl.text.trim(),
    'nextMaterials': _nextMaterialsCtrl.text.trim(),
    'nextRemarks': _nextRemarksCtrl.text.trim(),
  };

  Future<void> _persistLocalDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'title': _titleCtrl.text,
        'summary': _summaryCtrl.text,
        'siteId': _siteId,
        'sections': _collectSectionsMap(),
      };
      await prefs.setString(_draftPrefsKey, jsonEncode(data));
    } catch (_) {}
  }

  Future<void> _restoreLocalDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic> && mounted) {
        setState(() {
          if ('${map['title'] ?? ''}'.isNotEmpty) {
            _titleCtrl.text = '${map['title']}';
          }
          _summaryCtrl.text = '${map['summary'] ?? ''}';
          if (map['sections'] is Map) {
            _applySectionsMap(
              Map<String, dynamic>.from(map['sections'] as Map),
            );
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _clearLocalDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftPrefsKey);
    } catch (_) {}
  }

  Future<void> _loadSiteLogsAndResources() async {
    final siteId = _siteId ?? '';
    if (siteId.isEmpty || _loadingSiteData) return;
    setState(() {
      _loadingSiteData = true;
      _error = null;
    });
    try {
      for (var i = 0; i < 7; i++) {
        final d = _weekStart
            .add(Duration(days: i))
            .toIso8601String()
            .split('T')
            .first;
        final log = await _api.dailyLog(siteId, date: d);
        final work =
            '${log['workSummary'] ?? log['summary'] ?? log['notes'] ?? ''}'
                .trim();
        if (work.isNotEmpty && _dailyCtrls[i].text.trim().isEmpty) {
          _dailyCtrls[i].text = work;
        }
      }
      final cem = await _api.cementRegister(siteId);
      if (cem.isNotEmpty) {
        _cementOpenCtrl.text =
            '${cem['openingBags'] ?? cem['opening_bags'] ?? _cementOpenCtrl.text}';
        _cementRecCtrl.text =
            '${cem['receivedBags'] ?? cem['received_bags'] ?? _cementRecCtrl.text}';
        _cementUsedCtrl.text =
            '${cem['issuedBags'] ?? cem['issued_bags'] ?? _cementUsedCtrl.text}';
      }
      if (widget.persona != LitePersona.designTeam) {
        final hc = await _api.dailyHeadcount(siteId);
        final trades = hc['trades'] ?? hc['tradeCounts'];
        if (trades is Map) {
          _tradeManDays.clear();
          trades.forEach((k, v) {
            final n = v is num ? v.toInt() : (int.tryParse('$v') ?? 0);
            if (n > 0) _tradeManDays['$k'] = n;
          });
        }
      }
      if (!mounted) return;
      setState(() => _loadingSiteData = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingSiteData = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _attachEvidence({required bool fromCamera}) async {
    final projectId = _projectId ?? '';
    final siteId = _siteId ?? '';
    if (projectId.isEmpty || _uploadingAttachment) return;

    Uint8List? bytes;
    String? name;
    if (fromCamera) {
      final shot = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (shot == null) return;
      bytes = await shot.readAsBytes();
      name = shot.name;
    } else {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (picked.isEmpty) return;
      bytes = await picked.first.readAsBytes();
      name = picked.first.name;
    }

    if (bytes.isEmpty) {
      setState(() => _error = 'Selected file is empty.');
      return;
    }
    final validation = ApiService.validateDrawingFileBytes(name, bytes);
    if (!validation.valid) {
      setState(() => _error = validation.error);
      return;
    }

    setState(() {
      _uploadingAttachment = true;
      _error = null;
    });
    try {
      ({String id, String url})? up;
      if (widget.uploadAttachment != null) {
        up = await widget.uploadAttachment!(
          projectId: projectId,
          siteId: siteId,
          fileName: name,
          bytes: bytes,
        );
      } else if (siteId.isNotEmpty) {
        up = await ApiService().uploadSiteMaterialAttachment(
          siteId,
          fileName: name,
          bytes: bytes,
          projectId: projectId,
          category: 'weekly_report',
          title: name,
        );
      } else {
        final doc = await ApiService().uploadProjectDocument(
          projectId,
          title: name,
          documentNumber: 'WR-${DateTime.now().millisecondsSinceEpoch}',
          category: 'Reports',
          revision: 'R0',
          fileName: name,
          bytes: bytes,
        );
        if (doc != null) up = (id: doc.id, url: doc.fileUrl);
      }
      if (up == null) {
        throw const UnknownFailure('Attachment upload failed.');
      }
      if (!mounted) return;
      setState(() {
        _attachments.add((id: up!.id, name: name!, url: up.url));
        _uploadingAttachment = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadingAttachment = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  Future<void> _saveOrSubmit({required bool submit}) async {
    if (_saving) return;
    final projectId = _projectId ?? '';
    final siteId = _siteId ?? '';
    final title = _titleCtrl.text.trim();
    final closing = _cementClosing ?? 0;

    if (projectId.isEmpty || siteId.isEmpty) {
      setState(() => _error = 'Select both Zone and Site before saving.');
      return;
    }
    if (title.isEmpty) {
      setState(() => _error = 'Report Title is required.');
      return;
    }
    if (closing < 0) {
      setState(() => _error = 'Cement closing balance cannot be negative.');
      return;
    }
    if (submit &&
        _summaryCtrl.text.trim().isEmpty &&
        _progressDescCtrl.text.trim().isEmpty) {
      setState(
        () => _error = 'Enter an Executive Summary or Work Progress description before submitting.',
      );
      return;
    }

    if (submit) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Weekly Report Submission'),
          content: Text(
            'Submit "$title" ($_weekStartStr – $_weekEndStr) to backend for review?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final summaryText = _summaryCtrl.text.trim().isNotEmpty
          ? _summaryCtrl.text.trim()
          : _progressDescCtrl.text.trim();
      final payload = <String, dynamic>{
        'siteId': siteId,
        'title': title,
        'summary': summaryText,
        'weekStartDate': _weekStartStr,
        'weekEndDate': _weekEndStr,
        'status': 'draft',
        'sections': _collectSectionsMap(),
        if (_attachments.isNotEmpty)
          'attachments': [
            for (final a in _attachments)
              {'id': a.id, 'name': a.name, 'url': a.url},
          ],
      };

      final existingId =
          '${widget.existingReport?['id'] ?? widget.existingReport?['report_id'] ?? ''}';
      final eventId = LiteOfflineStore.instance.newClientEventId();
      final saved = existingId.isNotEmpty
          ? await _api.updateWeeklyReport(
              projectId,
              existingId,
              payload,
              clientEventId: eventId,
            )
          : await _api.createWeeklyReport(
              projectId,
              payload,
              clientEventId: eventId,
            );

      final reportId = '${saved['id'] ?? saved['report_id'] ?? existingId}';
      if (submit && reportId.isNotEmpty) {
        await _api.submitWeeklyReport(projectId, reportId);
      }
      await _clearLocalDraft();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _progressActivityCtrl.dispose();
    _progressDescCtrl.dispose();
    _progressZoneCtrl.dispose();
    _plannedWorkCtrl.dispose();
    _actualWorkCtrl.dispose();
    _progressPctCtrl.dispose();
    _progressUnitCtrl.dispose();
    _progressRemarksCtrl.dispose();
    for (final c in _dailyCtrls) {
      c.dispose();
    }
    _cementOpenCtrl.dispose();
    _cementRecCtrl.dispose();
    _cementUsedCtrl.dispose();
    _materialRemarksCtrl.dispose();
    _manpowerRemarksCtrl.dispose();
    _qualityObsCtrl.dispose();
    _qualityActionsCtrl.dispose();
    _safetyObsCtrl.dispose();
    _safetyIncidentsCtrl.dispose();
    _issueDescCtrl.dispose();
    _issueDelayReasonCtrl.dispose();
    _issueImpactCtrl.dispose();
    _issueActionCtrl.dispose();
    _nextActivityCtrl.dispose();
    _nextZoneCtrl.dispose();
    _nextTargetQtyCtrl.dispose();
    _nextUnitCtrl.dispose();
    _nextMaterialsCtrl.dispose();
    _nextRemarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final sites = state.sites.where((s) => s.projectId == _projectId).toList();
    final duplicateExists =
        widget.existingReport == null &&
        widget.existingReports.any(
          (r) =>
              '${r['site_id'] ?? r['siteId'] ?? ''}' == (_siteId ?? '') &&
              '${r['weekStartDate'] ?? r['week_start'] ?? ''}' == _weekStartStr,
        );

    return LiteScaffold(
      persona: widget.persona,
      title: 'Step-by-Step Weekly Report',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          IrisPageHeader(
            eyebrow: 'Weekly Reporting',
            title: 'Step-by-Step Weekly Report',
            description:
                'Step ${_step + 1} of ${_stepTitles.length}: ${_stepTitles[_step]}',
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: (_step + 1) / 10.0,
            minHeight: 7,
            backgroundColor: AppColors.primaryLight,
            color: AppColors.primary,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < _stepTitles.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(_stepTitles[i]),
                      selected: _step == i,
                      onSelected: (_) {
                        _persistLocalDraft();
                        setState(() => _step = i);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_step == 0) ...[
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _projectId,
              decoration: const InputDecoration(labelText: 'Zone / Zone *'),
              items: [
                for (final p in projects)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                final nextSites = state.sites
                    .where((s) => s.projectId == v)
                    .toList();
                setState(() {
                  _projectId = v;
                  _siteId = nextSites.isNotEmpty ? nextSites.first.id : null;
                });
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _siteId,
              decoration: const InputDecoration(labelText: 'Site *'),
              items: [
                for (final s in sites)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _siteId = v),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() {
                    _weekStart = _weekStart.subtract(const Duration(days: 7));
                    _titleCtrl.text =
                        'Weekly Report ($_weekStartStr – $_weekEndStr)';
                  }),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    'Week: $_weekStartStr to $_weekEndStr',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _weekStart = _weekStart.add(const Duration(days: 7));
                    _titleCtrl.text =
                        'Weekly Report ($_weekStartStr – $_weekEndStr)';
                  }),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            if (duplicateExists)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Notice: A weekly report already exists for this site and reporting week.',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Report Title *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _summaryCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Executive Summary'),
            ),
            const SizedBox(height: 8),
            Text(
              'Prepared By: ${state.user?.fullName ?? widget.persona.title} · Report Date: ${DateTime.now().toIso8601String().split('T').first}',
              style: AppTokens.caption,
            ),
          ] else if (_step == 1) ...[
            TextField(
              controller: _progressActivityCtrl,
              decoration: const InputDecoration(labelText: 'Work Activity'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _progressDescCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Work Description'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _progressZoneCtrl,
              decoration: const InputDecoration(labelText: 'Location / Zone'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _plannedWorkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Planned Work',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _actualWorkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Actual Completed',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _progressPctCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Completion %',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _progressUnitCtrl,
                    decoration: const InputDecoration(labelText: 'Unit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _progressRemarksCtrl,
              decoration: const InputDecoration(labelText: 'Progress Remarks'),
            ),
          ] else if (_step == 2) ...[
            IrisSecondaryButton(
              label: _loadingSiteData
                  ? 'Loading Daily Logs…'
                  : 'Load Backend Daily Logs (Mon–Sun)',
              icon: Icons.sync_rounded,
              expanded: true,
              onPressed: _loadingSiteData ? null : _loadSiteLogsAndResources,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < 7; i++) ...[
              TextField(
                controller: _dailyCtrls[i],
                decoration: InputDecoration(
                  labelText: DateFormat('EEEE (dd MMM yyyy)')
                      .format(_weekStart.add(Duration(days: i))),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ] else if (_step == 3) ...[
            TextField(
              controller: _cementOpenCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Cement Opening Balance (bags)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _cementRecCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Received Quantity (bags)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _cementUsedCtrl,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Used Quantity (bags)',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Closing Balance (Opening + Received − Used): ${_cementClosing?.toStringAsFixed(1) ?? "—"} bags',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: (_cementClosing ?? 0) < 0
                    ? AppColors.danger
                    : AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _materialRemarksCtrl,
              decoration: const InputDecoration(labelText: 'Material Remarks'),
            ),
          ] else if (_step == 4) ...[
            if (_tradeManDays.isEmpty)
              const Text(
                'No headcount records loaded yet. Use Step 3 "Load Backend Daily Logs" to fetch site trade totals (no worker PII exposed).',
                style: AppTokens.caption,
              )
            else
              for (final e in _tradeManDays.entries)
                ListTile(
                  dense: true,
                  title: Text(e.key),
                  trailing: Text('${e.value} man-days'),
                ),
            const SizedBox(height: 8),
            TextField(
              controller: _manpowerRemarksCtrl,
              decoration: const InputDecoration(labelText: 'Manpower Remarks'),
            ),
          ] else if (_step == 5) ...[
            Wrap(
              spacing: 8,
              children: [
                IrisSecondaryButton(
                  label: 'Capture Site Photo',
                  icon: Icons.camera_alt_outlined,
                  onPressed: _uploadingAttachment
                      ? null
                      : () => _attachEvidence(fromCamera: true),
                ),
                IrisSecondaryButton(
                  label: 'Attach Photo / PDF',
                  icon: Icons.attach_file_rounded,
                  onPressed: _uploadingAttachment
                      ? null
                      : () => _attachEvidence(fromCamera: false),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < _attachments.length; i++)
              ListTile(
                dense: true,
                title: Text(_attachments[i].name),
                subtitle: Text(_attachments[i].id, style: AppTokens.caption),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => setState(() => _attachments.removeAt(i)),
                ),
              ),
          ] else if (_step == 6) ...[
            TextField(
              controller: _qualityObsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Quality Inspections & Observations',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qualityActionsCtrl,
              decoration: const InputDecoration(
                labelText: 'Quality Corrective Actions',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _safetyObsCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Safety Inspections & Observations',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _safetyIncidentsCtrl,
              decoration: const InputDecoration(
                labelText: 'Safety Incidents (if any)',
              ),
            ),
          ] else if (_step == 7) ...[
            TextField(
              controller: _issueDescCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Issue Description'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _issueDelayReasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason for Delay'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _issueImpactCtrl,
              decoration: const InputDecoration(labelText: 'Schedule Impact'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _issueActionCtrl,
              decoration: const InputDecoration(labelText: 'Corrective Action'),
            ),
          ] else if (_step == 8) ...[
            TextField(
              controller: _nextActivityCtrl,
              decoration: const InputDecoration(
                labelText: 'Planned Next Week Activity',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nextZoneCtrl,
              decoration: const InputDecoration(labelText: 'Location / Zone'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nextTargetQtyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Target Quantity',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _nextUnitCtrl,
                    decoration: const InputDecoration(labelText: 'Unit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nextMaterialsCtrl,
              decoration: const InputDecoration(
                labelText: 'Required Materials',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nextRemarksCtrl,
              decoration: const InputDecoration(labelText: 'Next Week Remarks'),
            ),
          ] else ...[
            const Text('Final Report Review', style: AppTokens.h2),
            const SizedBox(height: 8),
            _ReviewRow(
              '1. Title & Week',
              '${_titleCtrl.text} ($_weekStartStr – $_weekEndStr)',
              () => setState(() => _step = 0),
            ),
            _ReviewRow(
              '2. Progress',
              _progressActivityCtrl.text.isEmpty
                  ? 'Not entered'
                  : _progressActivityCtrl.text,
              () => setState(() => _step = 1),
            ),
            _ReviewRow(
              '3. Daily Logs',
              '${_dailyCtrls.where((c) => c.text.trim().isNotEmpty).length}/7 days filled',
              () => setState(() => _step = 2),
            ),
            _ReviewRow(
              '4. Cement Closing',
              '${_cementClosing?.toStringAsFixed(1) ?? "—"} bags',
              () => setState(() => _step = 3),
            ),
            _ReviewRow(
              '5. Manpower',
              '${_tradeManDays.length} active trades',
              () => setState(() => _step = 4),
            ),
            _ReviewRow(
              '6. Attachments',
              '${_attachments.length} uploaded files',
              () => setState(() => _step = 5),
            ),
            _ReviewRow(
              '7. Quality & Safety',
              _qualityObsCtrl.text.isEmpty
                  ? 'Not entered'
                  : _qualityObsCtrl.text,
              () => setState(() => _step = 6),
            ),
            _ReviewRow(
              '8. Issues & Delays',
              _issueDescCtrl.text.isEmpty
                  ? 'None recorded'
                  : _issueDescCtrl.text,
              () => setState(() => _step = 7),
            ),
            _ReviewRow(
              '9. Next Week Plan',
              _nextActivityCtrl.text.isEmpty
                  ? 'Not entered'
                  : _nextActivityCtrl.text,
              () => setState(() => _step = 8),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              if (_step > 0)
                IrisSecondaryButton(
                  label: 'Previous',
                  onPressed: () {
                    _persistLocalDraft();
                    setState(() => _step--);
                  },
                ),
              if (_step > 0) const SizedBox(width: 8),
              if (_step < 9)
                Expanded(
                  child: IrisPrimaryButton(
                    label: 'Next Step',
                    expanded: true,
                    onPressed: () {
                      _persistLocalDraft();
                      setState(() => _step++);
                    },
                  ),
                )
              else ...[
                Expanded(
                  child: IrisSecondaryButton(
                    label: 'Save Draft',
                    expanded: true,
                    onPressed: _saving
                        ? null
                        : () => _saveOrSubmit(submit: false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: IrisPrimaryButton(
                    label: _saving ? 'Submitting…' : 'Submit Report',
                    expanded: true,
                    onPressed: _saving
                        ? null
                        : () => _saveOrSubmit(submit: true),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow(this.label, this.value, this.onEdit);
  final String label;
  final String value;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(value),
      trailing: TextButton(onPressed: onEdit, child: const Text('Edit')),
    );
  }
}
