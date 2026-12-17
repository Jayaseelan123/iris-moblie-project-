import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/lite_api.dart';
import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/overview_records.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../core/supabase/supabase_client_provider.dart';

typedef DrawingBytesLoader = Future<Uint8List> Function(
  String url,
  Map<String, String> headers,
);
typedef DrawingVersionsLoader = Future<List<Map<String, dynamic>>> Function(
  String projectId,
  String documentId,
);

/// Full-screen mobile Drawing Viewer supporting PDFs (pinch-zoom, pan, page nav,
/// rotate), high-res images (pinch-zoom, double-tap zoom, rotate), unsupported
/// formats (download/open externally), drawing details, and revision history.
class DrawingViewerScreen extends StatefulWidget {
  const DrawingViewerScreen({
    super.key,
    required this.document,
    this.onUploadRevision,
    @visibleForTesting this.bytesLoader,
    @visibleForTesting this.versionsLoader,
  });

  final ProjectArtifact document;
  final VoidCallback? onUploadRevision;
  final DrawingBytesLoader? bytesLoader;
  final DrawingVersionsLoader? versionsLoader;

  @override
  State<DrawingViewerScreen> createState() => _DrawingViewerScreenState();
}

class _DrawingViewerScreenState extends State<DrawingViewerScreen> {
  late ProjectArtifact _activeDoc = widget.document;
  final TransformationController _imageTransformCtrl =
      TransformationController();

  bool _fullScreen = false;
  bool _downloading = false;
  bool _deleting = false;
  int _quarterTurns = 0;

  // PDF state
  bool _loadingPdf = false;
  String? _pdfError;
  PdfControllerPinch? _pdfController;
  int _pdfPage = 1;
  int _pdfPageCount = 0;
  double _pdfScale = 1.0;

  bool get _isImage {
    final lower =
        '${_activeDoc.fileType} ${_activeDoc.fileName} ${_activeDoc.fileUrl}'
            .toLowerCase();
    return lower.contains('png') ||
        lower.contains('jpg') ||
        lower.contains('jpeg') ||
        lower.contains('webp') ||
        lower.contains('gif');
  }

  bool get _isPdf {
    final lower =
        '${_activeDoc.fileType} ${_activeDoc.fileName} ${_activeDoc.fileUrl}'
            .toLowerCase();
    return lower.contains('pdf');
  }

  bool get _isSuperseded =>
      _activeDoc.status.toLowerCase().contains('superseded');

  String get _resolvedUrl => ApiService().documentDownloadUrl(_activeDoc);

  Map<String, String> _authHeaders() {
    final token = SupabaseClientProvider.instance.currentAccessToken ?? '';
    return token.isNotEmpty
        ? <String, String>{'Authorization': 'Bearer $token'}
        : <String, String>{};
  }

  @override
  void initState() {
    super.initState();
    if (_isPdf) {
      _loadPdf();
    }
  }

  @override
  void dispose() {
    _imageTransformCtrl.dispose();
    _pdfController?.dispose();
    super.dispose();
  }

