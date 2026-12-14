import 'package:flutter/material.dart';

import '../../core/models/overview_records.dart';
import 'drawing_viewer_screen.dart';

/// Opens the full-screen interactive Project Drawing Viewer for [document],
/// supporting PDFs, high-res images, unsupported file download/open-with,
/// drawing details, and revision history.
void showDrawingViewerSheet(
  BuildContext context, {
  required ProjectArtifact document,
  VoidCallback? onUploadRevision,
}) {
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => DrawingViewerScreen(
        document: document,
        onUploadRevision: onUploadRevision,
      ),
    ),
  );
}
