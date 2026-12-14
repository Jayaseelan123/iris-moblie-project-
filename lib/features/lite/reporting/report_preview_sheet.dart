import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import 'report_export_service.dart';

/// Shared preview and real PDF/CSV export sheet for all IRIS report types.
class ReportPreviewSheet extends StatefulWidget {
  const ReportPreviewSheet({
    super.key,
    required this.payload,
    required this.canExport,
  });

  final ReportExportPayload payload;
  final bool canExport;

  static Future<void> show(
    BuildContext context, {
    required ReportExportPayload payload,
    required bool canExport,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          ReportPreviewSheet(payload: payload, canExport: canExport),
    );
  }

  @override
  State<ReportPreviewSheet> createState() => _ReportPreviewSheetState();
}

class _ReportPreviewSheetState extends State<ReportPreviewSheet> {
  bool _exporting = false;
  String? _exportMessage;
  String? _exportError;

  Future<void> _exportPdf() async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _exportMessage = null;
      _exportError = null;
    });
    try {
      final res = await ReportExportService.exportPdf(widget.payload);
      if (!mounted) return;
      final sizeKb = (res.bytes.lengthInBytes / 1024).toStringAsFixed(1);
      setState(() {
        _exporting = false;
        _exportMessage = res.savedFilePath != null
            ? 'PDF generated ($sizeKb KB): ${res.savedFilePath}'
            : 'PDF generated ($sizeKb KB): ${res.fileName}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _exportError = 'PDF export failed: $e';
      });
    }
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _exportMessage = null;
      _exportError = null;
    });
    try {
      final res = await ReportExportService.exportCsv(widget.payload);
      await Clipboard.setData(
        ClipboardData(text: ReportExportService.buildCsvText(widget.payload)),
      );
      if (!mounted) return;
      final sizeKb = (res.bytes.lengthInBytes / 1024).toStringAsFixed(1);
      setState(() {
        _exporting = false;
        _exportMessage = res.savedFilePath != null
            ? 'Excel CSV saved ($sizeKb KB) & copied: ${res.savedFilePath}'
            : 'Excel CSV generated ($sizeKb KB) & copied to clipboard.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _exportError = 'CSV export failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final agg = p.aggregated;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.reportType.label} Preview',
                        style: AppTokens.h2,
                      ),
                      Text(
                        '${p.organizationName} · ${p.periodLabel}',
                        style: AppTokens.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                _SectionCard(
                  title: 'Report Header',
                  rows: [
                    ('Organization', p.organizationName),
                    ('Report Type', p.reportType.label),
                    ('Title', p.title),
                    ('Period', '${p.periodLabel} (${agg.calendarDays} days)'),
                    (
                      'Working Days Represented',
                      '${agg.workingDaysRepresented}',
                    ),
                    ('Zone / Project', p.projectName),
                    ('Site', p.siteName),
                    ('Prepared By', p.preparedBy),
                    ('Status', p.status.toUpperCase()),
                    if (p.reviewedBy != null && p.reviewedBy!.isNotEmpty)
                      ('Reviewed / Acknowledged By', p.reviewedBy!),
                  ],
                ),
                const SizedBox(height: 10),
                _SectionCard(
                  title: 'Progress & Material Summary',
                  rows: [
                    (
                      'Planned vs Actual Progress',
                      '${agg.plannedProgressPct.toStringAsFixed(1)}% vs ${agg.actualProgressPct.toStringAsFixed(1)}%',
                    ),
                    (
                      'Completed Activities',
                      '${agg.completedActivities.length}',
                    ),
                    ('Pending Activities', '${agg.pendingActivities.length}'),
                    (
                      'Cement Stock (bags)',
                      'Open ${agg.cementOpening.toStringAsFixed(1)} · Rec ${agg.cementReceived.toStringAsFixed(1)} · Used ${agg.cementUsed.toStringAsFixed(1)} · Close ${agg.cementClosing.toStringAsFixed(1)}',
                    ),
                    ('Catalogue Materials', '${agg.materialsCount}'),
                  ],
                ),
                const SizedBox(height: 10),
                _SectionCard(
                  title: 'Quality, Safety & Evidence',
                  rows: [
                    if (p.canViewLabour)
                      ('Total Manpower', '${agg.totalManDays} man-days')
                    else
                      ('Manpower', 'Restricted by role permissions'),
                    (
                      'Quality Inspections',
                      '${agg.qualityTotal} total (${agg.qualityPassed} passed, ${agg.qualityFailed} failed)',
                    ),
                    ('Safety Observations', '${agg.safetyObservations}'),
                    (
                      'Issues & Delays',
                      '${agg.openIssues} open · ${agg.resolvedIssues} resolved',
                    ),
                    (
                      'Supporting Evidence',
                      '${agg.photoCount} photo(s) · ${agg.documentsCount} document(s)',
                    ),
                  ],
                ),
                if (p.summary.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _SectionCard(
                    title: 'Executive Summary',
                    rows: [('Notes', p.summary.trim())],
                  ),
                ],
                if (_exportMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.success),
                    ),
                    child: Text(
                      _exportMessage!,
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (_exportError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      _exportError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.canExport) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _exporting ? null : _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: Text(_exporting ? 'Exporting…' : 'Export PDF'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _exporting ? null : _exportCsv,
                    icon: const Icon(Icons.table_chart_outlined, size: 18),
                    label: const Text('Export Excel CSV'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(r.$1, style: AppTokens.caption),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: Text(
                      r.$2,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Reusable white bordered section card for reporting workflows.
class ReportingSectionCard extends StatelessWidget {
  const ReportingSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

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
          Text(title, style: AppTokens.h2),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: AppTokens.caption),
          ],
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
