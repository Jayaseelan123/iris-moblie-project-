import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/models/models.dart';
import '../../../core/models/overview_records.dart';
import '../../../core/network/network_monitor.dart';
import '../../../core/offline/lite_offline_store.dart';
import '../../../core/providers/app_state.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/components/drawing_viewer_sheet.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class LiteDrawingsScreen extends StatefulWidget {
  const LiteDrawingsScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialDrawings,
    @visibleForTesting this.initialVersions,
  });

  final LitePersona persona;
  final List<Map<String, dynamic>>? initialDrawings;
  final Map<String, List<Map<String, dynamic>>>? initialVersions;

  @override
  State<LiteDrawingsScreen> createState() => _LiteDrawingsScreenState();
}

class _LiteDrawingsScreenState extends State<LiteDrawingsScreen> {
  final _api = LiteApi();
  final _store = LiteOfflineStore.instance;
  bool _loading = true;
  bool _uploading = false;
  double _progress = 0;
  String? _error;
  String? _uploadError;
  List<_DrawingRow> _rows = const [];
  _DrawingRow? _selectedRow;
  String? _lastProjectId;
  String _searchQuery = '';
  String _statusFilter = 'All';
  String _categoryFilter = 'All';
  bool _sortNewestFirst = true;

  bool get _isOrgAdmin => widget.persona == LitePersona.organizationAdmin;

  bool get _canUpload =>
      widget.persona == LitePersona.organizationAdmin ||
      widget.persona == LitePersona.designTeam ||
      widget.persona == LitePersona.projectManager;

