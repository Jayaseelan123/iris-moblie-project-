import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'reporting_models.dart';

class ReportExportPayload {
  const ReportExportPayload({
    required this.organizationName,
    required this.reportType,
    required this.title,
    required this.periodLabel,
    required this.projectName,
    required this.siteName,
    required this.preparedBy,
    required this.status,
    required this.summary,
    required this.aggregated,
    required this.canViewLabour,
    this.reviewedBy,
    this.extraRows = const [],
  });

  final String organizationName;
  final ReportingType reportType;
  final String title;
  final String periodLabel;
  final String projectName;
  final String siteName;
  final String preparedBy;
  final String status;
  final String summary;
  final AggregatedReportData aggregated;
  final bool canViewLabour;
  final String? reviewedBy;
  final List<List<String>> extraRows;
}

class ReportExportResult {
  const ReportExportResult({
    required this.fileName,
    required this.bytes,
    this.savedFilePath,
  });

  final String fileName;
  final Uint8List bytes;
  final String? savedFilePath;
}

/// Real PDF (via `package:pdf`) and Excel-compatible CSV export generator.
class ReportExportService {
  ReportExportService._();

  static String _safeSlug(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static Future<Uint8List> buildPdfBytes(ReportExportPayload payload) async {
    final doc = pw.Document();
    final agg = payload.aggregated;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  payload.organizationName.isEmpty
                      ? 'IRIS Construction Management ERP'
                      : payload.organizationName,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blueGrey700,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${payload.reportType.label}: ${payload.title}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Period: ${payload.periodLabel} (${agg.calendarDays} calendar days, ${agg.workingDaysRepresented} working days)',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const ['Field', 'Value'],
            data: [
              ['Zone / Project', payload.projectName],
              ['Site', payload.siteName],
              ['Prepared By', payload.preparedBy],
              ['Status', payload.status.toUpperCase()],
              if (payload.reviewedBy != null && payload.reviewedBy!.isNotEmpty)
                ['Reviewed / Acknowledged By', payload.reviewedBy!],
              [
                'Planned Progress',
                '${agg.plannedProgressPct.toStringAsFixed(1)}%',
              ],
              [
                'Actual Progress',
                '${agg.actualProgressPct.toStringAsFixed(1)}%',
              ],
              ['Completed Activities', '${agg.completedActivities.length}'],
              ['Pending Activities', '${agg.pendingActivities.length}'],
              [
                'Cement Reconciliation (bags)',
                'Open ${agg.cementOpening.toStringAsFixed(1)} | Rec ${agg.cementReceived.toStringAsFixed(1)} | Used ${agg.cementUsed.toStringAsFixed(1)} | Close ${agg.cementClosing.toStringAsFixed(1)}',
              ],
              if (payload.canViewLabour)
                ['Total Manpower', '${agg.totalManDays} man-days'],
              [
                'Quality Inspections',
                'Total ${agg.qualityTotal} (Passed ${agg.qualityPassed}, Failed ${agg.qualityFailed})',
              ],
              ['Safety Observations', '${agg.safetyObservations}'],
              [
                'Issues & Delays',
                'Open ${agg.openIssues} | Resolved ${agg.resolvedIssues}',
              ],
              [
                'Evidence & Docs',
                '${agg.photoCount} site photo(s), ${agg.documentsCount} document(s)',
              ],
              ...payload.extraRows,
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9.5),
          ),
          if (payload.summary.trim().isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Executive Summary',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(payload.summary, style: const pw.TextStyle(fontSize: 10)),
          ],
          if (agg.dailySummaries.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              'Daily Log Summary',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.TableHelper.fromTextArray(
              headers: const ['Date', 'Activity / Summary'],
              data: [
                for (final e in agg.dailySummaries.entries) [e.key, e.value],
              ],
              cellStyle: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static String buildCsvText(ReportExportPayload payload) {
    final agg = payload.aggregated;
    String esc(Object v) {
      final s = '$v'.replaceAll('"', '""');
      return '"$s"';
    }

    final rows = <List<Object>>[
      ['Organization', payload.organizationName],
      ['Report Type', payload.reportType.label],
      ['Title', payload.title],
      ['Period', payload.periodLabel],
      ['Calendar Days', agg.calendarDays],
      ['Working Days Represented', agg.workingDaysRepresented],
      ['Zone / Project', payload.projectName],
      ['Site', payload.siteName],
      ['Prepared By', payload.preparedBy],
      ['Status', payload.status],
      ['Planned Progress %', agg.plannedProgressPct.toStringAsFixed(1)],
      ['Actual Progress %', agg.actualProgressPct.toStringAsFixed(1)],
      ['Completed Activities', agg.completedActivities.length],
      ['Pending Activities', agg.pendingActivities.length],
      ['Cement Opening (bags)', agg.cementOpening.toStringAsFixed(1)],
      ['Cement Received (bags)', agg.cementReceived.toStringAsFixed(1)],
      ['Cement Used (bags)', agg.cementUsed.toStringAsFixed(1)],
      ['Cement Closing (bags)', agg.cementClosing.toStringAsFixed(1)],
      if (payload.canViewLabour) ['Total Man-Days', agg.totalManDays],
      ['Quality Inspections', agg.qualityTotal],
      ['Quality Passed', agg.qualityPassed],
      ['Quality Failed', agg.qualityFailed],
      ['Safety Observations', agg.safetyObservations],
      ['Open Issues', agg.openIssues],
      ['Resolved Issues', agg.resolvedIssues],
      ['Site Photos', agg.photoCount],
      ['Documents', agg.documentsCount],
      ...payload.extraRows,
    ];
    final buf = StringBuffer('Metric,Value\n');
    for (final r in rows) {
      buf.writeln('${esc(r[0])},${esc(r[1])}');
    }
    return buf.toString();
  }

  static Future<ReportExportResult> exportPdf(
    ReportExportPayload payload, {
    bool saveToDisk = !kIsWeb,
  }) async {
    final bytes = await buildPdfBytes(payload);
    final name =
        'iris_${payload.reportType.key}_${_safeSlug(payload.periodLabel)}.pdf';
    String? savedPath;
    if (saveToDisk && !kIsWeb) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsBytes(bytes, flush: true);
      if (await file.exists()) savedPath = file.path;
    }
    return ReportExportResult(
      fileName: name,
      bytes: bytes,
      savedFilePath: savedPath,
    );
  }

  static Future<ReportExportResult> exportCsv(
    ReportExportPayload payload, {
    bool saveToDisk = !kIsWeb,
  }) async {
    final csv = buildCsvText(payload);
    final bytes = Uint8List.fromList(csv.codeUnits);
    final name =
        'iris_${payload.reportType.key}_${_safeSlug(payload.periodLabel)}.csv';
    String? savedPath;
    if (saveToDisk && !kIsWeb) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsBytes(bytes, flush: true);
      if (await file.exists()) savedPath = file.path;
    }
    return ReportExportResult(
      fileName: name,
      bytes: bytes,
      savedFilePath: savedPath,
    );
  }
}