  Future<Uint8List> _fetchBytes(String url, Map<String, String> headers) async {
    if (widget.bytesLoader != null) {
      return widget.bytesLoader!(url, headers);
    }
    final resp = await http.get(Uri.parse(url), headers: headers);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('HTTP ${resp.statusCode}');
    }
    return resp.bodyBytes;
  }

  Future<void> _loadPdf() async {
    final url = _resolvedUrl;
    if (url.isEmpty) {
      setState(() {
        _loadingPdf = false;
        _pdfError = 'No PDF URL available for this drawing.';
      });
      return;
    }
    setState(() {
      _loadingPdf = true;
      _pdfError = null;
      _pdfPage = 1;
      _pdfPageCount = 0;
    });
    try {
      final bytes = await _fetchBytes(url, _authHeaders());
      final docFuture = PdfDocument.openData(bytes);
      final doc = await docFuture;
      if (!mounted) return;
      final ctrl = PdfControllerPinch(document: Future.value(doc));
      _pdfController?.dispose();
      setState(() {
        _pdfController = ctrl;
        _pdfPageCount = doc.pagesCount;
        _pdfPage = 1;
        _loadingPdf = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingPdf = false;
        _pdfError = 'Could not load PDF drawing ($e).';
      });
    }
  }

  void _switchDocument(ProjectArtifact next) {
    _imageTransformCtrl.value = Matrix4.identity();
    _pdfController?.dispose();
    _pdfController = null;
    setState(() {
      _activeDoc = next;
      _quarterTurns = 0;
      _pdfScale = 1.0;
      _pdfError = null;
      _pdfPage = 1;
      _pdfPageCount = 0;
    });
    if (_isPdf) {
      _loadPdf();
    }
  }

  void _toggleDoubleTapZoom() {
    final currentScale = _imageTransformCtrl.value.getMaxScaleOnAxis();
    if (currentScale > 1.2) {
      _imageTransformCtrl.value = Matrix4.identity();
    } else {
      _imageTransformCtrl.value = Matrix4.identity()
        ..scaleByDouble(2.5, 2.5, 1.0, 1.0);
    }
  }

  void _zoomImage(double factor) {
    _imageTransformCtrl.value = Matrix4.copy(_imageTransformCtrl.value)
      ..scaleByDouble(factor, factor, 1.0, 1.0);
  }

  Future<void> _downloadDrawing() async {
    final url = _resolvedUrl;
    if (_downloading || url.isEmpty) return;
    setState(() => _downloading = true);
    try {
      final bytes = await _fetchBytes(url, _authHeaders());
      final ext = _activeDoc.fileType.isNotEmpty
          ? _activeDoc.fileType
          : (_isPdf ? 'pdf' : 'bin');
      final fileName = _activeDoc.fileName.isNotEmpty
          ? _activeDoc.fileName
          : '${_activeDoc.title.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.$ext';
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Save Drawing',
        fileName: fileName,
        bytes: bytes,
      );
      if (mounted && saved != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Saved $fileName')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  Future<void> _openExternal() async {
    final url = _resolvedUrl;
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _deleteDrawing() async {
    if (_deleting || _activeDoc.projectId.isEmpty || _activeDoc.id.isEmpty) {
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Drawing'),
        content: Text('Delete "${_activeDoc.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _deleting = true);
    final api = ApiService();
    final ok = await api.deleteProjectDocument(
      _activeDoc.projectId,
      _activeDoc.id,
    );
    if (!mounted) return;
    if (ok) {
      await context.read<AppState>().fetchLiveData(force: true);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Drawing deleted.')));
    } else {
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(api.lastMutationError ?? 'Failed to delete drawing.'),
        ),
      );
    }
  }

  Future<void> _showDetailsSheet() async {
    final state = context.read<AppState>();
    final projName = state.projects
        .where((p) => p.id == _activeDoc.projectId)
        .map((p) => p.name)
        .firstOrNull;
    final siteName = state.sites
        .where((s) => s.id == _activeDoc.siteId)
        .map((s) => s.name)
        .firstOrNull;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _activeDoc.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (_activeDoc.documentNumber.isNotEmpty)
                _InfoRow('Drawing Number', _activeDoc.documentNumber),
              if (projName != null && projName.isNotEmpty)
                _InfoRow('Zone / Project', projName),
              if (siteName != null && siteName.isNotEmpty)
                _InfoRow('Site', siteName),
              if (_activeDoc.category.isNotEmpty)
                _InfoRow('Category', _activeDoc.category),
              if (_activeDoc.revision.isNotEmpty)
                _InfoRow('Revision', _activeDoc.revision),
              if (_activeDoc.status.isNotEmpty)
                _InfoRow('Status', titleCaseStatus(_activeDoc.status)),
              if (_activeDoc.fileName.isNotEmpty)
                _InfoRow('File Name', _activeDoc.fileName),
              if (_activeDoc.fileType.isNotEmpty)
                _InfoRow('Format', _activeDoc.fileType.toUpperCase()),
              if (_activeDoc.createdAt != null)
                _InfoRow(
                  'Uploaded Date',
                  DateFormat('dd MMM yyyy, HH:mm')
                      .format(_activeDoc.createdAt!.toLocal()),
                ),
              if (_activeDoc.description.isNotEmpty)
                _InfoRow('Description', _activeDoc.description),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRevisionsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _DrawingRevisionsSheet(
        document: _activeDoc,
        versionsLoader: widget.versionsLoader,
        onSelectArtifact: (artifact) {
          Navigator.pop(ctx);
          _switchDocument(artifact);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final canUpload = state.hasPermission(AppPermission.designUpload);
    final hasUrl = _resolvedUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: _fullScreen
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF075B43),
              foregroundColor: Colors.white,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _activeDoc.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      if (_activeDoc.documentNumber.isNotEmpty)
                        _activeDoc.documentNumber,
                      if (_activeDoc.revision.isNotEmpty) _activeDoc.revision,
                      if (_activeDoc.status.isNotEmpty)
                        titleCaseStatus(_activeDoc.status),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Drawing Details',
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: _showDetailsSheet,
                ),
                IconButton(
                  tooltip: 'Revision History',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: _showRevisionsSheet,
                ),
                if (hasUrl)
                  IconButton(
                    tooltip: 'Download',
                    icon: _downloading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded),
                    onPressed: _downloading ? null : _downloadDrawing,
                  ),
                if (canUpload &&
                    _activeDoc.projectId.isNotEmpty &&
                    _activeDoc.id.isNotEmpty)
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'revision') {
                        Navigator.pop(context);
                        widget.onUploadRevision?.call();
                      } else if (v == 'delete') {
                        _deleteDrawing();
                      }
                    },
                    itemBuilder: (_) => [
                      if (widget.onUploadRevision != null)
                        const PopupMenuItem(
                          value: 'revision',
                          child: Text('Upload New Revision'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete Drawing',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
      body: SafeArea(
        child: Column(
          children: [
            if (_isSuperseded)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                color: const Color(0xFFFEE2E2),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFDC2626),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'SUPERSEDED — DO NOT USE FOR EXECUTION',
                        style: TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: GestureDetector(
                onDoubleTap: _isImage ? _toggleDoubleTapZoom : null,
                child: Stack(
                  children: [
                    _buildViewerBody(hasUrl),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Material(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                        child: IconButton(
                          tooltip: _fullScreen
                              ? 'Exit Full Screen'
                              : 'Full Screen',
                          color: Colors.white,
                          icon: Icon(
                            _fullScreen
                                ? Icons.fullscreen_exit_rounded
                                : Icons.fullscreen_rounded,
                          ),
                          onPressed: () =>
                              setState(() => _fullScreen = !_fullScreen),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!_fullScreen) _buildBottomToolbar(hasUrl),
          ],
        ),
      ),
    );
  }

  Widget _buildViewerBody(bool hasUrl) {
    if (!hasUrl) {
      return const Center(
        child: Text(
          'No file URL recorded for this drawing.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }
    if (_isPdf) {
      if (_loadingPdf) {
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      }
      if (_pdfError != null || _pdfController == null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 52,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(height: 12),
                Text(
                  _pdfError ?? 'Could not load PDF.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _loadPdf,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _downloadDrawing,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Download PDF'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }
      return RotatedBox(
        quarterTurns: _quarterTurns,
        child: PdfViewPinch(
          controller: _pdfController!,
          onPageChanged: (page) {
            if (mounted) setState(() => _pdfPage = page);
          },
        ),
      );
    }
    if (_isImage) {
      return InteractiveViewer(
        transformationController: _imageTransformCtrl,
        minScale: 0.5,
        maxScale: 6.0,
        child: Center(
          child: RotatedBox(
            quarterTurns: _quarterTurns,
            child: Image.network(
              _resolvedUrl,
              headers: _authHeaders().isEmpty ? null : _authHeaders(),
              fit: BoxFit.contain,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
              errorBuilder: (_, _, _) => const Center(
                child: Text(
                  'Could not load image preview.',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.architecture_rounded,
              size: 54,
              color: Color(0xFF60A5FA),
            ),
            const SizedBox(height: 12),
            Text(
              _activeDoc.fileName.isNotEmpty
                  ? _activeDoc.fileName
                  : _activeDoc.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'In-app preview is not available for this file format. Download or open it in an external CAD/document app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _downloading ? null : _downloadDrawing,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Download'),
                ),
                OutlinedButton.icon(
                  onPressed: _openExternal,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open Externally'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomToolbar(bool hasUrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF075B43),
      child: Row(
        children: [
          if (_isPdf && _pdfController != null && _pdfPageCount > 0) ...[
            IconButton(
              tooltip: 'Previous Page',
              color: Colors.white,
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: _pdfPage > 1
                  ? () => _pdfController!.previousPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                    )
                  : null,
            ),
            Text(
              'Page $_pdfPage / $_pdfPageCount',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            IconButton(
              tooltip: 'Next Page',
              color: Colors.white,
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: _pdfPage < _pdfPageCount
                  ? () => _pdfController!.nextPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOut,
                    )
                  : null,
            ),
          ] else
            const Spacer(),
          const Spacer(),
          if (_isImage && hasUrl) ...[
            IconButton(
              tooltip: 'Zoom Out',
              color: Colors.white,
              icon: const Icon(Icons.zoom_out_rounded),
              onPressed: () => _zoomImage(0.8),
            ),
            IconButton(
              tooltip: 'Zoom In',
              color: Colors.white,
              icon: const Icon(Icons.zoom_in_rounded),
              onPressed: () => _zoomImage(1.25),
            ),
            IconButton(
              tooltip: 'Fit to Screen',
              color: Colors.white,
              icon: const Icon(Icons.fit_screen_rounded),
              onPressed: () => _imageTransformCtrl.value = Matrix4.identity(),
            ),
          ],
          if ((_isImage || _isPdf) && hasUrl)
            IconButton(
              tooltip: 'Rotate 90°',
              color: Colors.white,
              icon: const Icon(Icons.rotate_right_rounded),
              onPressed: () =>
                  setState(() => _quarterTurns = (_quarterTurns + 1) % 4),
            ),
          if (_isPdf && _pdfController != null)
            IconButton(
              tooltip: _pdfScale > 1.1 ? 'Fit Page' : 'Fit Width',
              color: Colors.white,
              icon: const Icon(Icons.fit_screen_rounded),
              onPressed: () =>
                  setState(() => _pdfScale = _pdfScale > 1.1 ? 1.0 : 1.5),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawingRevisionsSheet extends StatefulWidget {
  const _DrawingRevisionsSheet({
    required this.document,
    required this.onSelectArtifact,
    this.versionsLoader,
  });

  final ProjectArtifact document;
  final ValueChanged<ProjectArtifact> onSelectArtifact;
  final DrawingVersionsLoader? versionsLoader;

  @override
  State<_DrawingRevisionsSheet> createState() => _DrawingRevisionsSheetState();
}

class _DrawingRevisionsSheetState extends State<_DrawingRevisionsSheet> {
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
      final rows = widget.versionsLoader != null
          ? await widget.versionsLoader!(
              widget.document.projectId,
              widget.document.id,
            )
          : await LiteApi().documentVersions(
              widget.document.projectId,
              widget.document.id,
            );
      if (!mounted) return;
      setState(() {
        _versions = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load revision history: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Revisions — ${widget.document.title}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                            TextButton(
                              onPressed: _load,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _versions.isEmpty
                    ? const Center(child: Text('No revision history found.'))
                    : ListView.separated(
                        itemCount: _versions.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final v = _versions[index];
                          final rev =
                              '${v['revision'] ?? v['version'] ?? v['label'] ?? 'Rev'}';
                          final explicitLatest = v['latest'] ?? v['is_latest'];
                          final isLatest = explicitLatest is bool
                              ? explicitLatest
                              : index == 0;
                          final isSuperseded =
                              !isLatest ||
                              v['superseded'] == true ||
                              v['is_superseded'] == true;
                          final notes =
                              '${v['notes'] ?? v['description'] ?? ''}'.trim();
                          final date =
                              '${v['created_at'] ?? v['createdAt'] ?? ''}'
                                  .trim();
                          return ListTile(
                            title: Text(
                              rev,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isSuperseded)
                                  const Text(
                                    'SUPERSEDED — DO NOT USE FOR EXECUTION',
                                    style: TextStyle(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11,
                                    ),
                                  )
                                else
                                  const Text(
                                    'CURRENT REVISION',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                if (date.isNotEmpty)
                                  Text(
                                    date,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                if (notes.isNotEmpty)
                                  Text(
                                    notes,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                              ],
                            ),
                            trailing: const Icon(Icons.open_in_new, size: 18),
                            onTap: () {
                              final next = ProjectArtifact.fromJson({
                                ...v,
                                'id': v['id'] ?? widget.document.id,
                                'project_id':
                                    v['project_id'] ??
                                    widget.document.projectId,
                                'title': v['title'] ?? widget.document.title,
                                'status': isSuperseded
                                    ? 'superseded'
                                    : (v['status'] ?? 'current'),
                              });
                              widget.onSelectArtifact(next);
                            },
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