  @override
  void initState() {
    super.initState();
    if (widget.initialDrawings != null) {
      _rows = [
        for (final doc in widget.initialDrawings!)
          _DrawingRow.fromApi(
            projectId: '${doc['projectId'] ?? doc['project_id'] ?? ''}',
            projectName: '${doc['projectName'] ?? doc['project_name'] ?? ''}',
            doc: doc,
          ),
      ];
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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final projects = state.projects;
      if (projects.isEmpty) {
        if (_isOrgAdmin) {
          if (!mounted) return;
          setState(() {
            _rows = const [];
            _selectedRow = null;
            _loading = false;
          });
          return;
        }
        final cached = await _store.cachedDrawings();
        if (!mounted) return;
        setState(() {
          _rows = [for (final doc in cached) _DrawingRow.fromCache(doc)];
          _loading = false;
        });
        return;
      }

      final online = await NetworkMonitor().checkOnline();
      if (!online) {
        final activeProj = _activeProject(state);
        final cached = await _store.cachedDrawings();
        final filtered = _isOrgAdmin && activeProj != null
            ? cached
                  .where((c) => '${c['projectId'] ?? ''}' == activeProj.id)
                  .toList()
            : cached;
        if (!mounted) return;
        setState(() {
          _rows = [for (final doc in filtered) _DrawingRow.fromCache(doc)];
          _loading = false;
          _error = filtered.isEmpty ? 'Offline — no cached drawings.' : null;
        });
        return;
      }

      final collected = <_DrawingRow>[];
      final cacheRows = <Map<String, dynamic>>[];

      if (_isOrgAdmin) {
        final activeProj = _activeProject(state);
        if (activeProj != null) {
          _lastProjectId = activeProj.id;
          final docs = await _api.projectDocuments(activeProj.id);
          for (final doc in docs) {
            final id = '${doc['id'] ?? ''}';
            if (id.isEmpty) continue;
            final row = _DrawingRow.fromApi(
              projectId: activeProj.id,
              projectName: activeProj.name,
              doc: doc,
            );
            collected.add(row);
            cacheRows.add(row.toCache());
          }
        }
      } else {
        for (final project in projects.take(8)) {
          final docs = await _api.projectDocuments(project.id);
          for (final doc in docs) {
            final id = '${doc['id'] ?? ''}';
            if (id.isEmpty) continue;
            final row = _DrawingRow.fromApi(
              projectId: project.id,
              projectName: project.name,
              doc: doc,
            );
            collected.add(row);
            cacheRows.add(row.toCache());
          }
        }
      }

      await _store.cacheDrawings(cacheRows);
      if (!mounted) return;
      setState(() {
        _rows = collected;
        if (_selectedRow != null) {
          final match = collected
              .where((r) => r.documentId == _selectedRow!.documentId)
              .toList();
          _selectedRow = match.isNotEmpty ? match.first : null;
        }
        _loading = false;
      });
    } catch (e) {
      if (_isOrgAdmin) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = AppFailure.fromAny(e).userMessage;
        });
        return;
      }
      final cached = await _store.cachedDrawings();
      if (!mounted) return;
      setState(() {
        _rows = [for (final doc in cached) _DrawingRow.fromCache(doc)];
        _loading = false;
        _error = cached.isEmpty ? AppFailure.fromAny(e).userMessage : null;
      });
    }
  }

  Future<void> _uploadDrawing() => _openOrgAdminUploadModal();

  String _nextRevisionLabel(String current) {
    final trimmed = current.trim().toUpperCase();
    final rMatch = RegExp(r'^R(\d+)$').firstMatch(trimmed);
    if (rMatch != null) {
      final numVal = int.tryParse(rMatch.group(1)!) ?? 0;
      return 'R${numVal + 1}';
    }
    final numOnly = int.tryParse(trimmed);
    if (numOnly != null) {
      return 'R${numOnly + 1}';
    }
    return 'R1';
  }

  Future<void> _openOrgAdminUploadModal({_DrawingRow? parentRow}) async {
    if (_uploading) return;
    final state = context.read<AppState>();
    final project = _activeProject(state);
    if (project == null) {
      setState(() => _uploadError = 'No Zone available for upload.');
      return;
    }

    final isRevision = parentRow != null;
    final initialRevision = isRevision
        ? _nextRevisionLabel(parentRow.versionLabel)
        : 'R0';

    final titleCtrl = TextEditingController(
      text: isRevision ? parentRow.title : '',
    );
    final docNumCtrl = TextEditingController(
      text: isRevision && parentRow.documentNumber.isNotEmpty
          ? parentRow.documentNumber
          : '',
    );
    final revCtrl = TextEditingController(text: initialRevision);
    final notesCtrl = TextEditingController();

    final projectSites = state.sites
        .where((s) => s.projectId == project.id)
        .toList();
    String? selectedSiteId = projectSites.isNotEmpty
        ? projectSites.first.id
        : null;
    PlatformFile? pickedFile;
    List<int>? pickedBytes;
    String? modalError;
    bool modalUploading = false;
    double modalProgress = 0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isRevision
                                ? 'Upload New Revision (${parentRow.title})'
                                : 'Upload Drawing (R0)',
                            style: AppTokens.h2,
                          ),
                        ),
                        IconButton(
                          onPressed: modalUploading
                              ? null
                              : () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(
                      isRevision
                          ? 'Uploading a new revision automatically locks prior revisions as TERMINATED / SUPERSEDED and notifies field teams.'
                          : 'Zone: ${project.name} · Initial revision R0',
                      style: AppTokens.caption,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      enabled: !modalUploading,
                      decoration: const InputDecoration(
                        labelText: 'Drawing Title *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: docNumCtrl,
                            enabled: !modalUploading,
                            decoration: const InputDecoration(
                              labelText: 'Drawing / Sheet No.',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 110,
                          child: TextField(
                            controller: revCtrl,
                            enabled: !modalUploading && isRevision,
                            decoration: const InputDecoration(
                              labelText: 'Revision',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (projectSites.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSiteId,
                        decoration: const InputDecoration(
                          labelText: 'Site',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          for (final s in projectSites)
                            DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: modalUploading
                            ? null
                            : (v) => setModalState(() => selectedSiteId = v),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      enabled: !modalUploading,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Revision Notes (optional)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: modalUploading
                          ? null
                          : () async {
                              final picked = await FilePicker.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: const [
                                  'pdf',
                                  'png',
                                  'jpg',
                                  'jpeg',
                                  'webp',
                                ],
                              );
                              if (picked.isEmpty) return;
                              final file = picked.first;
                              final bytes = await file.readAsBytes();
                              final validation =
                                  ApiService.validateDrawingFileBytes(
                                    file.name,
                                    bytes,
                                  );
                              if (!validation.valid) {
                                setModalState(
                                  () => modalError = validation.error,
                                );
                                return;
                              }
                              setModalState(() {
                                pickedFile = file;
                                pickedBytes = bytes;
                                modalError = null;
                                if (titleCtrl.text.trim().isEmpty) {
                                  titleCtrl.text = file.name;
                                }
                              });
                            },
                      icon: const Icon(Icons.attach_file),
                      label: Text(
                        pickedFile == null
                            ? 'Select Drawing File (PDF / Image)'
                            : pickedFile!.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (modalUploading) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: modalProgress > 0 ? modalProgress : null,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Uploading ${(100 * modalProgress).round()}%…',
                        style: AppTokens.caption,
                      ),
                    ],
                    if (modalError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Text(
                          modalError!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: modalUploading
                            ? null
                            : () async {
                                final title = titleCtrl.text.trim();
                                final rev = revCtrl.text.trim().isEmpty
                                    ? initialRevision
                                    : revCtrl.text.trim();
                                if (title.isEmpty) {
                                  setModalState(
                                    () => modalError =
                                        'Drawing title is required.',
                                  );
                                  return;
                                }
                                if (isRevision && rev.toUpperCase() == 'R0') {
                                  setModalState(
                                    () => modalError = 'New revision cannot be R0. Use R1 or higher.',
                                  );
                                  return;
                                }
                                if (pickedFile == null ||
                                    pickedBytes == null ||
                                    pickedBytes!.isEmpty) {
                                  setModalState(
                                    () => modalError =
                                        'Please select a valid drawing file.',
                                  );
                                  return;
                                }
                                setModalState(() {
                                  modalUploading = true;
                                  modalProgress = 0;
                                  modalError = null;
                                });
                                setState(() {
                                  _uploading = true;
                                  _progress = 0;
                                  _uploadError = null;
                                });
                                final api = ApiService();
                                final docNum = docNumCtrl.text.trim().isNotEmpty
                                    ? docNumCtrl.text.trim()
                                    : 'DRW-${DateTime.now().millisecondsSinceEpoch}';
                                final uploaded = await api
                                    .uploadProjectDocument(
                                      project.id,
                                      title: title,
                                      documentNumber: docNum,
                                      category: 'drawing',
                                      revision: rev,
                                      fileName: pickedFile!.name,
                                      bytes: pickedBytes!,
                                      siteId: selectedSiteId,
                                      description: notesCtrl.text.trim(),
                                      parentDocumentId: isRevision
                                          ? parentRow.documentId
                                          : null,
                                      onProgress: (p) {
                                        if (ctx.mounted) {
                                          setModalState(
                                            () => modalProgress = p,
                                          );
                                        }
                                        if (mounted) {
                                          setState(() => _progress = p);
                                        }
                                      },
                                    );
                                if (!ctx.mounted || !mounted) return;
                                setState(() => _uploading = false);
                                if (uploaded == null) {
                                  final errMsg =
                                      api.lastMutationError ??
                                      'Upload failed. Existing drawing history was preserved.';
                                  setModalState(() {
                                    modalUploading = false;
                                    modalError = errMsg;
                                  });
                                  setState(() => _uploadError = errMsg);
                                  return;
                                }
                                Navigator.of(ctx).pop();
                                await state.fetchLiveData(force: true);
                                await _load();
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isRevision
                                          ? 'Revision $rev uploaded and prior revisions superseded.'
                                          : 'Drawing uploaded ($rev).',
                                    ),
                                  ),
                                );
                              },
                        child: Text(
                          modalUploading
                              ? 'Uploading…'
                              : isRevision
                              ? 'Confirm & Upload Revision'
                              : 'Upload Drawing (R0)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openVersions(_DrawingRow row) async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _VersionsSheet(api: _api, row: row),
    );
  }

  void _openPreview(_DrawingRow row) {
    final state = context.read<AppState>();
    final match = state.documents.where((d) => d.id == row.documentId).toList();
    final artifact = match.isNotEmpty
        ? match.first
        : ProjectArtifact(
            id: row.documentId,
            projectId: row.projectId,
            title: row.title,
            status: row.statusLabel,
            revision: row.versionLabel,
            documentNumber: row.documentNumber,
            fileUrl: '${row.raw['file_url'] ?? row.raw['url'] ?? ''}',
            fileName: '${row.raw['file_name'] ?? row.raw['filename'] ?? ''}',
            fileType: '${row.raw['file_type'] ?? row.raw['mime_type'] ?? ''}',
            description: '${row.raw['description'] ?? row.raw['notes'] ?? ''}',
          );
    showDrawingViewerSheet(
      context,
      document: artifact,
      onUploadRevision: _isOrgAdmin && _canUpload
          ? () {
              Navigator.of(context).pop();
              _openOrgAdminUploadModal(parentRow: row);
            }
          : null,
    );
  }

  void _selectOrgAdminDrawing(_DrawingRow row, bool isWide) {
    setState(() => _selectedRow = row);
    if (!isWide) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.78,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Zone Drawings'),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _OrgAdminRevisionPanel(
                      key: ValueKey('mobile_panel_${row.documentId}'),
                      api: _api,
                      row: row,
                      initialVersions: widget.initialVersions?[row.documentId],
                      canUpload: _canUpload,
                      uploading: _uploading,
                      onPreview: () => _openPreview(row),
                      onUploadRevision: () {
                        Navigator.of(ctx).pop();
                        _openOrgAdminUploadModal(parentRow: row);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOrgAdmin) {
      return _buildOrgAdminVault(context);
    }
    return _buildStandardDrawings(context);
  }

  Widget _buildOrgAdminVault(BuildContext context) {
    final state = context.watch<AppState>();
    final projects = state.projects;
    final activeProject = _activeProject(state);

    if (widget.initialDrawings == null &&
        activeProject != null &&
        _lastProjectId != null &&
        _lastProjectId != activeProject.id &&
        !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return LiteScaffold(
      persona: widget.persona,
      title: 'Drawing Vault',
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _rows.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                return ListView(
                  padding: const EdgeInsets.all(AppTokens.md),
                  children: [
                    // 1. Page Header
                    const Text(
                      'Drawing Revision Control',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Drawing Vault',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Uploading a new revision automatically locks prior revisions as TERMINATED / SUPERSEDED and notifies field teams.',
                      style: AppTokens.caption,
                    ),
                    const SizedBox(height: 14),

                    // 2. Project Selection & 3. Upload Drawing Action
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        if (projects.isEmpty)
                          const Text(
                            'No active Zone selected',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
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
                            width: isWide ? 280 : double.infinity,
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
                                setState(() => _selectedRow = null);
                                _load();
                              },
                            ),
                          ),
                        if (_canUpload)
                          FilledButton.icon(
                            onPressed: _uploading || activeProject == null
                                ? null
                                : () => _openOrgAdminUploadModal(),
                            icon: const Icon(Icons.upload_file_outlined),
                            label: Text(
                              _uploading
                                  ? 'Uploading ${(100 * _progress).round()}%'
                                  : '+ Upload Drawing (R0)',
                            ),
                          ),
                      ],
                    ),
                    if (_uploading) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                      ),
                    ],
                    if (_uploadError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _uploadError!,
                                style: const TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _openOrgAdminUploadModal(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // 4. Project Drawings & 5. Drawing Revision Details Panel
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildProjectDrawingsSection(isWide: true),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: _selectedRow == null
                                ? const _EmptyRevisionSelectionCard()
                                : _OrgAdminRevisionPanel(
                                    key: ValueKey(
                                      'wide_panel_${_selectedRow!.documentId}',
                                    ),
                                    api: _api,
                                    row: _selectedRow!,
                                    initialVersions:
                                        widget.initialVersions?[_selectedRow!
                                            .documentId],
                                    canUpload: _canUpload,
                                    uploading: _uploading,
                                    onPreview: () =>
                                        _openPreview(_selectedRow!),
                                    onUploadRevision: () =>
                                        _openOrgAdminUploadModal(
                                          parentRow: _selectedRow!,
                                        ),
                                  ),
                          ),
                        ],
                      )
                    else ...[
                      _buildProjectDrawingsSection(isWide: false),
                      const SizedBox(height: 14),
                      const _EmptyRevisionSelectionCard(),
                    ],
                  ],
                );
              },
            ),
    );
  }

  Widget _buildProjectDrawingsSection({required bool isWide}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Zone Drawings (${_rows.length})', style: AppTokens.h2),
          const SizedBox(height: 4),
          const Text(
            'Click a sheet to inspect full revision history',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 12),
          if (_rows.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'No drawings uploaded for this Zone yet.',
                textAlign: TextAlign.center,
                style: AppTokens.caption,
              ),
            )
          else ...[
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search drawings by title or sheet no.',
                prefixIcon: Icon(Icons.search, size: 18),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final f in const ['All', 'Current', 'Superseded'])
                  ChoiceChip(
                    label: Text(f),
                    selected: _statusFilter == f,
                    onSelected: (_) => setState(() => _statusFilter = f),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (context) {
                final q = _searchQuery.toLowerCase();
                final filtered = _rows.where((r) {
                  if (_statusFilter == 'Current' && r.superseded) return false;
                  if (_statusFilter == 'Superseded' && !r.superseded) {
                    return false;
                  }
                  if (q.isNotEmpty) {
                    final matchTitle = r.title.toLowerCase().contains(q);
                    final matchNum = r.documentNumber.toLowerCase().contains(q);
                    if (!matchTitle && !matchNum) return false;
                  }
                  return true;
                }).toList();
                if (filtered.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(
                        'No drawings match this search or filter.',
                        style: AppTokens.caption,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _OrgAdminDrawingCard(
                        row: filtered[i],
                        selected:
                            _selectedRow?.documentId == filtered[i].documentId,
                        onTap: () =>
                            _selectOrgAdminDrawing(filtered[i], isWide),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStandardDrawings(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _rows.where((row) {
      if (q.isNotEmpty) {
        final hay =
            '${row.title} ${row.documentNumber} ${row.projectName} ${row.category}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      if (_categoryFilter != 'All' &&
          row.category.toLowerCase() != _categoryFilter.toLowerCase()) {
        return false;
      }
      if (_statusFilter == 'Current' && row.superseded) return false;
      if (_statusFilter == 'Superseded' && !row.superseded) return false;
      return true;
    }).toList();
    if (!_sortNewestFirst) {
      filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }

    return LiteScaffold(
      persona: widget.persona,
      title: 'Drawings',
      onRefresh: _load,
      floatingActionButton: _canUpload
          ? FloatingActionButton.extended(
              heroTag: 'lite_drawings_fab',
              onPressed: _uploading ? null : _uploadDrawing,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(
                _uploading
                    ? 'Uploading ${(100 * _progress).round()}%'
                    : 'Upload',
              ),
            )
          : null,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _rows.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : _rows.isEmpty
          ? const LiteStateView.empty('No drawings assigned.')
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.md,
                    AppTokens.md,
                    AppTokens.md,
                    8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search, size: 20),
                          hintText: 'Search by drawing name or number…',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final cat in const [
                              'All',
                              'Architectural',
                              'Structural',
                              'Electrical',
                              'Plumbing',
                              'Mechanical',
                            ]) ...[
                              FilterChip(
                                label: Text(cat),
                                selected: _categoryFilter == cat,
                                onSelected: (_) =>
                                    setState(() => _categoryFilter = cat),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final st in const [
                            'All',
                            'Current',
                            'Superseded',
                          ]) ...[
                            ChoiceChip(
                              label: Text(st),
                              selected: _statusFilter == st,
                              onSelected: (_) =>
                                  setState(() => _statusFilter = st),
                            ),
                            const SizedBox(width: 6),
                          ],
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => setState(
                              () => _sortNewestFirst = !_sortNewestFirst,
                            ),
                            icon: const Icon(Icons.sort, size: 16),
                            label: Text(_sortNewestFirst ? 'Newest' : 'Oldest'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const LiteStateView.empty(
                          'No drawings match the current filters.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppTokens.md,
                            0,
                            AppTokens.md,
                            AppTokens.md,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final row = filtered[index];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusMd,
                                ),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (row.superseded)
                                    const LiteSupersededBanner(),
                                  Text(
                                    row.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      row.projectName,
                                      if (row.documentNumber.isNotEmpty)
                                        row.documentNumber,
                                      if (row.category.isNotEmpty) row.category,
                                      'Version ${row.versionLabel}',
                                    ].where((s) => s.isNotEmpty).join(' · '),
                                    style: AppTokens.caption,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () => _openVersions(row),
                                        child: const Text('Revisions'),
                                      ),
                                      const Spacer(),
                                      FilledButton.tonal(
                                        onPressed: () => _openPreview(row),
                                        child: const Text('Open Viewer'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _OrgAdminDrawingCard extends StatelessWidget {
  const _OrgAdminDrawingCard({
    required this.row,
    required this.selected,
    required this.onTap,
  });

  final _DrawingRow row;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.05)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (row.superseded) const LiteSupersededBanner(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (row.documentNumber.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(row.documentNumber, style: AppTokens.caption),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(label: row.versionLabel, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusChip(
                  label: row.statusLabel.isEmpty
                      ? (row.superseded ? 'SUPERSEDED' : 'CURRENT')
                      : row.statusLabel.toUpperCase(),
                  color: row.superseded ? AppColors.danger : AppColors.success,
                ),
                const Text(
                  'Tap to inspect revision history →',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRevisionSelectionCard extends StatelessWidget {
  const _EmptyRevisionSelectionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history_edu_outlined,
            color: AppColors.textMuted,
            size: 28,
          ),
          SizedBox(height: 8),
          Text(
            'Select a drawing on the left to inspect its revision lifecycle.',
            textAlign: TextAlign.center,
            style: AppTokens.caption,
          ),
        ],
      ),
    );
  }
}

class _OrgAdminRevisionPanel extends StatefulWidget {
  const _OrgAdminRevisionPanel({
    super.key,
    required this.api,
    required this.row,
    this.initialVersions,
    required this.canUpload,
    required this.uploading,
    required this.onPreview,
    required this.onUploadRevision,
  });

  final LiteApi api;
  final _DrawingRow row;
  final List<Map<String, dynamic>>? initialVersions;
  final bool canUpload;
  final bool uploading;
  final VoidCallback onPreview;
  final VoidCallback onUploadRevision;

  @override
  State<_OrgAdminRevisionPanel> createState() => _OrgAdminRevisionPanelState();
}

class _OrgAdminRevisionPanelState extends State<_OrgAdminRevisionPanel> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _versions = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initialVersions != null) {
      _versions = _sortChronological(widget.initialVersions!);
      _loading = false;
    } else {
      _loadVersions();
    }
  }

  List<Map<String, dynamic>> _sortChronological(
    List<Map<String, dynamic>> raw,
  ) {
    final copy = List<Map<String, dynamic>>.from(raw);
    copy.sort((a, b) {
      final aTime =
          DateTime.tryParse(
            '${a['created_at'] ?? a['createdAt'] ?? a['uploaded_at'] ?? ''}',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final bTime =
          DateTime.tryParse(
            '${b['created_at'] ?? b['createdAt'] ?? b['uploaded_at'] ?? ''}',
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final byTime = aTime.compareTo(bTime);
      if (byTime != 0) return byTime;
      final aVer =
          num.tryParse(
            '${a['version'] ?? a['revision'] ?? a['version_no'] ?? 0}'
                .replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0;
      final bVer =
          num.tryParse(
            '${b['version'] ?? b['revision'] ?? b['version_no'] ?? 0}'
                .replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          0;
      return aVer.compareTo(bVer);
    });
    return copy;
  }

  Future<void> _loadVersions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.api.documentVersions(
        widget.row.projectId,
        widget.row.documentId,
      );
      if (!mounted) return;
      setState(() {
        _versions = _sortChronological(rows);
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

  String _formatDate(dynamic raw) {
    final str = '${raw ?? ''}'.trim();
    if (str.isEmpty) return '';
    final dt = DateTime.tryParse(str);
    if (dt == null) return str;
    return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.row.title, style: AppTokens.h2),
          if (widget.row.documentNumber.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(widget.row.documentNumber, style: AppTokens.caption),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: widget.onPreview,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('Preview'),
              ),
              if (widget.canUpload)
                FilledButton.icon(
                  onPressed: widget.uploading ? null : widget.onUploadRevision,
                  icon: const Icon(Icons.upgrade_outlined, size: 18),
                  label: const Text('Upload New Revision'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Revision Lifecycle',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            LiteStateView.error(_error!, onRetry: _loadVersions)
          else if (_versions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No version history returned.',
                style: AppTokens.caption,
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < _versions.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildVersionCard(_versions[i], i == _versions.length - 1),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildVersionCard(Map<String, dynamic> v, bool isLastChronological) {
    final revLabel =
        '${v['revision'] ?? v['version'] ?? v['version_no'] ?? v['versionNo'] ?? v['label'] ?? 'Revision'}';
    final rawStatus =
        '${v['status'] ?? v['lifecycle_status'] ?? v['revision_status'] ?? ''}'
            .trim();
    final lowerStatus = rawStatus.toLowerCase();
    final explicitSuperseded =
        lowerStatus.contains('superseded') ||
        lowerStatus.contains('terminated') ||
        v['superseded'] == true ||
        v['is_superseded'] == true ||
        v['latest'] == false ||
        v['is_latest'] == false;
    final explicitLatest =
        (v['latest'] == true || v['is_latest'] == true) && !explicitSuperseded;
    final isSuperseded =
        explicitSuperseded || (!explicitLatest && !isLastChronological);

    final statusDisplay = rawStatus.isNotEmpty
        ? rawStatus.toUpperCase()
        : (isSuperseded ? 'SUPERSEDED' : 'CURRENT');

    final dateText = _formatDate(
      v['created_at'] ?? v['createdAt'] ?? v['uploaded_at'],
    );
    final uploadedBy =
        '${v['uploaded_by_name'] ?? v['uploadedByName'] ?? v['created_by_name'] ?? v['uploaded_by'] ?? ''}'
            .trim();
    final notes =
        '${v['description'] ?? v['notes'] ?? v['revision_notes'] ?? ''}'.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSuperseded
            ? AppColors.dangerBg.withValues(alpha: 0.35)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isSuperseded ? AppColors.danger : AppColors.success,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isSuperseded) const LiteSupersededBanner(),
          Row(
            children: [
              Text(
                revLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(
                label: statusDisplay,
                color: isSuperseded ? AppColors.danger : AppColors.success,
              ),
            ],
          ),
          if (dateText.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Uploaded: $dateText', style: AppTokens.caption),
          ],
          if (uploadedBy.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Uploaded by: $uploadedBy', style: AppTokens.caption),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(notes, style: AppTokens.caption),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _DrawingRow {
  const _DrawingRow({
    required this.projectId,
    required this.projectName,
    required this.documentId,
    required this.title,
    required this.documentNumber,
    required this.versionLabel,
    required this.statusLabel,
    required this.superseded,
    required this.raw,
  });

  final String projectId;
  final String projectName;
  final String documentId;
  final String title;
  final String documentNumber;
  final String versionLabel;
  final String statusLabel;
  final bool superseded;
  final Map<String, dynamic> raw;

  String get category => '${raw['category'] ?? raw['discipline'] ?? ''}'.trim();
  String get createdAt =>
      '${raw['created_at'] ?? raw['createdAt'] ?? ''}'.trim();

  factory _DrawingRow.fromApi({
    required String projectId,
    required String projectName,
    required Map<String, dynamic> doc,
  }) {
    final statusRaw =
        '${doc['status'] ?? doc['lifecycle_status'] ?? doc['revision_status'] ?? ''}'
            .trim();
    final lower = statusRaw.toLowerCase();
    final superseded =
        lower.contains('superseded') ||
        lower.contains('terminated') ||
        doc['is_superseded'] == true ||
        doc['isSuperseded'] == true ||
        doc['latest'] == false;
    final versionLabel =
        '${doc['version'] ?? doc['revision'] ?? doc['latest_version'] ?? '—'}';
    final docNum =
        '${doc['document_number'] ?? doc['documentNumber'] ?? doc['drawing_number'] ?? doc['drawingNumber'] ?? doc['code'] ?? ''}'
            .trim();
    return _DrawingRow(
      projectId: projectId,
      projectName: projectName,
      documentId: '${doc['id'] ?? ''}',
      title: '${doc['title'] ?? doc['name'] ?? doc['file_name'] ?? 'Drawing'}',
      documentNumber: docNum,
      versionLabel: versionLabel,
      statusLabel: statusRaw,
      superseded: superseded,
      raw: doc,
    );
  }

  Map<String, dynamic> toCache() => {
    'projectId': projectId,
    'projectName': projectName,
    'documentId': documentId,
    'title': title,
    'documentNumber': documentNumber,
    'versionLabel': versionLabel,
    'statusLabel': statusLabel,
    'superseded': superseded,
    'raw': raw,
  };

  factory _DrawingRow.fromCache(Map<String, dynamic> json) {
    return _DrawingRow(
      projectId: '${json['projectId'] ?? ''}',
      projectName: '${json['projectName'] ?? ''}',
      documentId: '${json['documentId'] ?? ''}',
      title: '${json['title'] ?? 'Drawing'}',
      documentNumber: '${json['documentNumber'] ?? ''}',
      versionLabel: '${json['versionLabel'] ?? '—'}',
      statusLabel: '${json['statusLabel'] ?? ''}',
      superseded: json['superseded'] == true,
      raw: Map<String, dynamic>.from(json['raw'] as Map? ?? const {}),
    );
  }
}

class _VersionsSheet extends StatefulWidget {
  const _VersionsSheet({required this.api, required this.row});

  final LiteApi api;
  final _DrawingRow row;

  @override
  State<_VersionsSheet> createState() => _VersionsSheetState();
}

class _VersionsSheetState extends State<_VersionsSheet> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _versions = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.api.documentVersions(
        widget.row.projectId,
        widget.row.documentId,
      );
      rows.sort((a, b) {
        final aLatest = a['latest'] == true || a['is_latest'] == true;
        final bLatest = b['latest'] == true || b['is_latest'] == true;
        if (aLatest != bLatest) return aLatest ? -1 : 1;
        final aTime =
            DateTime.tryParse(
              '${a['created_at'] ?? a['createdAt'] ?? a['updated_at'] ?? ''}',
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bTime =
            DateTime.tryParse(
              '${b['created_at'] ?? b['createdAt'] ?? b['updated_at'] ?? ''}',
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final byTime = bTime.compareTo(aTime);
        if (byTime != 0) return byTime;
        final aVer = num.tryParse('${a['version'] ?? a['revision'] ?? 0}') ?? 0;
        final bVer = num.tryParse('${b['version'] ?? b['revision'] ?? 0}') ?? 0;
        return bVer.compareTo(aVer);
      });
      if (!mounted) return;
      setState(() {
        _versions = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.55,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Revision history', style: AppTokens.h2),
              Text(widget.row.title, style: AppTokens.caption),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? LiteStateView.error(_error!, onRetry: _load)
                    : _versions.isEmpty
                    ? const LiteStateView.empty('No version history returned.')
                    : ListView.separated(
                        itemCount: _versions.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final v = _versions[index];
                          final label =
                              '${v['version'] ?? v['revision'] ?? v['label'] ?? 'Version'}';
                          final explicitLatest = v['latest'] ?? v['is_latest'];
                          final latest = explicitLatest is bool
                              ? explicitLatest
                              : index == 0;
                          final superseded =
                              !latest ||
                              v['superseded'] == true ||
                              v['is_superseded'] == true;
                          return ListTile(
                            title: Text(label),
                            subtitle: superseded
                                ? const Text(
                                    'SUPERSEDED — DO NOT USE FOR EXECUTION',
                                    style: TextStyle(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  )
                                : const Text('Latest version'),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
