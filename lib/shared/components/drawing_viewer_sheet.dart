import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/models/overview_records.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../core/supabase/supabase_client_provider.dart';

/// Interactive Drawing Preview, Revision History, Delete & Download Sheet
/// Supports image zoom/pan/fit-to-screen, authenticated preview/download,
/// revision switching, and document deletion.
void showDrawingViewerSheet(
  BuildContext context, {
  required ProjectArtifact document,
  VoidCallback? onUploadRevision,
}) {
  final transformCtrl = TransformationController();
  ProjectArtifact activeDoc = document;
  bool isFullScreen = false;
  bool isDownloading = false;
  bool isDeleting = false;

  bool isImageFormat(ProjectArtifact doc) {
    final lower = '${doc.fileType} ${doc.fileName} ${doc.fileUrl}'
        .toLowerCase();
    return lower.contains('png') ||
        lower.contains('jpg') ||
        lower.contains('jpeg') ||
        lower.contains('webp');
  }

  bool isCadFormat(ProjectArtifact doc) {
    final lower = '${doc.fileType} ${doc.fileName} ${doc.fileUrl}'
        .toLowerCase();
    return lower.contains('dwg') || lower.contains('dxf');
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final state = ctx.watch<AppState>();
        final canUpload = state.hasPermission(AppPermission.designUpload);
        final revisions =
            state.documents.where((d) {
              if (d.projectId != document.projectId) return false;
              if (document.documentNumber.isNotEmpty &&
                  d.documentNumber == document.documentNumber) {
                return true;
              }
              return d.title == document.title;
            }).toList()..sort(
              (a, b) => (b.createdAt ?? DateTime(1970)).compareTo(
                a.createdAt ?? DateTime(1970),
              ),
            );

        final isImage = isImageFormat(activeDoc);
        final isCad = isCadFormat(activeDoc);
        final resolvedUrl = ApiService().documentDownloadUrl(activeDoc);
        final hasUrl = resolvedUrl.trim().isNotEmpty;
        final token = SupabaseClientProvider.instance.currentAccessToken;
        final authHeaders = <String, String>{
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        };

        Future<void> downloadDrawing() async {
          if (!hasUrl || isDownloading) return;
          setModalState(() => isDownloading = true);
          try {
            final resp = await http.get(
              Uri.parse(resolvedUrl),
              headers: authHeaders,
            );
            if (resp.statusCode >= 200 && resp.statusCode < 300) {
              final suggestedName = activeDoc.fileName.isNotEmpty
                  ? activeDoc.fileName
                  : '${activeDoc.title.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.pdf';
              await FilePicker.saveFile(
                dialogTitle: 'Save Drawing',
                fileName: suggestedName,
                bytes: Uint8List.fromList(resp.bodyBytes),
              );
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Saved "$suggestedName".')),
                );
              }
            } else if (ctx.mounted) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text('Download failed (HTTP ${resp.statusCode}).'),
                ),
              );
            }
          } catch (e) {
            if (ctx.mounted) {
              ScaffoldMessenger.of(ctx)
                  .showSnackBar(SnackBar(content: Text('Download failed: $e')));
            }
          } finally {
            if (ctx.mounted) setModalState(() => isDownloading = false);
          }
        }

        Future<void> deleteDrawing() async {
          if (isDeleting || activeDoc.projectId.isEmpty || activeDoc.id.isEmpty)
            return;
          final confirmed = await showDialog<bool>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              title: const Text('Delete Drawing Sheet?'),
              content: Text(
                'Remove "${activeDoc.title}" (${activeDoc.revision.isNotEmpty ? activeDoc.revision : 'current version'})? This cannot be undone.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dCtx, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(dCtx, true),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );
          if (confirmed != true || !ctx.mounted) return;
          setModalState(() => isDeleting = true);
          final ok = await ApiService().deleteProjectDocument(
            activeDoc.projectId,
            activeDoc.id,
          );
          if (!ctx.mounted) return;
          setModalState(() => isDeleting = false);
          if (ok) {
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Deleted "${activeDoc.title}".')),
            );
            await context.read<AppState>().fetchLiveData(force: true);
          } else {
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(
                backgroundColor: const Color(0xFFDC2626),
                content: Text(
                  ApiService().lastMutationError ?? 'Could not delete drawing.',
                ),
              ),
            );
          }
        }

        return SafeArea(
          child: SizedBox(
            height: isFullScreen
                ? MediaQuery.of(ctx).size.height * 0.92
                : MediaQuery.of(ctx).size.height * 0.78,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeDoc.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              [
                                if (activeDoc.documentNumber.isNotEmpty)
                                  activeDoc.documentNumber,
                                if (activeDoc.revision.isNotEmpty)
                                  activeDoc.revision,
                                if (activeDoc.category.isNotEmpty)
                                  activeDoc.category,
                                titleCaseStatus(activeDoc.status),
                              ].where((s) => s.isNotEmpty).join(' • '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (canUpload &&
                          activeDoc.projectId.isNotEmpty &&
                          activeDoc.id.isNotEmpty)
                        IconButton(
                          tooltip: 'Delete Drawing',
                          icon: isDeleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Color(0xFFDC2626),
                                ),
                          onPressed: isDeleting ? null : deleteDrawing,
                        ),
                      IconButton(
                        tooltip: isFullScreen
                            ? 'Exit Full Screen'
                            : 'Full Screen',
                        icon: Icon(
                          isFullScreen
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                        ),
                        onPressed: () =>
                            setModalState(() => isFullScreen = !isFullScreen),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  if (activeDoc.status.toLowerCase().contains('superseded'))
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDC2626)),
                      ),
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
                  const SizedBox(height: 10),
                  // Preview Area
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: hasUrl && isImage
                          ? Stack(
                              children: [
                                InteractiveViewer(
                                  transformationController: transformCtrl,
                                  minScale: 0.5,
                                  maxScale: 5.0,
                                  child: Center(
                                    child: Image.network(
                                      resolvedUrl,
                                      headers: authHeaders.isEmpty
                                          ? null
                                          : authHeaders,
                                      fit: BoxFit.contain,
                                      loadingBuilder: (_, child, progress) =>
                                          progress == null
                                          ? child
                                          : const Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Text(
                                          'Could not load image preview.',
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Card(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Zoom In',
                                          icon: const Icon(
                                            Icons.zoom_in_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () => transformCtrl.value =
                                              Matrix4.copy(transformCtrl.value)
                                                ..scaleByDouble(
                                                  1.25,
                                                  1.25,
                                                  1.0,
                                                  1.0,
                                                ),
                                        ),
                                        IconButton(
                                          tooltip: 'Zoom Out',
                                          icon: const Icon(
                                            Icons.zoom_out_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () => transformCtrl.value =
                                              Matrix4.copy(transformCtrl.value)
                                                ..scaleByDouble(
                                                  0.8,
                                                  0.8,
                                                  1.0,
                                                  1.0,
                                                ),
                                        ),
                                        IconButton(
                                          tooltip: 'Fit to Screen',
                                          icon: const Icon(
                                            Icons.fit_screen_rounded,
                                            size: 18,
                                          ),
                                          onPressed: () => transformCtrl.value =
                                              Matrix4.identity(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isCad
                                          ? Icons.architecture_rounded
                                          : Icons.picture_as_pdf_rounded,
                                      size: 46,
                                      color: isCad
                                          ? const Color(0xFF1D5CE5)
                                          : const Color(0xFFDC2626),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      activeDoc.fileName.isNotEmpty
                                          ? activeDoc.fileName
                                          : activeDoc.title,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      !hasUrl
                                          ? 'No stored file URL returned by the backend for this record.'
                                          : (isCad
                                                ? 'CAD files (DWG/DXF) are not rendered inline. Download the file to open in a CAD viewer.'
                                                : 'Download the PDF document to inspect all pages in your device PDF viewer.'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                  if (revisions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Revision History (${revisions.length})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: revisions.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final rev = revisions[idx];
                          final isLatest = idx == 0;
                          final isSelected = rev.id == activeDoc.id;
                          return ChoiceChip(
                            selected: isSelected,
                            selectedColor: const Color(0xFF0E382F)
                                .withValues(alpha: 0.14),
                            backgroundColor: isLatest
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFF1F5F9),
                            onSelected: (_) {
                              setModalState(() {
                                activeDoc = rev;
                                transformCtrl.value = Matrix4.identity();
                              });
                            },
                            label: Text(
                              '${rev.revision.isNotEmpty ? rev.revision : 'Rev ${revisions.length - idx}'}${isLatest ? ' (Latest)' : ''} • ${formatDate(rev.createdAt, '')}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: (isSelected || isLatest)
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFF0E382F)
                                    : (isLatest
                                          ? const Color(0xFF065F46)
                                          : AppColors.textPrimary),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (canUpload && onUploadRevision != null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              onUploadRevision();
                            },
                            icon: const Icon(
                              Icons.history_edu_rounded,
                              size: 17,
                            ),
                            label: const Text('New Revision'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0E382F),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: (!hasUrl || isDownloading)
                              ? null
                              : downloadDrawing,
                          icon: isDownloading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.download_rounded, size: 17),
                          label: Text(
                            isDownloading ? 'Downloading...' : 'Download',
                          ),
                        ),
                      ),
                    ],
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
