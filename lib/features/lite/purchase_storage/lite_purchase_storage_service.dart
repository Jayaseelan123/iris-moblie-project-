import 'dart:typed_data';

import '../../../core/api/lite_api.dart';
import '../../../core/models/models.dart';
import '../../../core/services/api_service.dart';

/// Normalized purchase record sourced from authorized backend endpoints
/// (Project Trade Bills, and Organization Purchase Orders when enabled by plan).
class LitePurchaseRecord {
  const LitePurchaseRecord({
    required this.id,
    required this.referenceNumber,
    required this.projectId,
    required this.projectName,
    required this.siteId,
    required this.siteName,
    required this.partyName,
    required this.title,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.taxAmount,
    required this.totalAmount,
    required this.status,
    required this.billDate,
    required this.createdAt,
    required this.description,
    required this.source,
    this.utrNumber = '',
    this.updatedAt,
  });

  final String id;
  final String referenceNumber;
  final String projectId;
  final String projectName;
  final String siteId;
  final String siteName;
  final String partyName;
  final String title;
  final String category;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double taxAmount;
  final double totalAmount;
  final String status; // draft, submitted, approved, rejected, paid
  final DateTime? billDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String description;
  final String source; // 'trade_bill' | 'purchase_order'
  final String utrNumber;

  DateTime? get effectiveDate => billDate ?? createdAt;

  String get normalizedStatus {
    final s = status.trim().toLowerCase();
    if (s == 'settled' || s == 'completed' || s == 'closed') return 'paid';
    if (s == 'pending' || s == 'awaiting_accounts') return 'submitted';
    return s.isEmpty ? 'draft' : s;
  }

  factory LitePurchaseRecord.fromTradeBillJson(
    Map<String, dynamic> j, {
    required String projectId,
    required String projectName,
  }) {
    double numOf(List<String> keys, [double fallback = 0]) {
      for (final k in keys) {
        final v = j[k];
        if (v is num) return v.toDouble();
        if (v != null) {
          final parsed = double.tryParse('$v'.trim());
          if (parsed != null) return parsed;
        }
      }
      return fallback;
    }

    String strOf(List<String> keys, [String fallback = '']) {
      for (final k in keys) {
        final v = j[k];
        if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
          return '$v'.trim();
        }
      }
      return fallback;
    }

    DateTime? dateOf(List<String> keys) {
      for (final k in keys) {
        final v = j[k];
        if (v != null && '$v'.trim().isNotEmpty) {
          final parsed = DateTime.tryParse('$v'.trim());
          if (parsed != null) return parsed.toLocal();
        }
      }
      return null;
    }

    final total = numOf([
      'totalAmount',
      'total_amount',
      'amount',
      'baseAmount',
      'base_amount',
    ]);
    final base = numOf(['baseAmount', 'base_amount'], total);
    final tax = numOf([
      'gstAmount',
      'gst_amount',
      'taxAmount',
      'tax_amount',
    ], (total - base).clamp(0, double.infinity));

    return LitePurchaseRecord(
      id: strOf(['id']),
      referenceNumber: strOf([
        'billNumber',
        'bill_number',
        'referenceNumber',
        'reference_number',
      ], strOf(['id'])),
      projectId: strOf(['projectId', 'project_id'], projectId),
      projectName: projectName,
      siteId: strOf(['siteId', 'site_id']),
      siteName: strOf(['siteName', 'site_name'], 'Zone-wide'),
      partyName: strOf([
        'partyName',
        'party_name',
        'vendorName',
        'vendor_name',
      ], 'Unspecified Party'),
      title: strOf(['title', 'description'], 'Trade Bill'),
      category: strOf([
        'tradeCategory',
        'trade_category',
        'category',
      ], 'general'),
      quantity: numOf(['quantity'], 1),
      unit: strOf(['unit'], 'ls'),
      unitPrice: numOf(['unitPrice', 'unit_price'], base),
      taxAmount: tax,
      totalAmount: total,
      status: strOf(['status'], 'draft'),
      billDate: dateOf(['billDate', 'bill_date']),
      createdAt: dateOf(['createdAt', 'created_at']),
      updatedAt: dateOf(['updatedAt', 'updated_at']),
      description: strOf(['description', 'notes']),
      source: 'trade_bill',
      utrNumber: strOf([
        'utrNumber',
        'utr_number',
        'paymentReference',
        'payment_reference',
      ]),
    );
  }
}

class PurchaseSummaryStats {
  const PurchaseSummaryStats({
    required this.totalCount,
    required this.poCount,
    required this.draftCount,
    required this.pendingCount,
    required this.approvedCount,
    required this.rejectedCount,
    required this.completedCount,
    required this.pendingAmount,
    required this.approvedAmount,
    required this.completedAmount,
    required this.totalAuthorizedAmount,
    required this.byVendor,
    required this.byProject,
    required this.bySite,
    required this.byCategory,
    required this.records,
  });

  final int totalCount;
  final int poCount;
  final int draftCount;
  final int pendingCount;
  final int approvedCount;
  final int rejectedCount;
  final int completedCount;
  final double pendingAmount;
  final double approvedAmount;
  final double completedAmount;
  final double totalAuthorizedAmount;
  final Map<String, ({int count, double amount})> byVendor;
  final Map<String, ({int count, double amount})> byProject;
  final Map<String, ({int count, double amount})> bySite;
  final Map<String, ({int count, double amount})> byCategory;
  final List<LitePurchaseRecord> records;
}

class LiteDigitalFileRecord {
  const LiteDigitalFileRecord({
    required this.id,
    required this.title,
    required this.fileName,
    required this.category,
    required this.sizeBytes,
    required this.projectId,
    required this.projectName,
    required this.createdAt,
    required this.uploadedBy,
    required this.url,
  });

  final String id;
  final String title;
  final String fileName;
  final String category;
  final int sizeBytes;
  final String projectId;
  final String projectName;
  final DateTime? createdAt;
  final String uploadedBy;
  final String url;

  static String normalizeCategory(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('draw') ||
        lower.contains('cad') ||
        lower.contains('arch') ||
        lower.contains('struct')) {
      return 'Drawings';
    }
    if (lower.contains('photo') || lower.contains('site')) return 'Site Photos';
    if (lower.contains('purchase')) return 'Purchase Documents';
    if (lower.contains('invoice') || lower.contains('bill')) return 'Invoices';
    if (lower.contains('contract')) return 'Contracts';
    if (lower.contains('report')) return 'Reports';
    return 'Other Documents';
  }
}

class LiteMaterialStockRecord {
  const LiteMaterialStockRecord({
    required this.siteId,
    required this.siteName,
    required this.projectName,
    required this.openingBags,
    required this.receivedBags,
    required this.issuedBags,
    required this.closingBags,
  });

  final String siteId;
  final String siteName;
  final String projectName;
  final double openingBags;
  final double receivedBags;
  final double issuedBags;
  final double closingBags;
}

class LiteStorageSnapshot {
  const LiteStorageSnapshot({
    required this.capacityBytes,
    required this.usedBytes,
    required this.files,
    required this.materialStocks,
    required this.byCategoryBytes,
    required this.byCategoryCount,
    required this.byProjectBytes,
    required this.byProjectCount,
  });

  final int capacityBytes;
  final int usedBytes;
  final List<LiteDigitalFileRecord> files;
  final List<LiteMaterialStockRecord> materialStocks;
  final Map<String, int> byCategoryBytes;
  final Map<String, int> byCategoryCount;
  final Map<String, int> byProjectBytes;
  final Map<String, int> byProjectCount;

  int get availableBytes => (capacityBytes - usedBytes).clamp(0, capacityBytes);
  double get usagePct =>
      capacityBytes <= 0 ? 0 : (usedBytes / capacityBytes) * 100.0;
}

class PeriodStorageReport {
  const PeriodStorageReport({
    required this.periodStart,
    required this.periodEnd,
    required this.filesUploadedCount,
    required this.storageAddedBytes,
    required this.uploadedFiles,
    required this.byCategoryBytes,
    required this.byCategoryCount,
    required this.byProjectBytes,
    required this.byProjectCount,
    this.historicalSnapshotsAvailable = false,
  });

  final DateTime periodStart;
  final DateTime periodEnd;
  final int filesUploadedCount;
  final int storageAddedBytes;
  final List<LiteDigitalFileRecord> uploadedFiles;
  final Map<String, int> byCategoryBytes;
  final Map<String, int> byCategoryCount;
  final Map<String, int> byProjectBytes;
  final Map<String, int> byProjectCount;

  /// Backend currently does not expose storage_events / deletion logs or
  /// historical daily snapshots, so opening/starting/removed/deleted remain null.
  final bool historicalSnapshotsAvailable;
}

class LitePurchaseStorageService {
  LitePurchaseStorageService({LiteApi? liteApi, ApiService? apiService})
    : _liteApi = liteApi ?? LiteApi(),
      _api = apiService ?? ApiService();

  final LiteApi _liteApi;
  final ApiService _api;

  static const int defaultIncludedStorageBytes =
      10 * 1024 * 1024 * 1024; // 10 GB

  Future<({List<LitePurchaseRecord> records, bool purchaseOrdersDisabled})>
  loadPurchases(List<Project> projects) async {
    final records = <LitePurchaseRecord>[];
    for (final p in projects) {
      final rows = await _liteApi.tradeBills(p.id);
      for (final row in rows) {
        records.add(
          LitePurchaseRecord.fromTradeBillJson(
            row,
            projectId: p.id,
            projectName: p.name,
          ),
        );
      }
    }

    var poDisabled =
        _api.isModuleDisabled('Purchase orders') ||
        _api.isModuleDisabled('procurement');
    if (!poDisabled) {
      final pos = await _api.fetchLivePurchaseOrders();
      poDisabled =
          _api.isModuleDisabled('Purchase orders') ||
          _api.isModuleDisabled('procurement');
      if (pos != null) {
        for (final po in pos) {
          records.add(
            LitePurchaseRecord(
              id: po.id,
              referenceNumber: po.poNumber.isNotEmpty ? po.poNumber : po.id,
              projectId: po.projectId,
              projectName: po.projectName,
              siteId: po.siteId,
              siteName: po.siteName.isNotEmpty ? po.siteName : 'Zone-wide',
              partyName: po.vendor,
              title: po.title,
              category: 'purchase_order',
              quantity: 1,
              unit: 'ls',
              unitPrice: po.amount,
              taxAmount: 0,
              totalAmount: po.amount,
              status: po.status,
              billDate: DateTime.tryParse(po.deliveryDate),
              createdAt: DateTime.tryParse(po.deliveryDate),
              description: po.itemsSummary,
              source: 'purchase_order',
            ),
          );
        }
      }
    }

    records.sort((a, b) {
      final da = a.effectiveDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = b.effectiveDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });
    return (records: records, purchaseOrdersDisabled: poDisabled);
  }

  static DateTime startOfWeek(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  static DateTime endOfWeek(DateTime date) {
    final start = startOfWeek(date);
    return DateTime(start.year, start.month, start.day + 6, 23, 59, 59, 999);
  }

  static DateTime startOfMonth(int year, int month) => DateTime(year, month, 1);

  static DateTime endOfMonth(int year, int month) =>
      DateTime(year, month + 1, 0, 23, 59, 59, 999);

  static PurchaseSummaryStats summarizePurchases(
    List<LitePurchaseRecord> input, {
    DateTime? from,
    DateTime? to,
  }) {
    final filtered = <LitePurchaseRecord>[];
    for (final r in input) {
      if (from != null && to != null) {
        final d = r.effectiveDate;
        if (d == null || d.isBefore(from) || d.isAfter(to)) continue;
      }
      filtered.add(r);
    }

    var poCount = 0;
    var draftCount = 0;
    var pendingCount = 0;
    var approvedCount = 0;
    var rejectedCount = 0;
    var completedCount = 0;
    var pendingAmt = 0.0;
    var approvedAmt = 0.0;
    var completedAmt = 0.0;
    var totalAuthAmt = 0.0;

    final byVendor = <String, ({int count, double amount})>{};
    final byProject = <String, ({int count, double amount})>{};
    final bySite = <String, ({int count, double amount})>{};
    final byCategory = <String, ({int count, double amount})>{};

    void addGroup(
      Map<String, ({int count, double amount})> map,
      String key,
      double amt,
    ) {
      final k = key.trim().isEmpty ? 'Unspecified' : key.trim();
      final prev = map[k];
      map[k] = (
        count: (prev?.count ?? 0) + 1,
        amount: (prev?.amount ?? 0) + amt,
      );
    }

    for (final r in filtered) {
      if (r.source == 'purchase_order') poCount++;
      final st = r.normalizedStatus;
      switch (st) {
        case 'draft':
          draftCount++;
          break;
        case 'submitted':
          pendingCount++;
          pendingAmt += r.totalAmount;
          totalAuthAmt += r.totalAmount;
          break;
        case 'approved':
          approvedCount++;
          approvedAmt += r.totalAmount;
          totalAuthAmt += r.totalAmount;
          break;
        case 'rejected':
        case 'cancelled':
          rejectedCount++;
          break;
        case 'paid':
          completedCount++;
          completedAmt += r.totalAmount;
          totalAuthAmt += r.totalAmount;
          break;
        default:
          pendingCount++;
          pendingAmt += r.totalAmount;
          totalAuthAmt += r.totalAmount;
      }

      // Never include rejected/cancelled/draft in committed vendor/project spend totals
      final countedAmt =
          (st == 'rejected' || st == 'cancelled' || st == 'draft')
          ? 0.0
          : r.totalAmount;
      addGroup(byVendor, r.partyName, countedAmt);
      addGroup(byProject, r.projectName, countedAmt);
      addGroup(bySite, r.siteName, countedAmt);
      addGroup(byCategory, r.category, countedAmt);
    }

    return PurchaseSummaryStats(
      totalCount: filtered.length,
      poCount: poCount,
      draftCount: draftCount,
      pendingCount: pendingCount,
      approvedCount: approvedCount,
      rejectedCount: rejectedCount,
      completedCount: completedCount,
      pendingAmount: pendingAmt,
      approvedAmount: approvedAmt,
      completedAmount: completedAmt,
      totalAuthorizedAmount: totalAuthAmt,
      byVendor: byVendor,
      byProject: byProject,
      bySite: bySite,
      byCategory: byCategory,
      records: filtered,
    );
  }

  Future<LiteStorageSnapshot> loadStorageSnapshot({
    required String? organizationId,
    required List<Project> projects,
    required List<SiteItem> sites,
  }) async {
    final overview = await _liteApi.overview(organizationId: organizationId);

    int parseUsedBytes() {
      final rawBytes =
          overview['storageUsedBytes'] ?? overview['storage_used_bytes'];
      if (rawBytes is num) return rawBytes.round();
      final rawMb =
          overview['storageUsedMb'] ??
          overview['storage_used_mb'] ??
          overview['storageUsed'];
      if (rawMb is num) {
        return (rawMb * 1024 * 1024).round();
      }
      return 0;
    }

    int parseLimitBytes() {
      final rawBytes =
          overview['storageLimitBytes'] ?? overview['storage_limit_bytes'];
      if (rawBytes is num && rawBytes > 0) return rawBytes.round();
      final rawGb = overview['storageLimitGb'] ?? overview['storage_limit_gb'];
      if (rawGb is num && rawGb > 0) {
        return (rawGb * 1024 * 1024 * 1024).round();
      }
      return defaultIncludedStorageBytes;
    }

    final files = <LiteDigitalFileRecord>[];
    final byCatBytes = <String, int>{};
    final byCatCount = <String, int>{};
    final byProjBytes = <String, int>{};
    final byProjCount = <String, int>{};

    var computedFileBytes = 0;
    for (final p in projects) {
      final docs = await _liteApi.projectDocuments(p.id);
      for (final d in docs) {
        final size =
            (d['fileSize'] ??
            d['file_size'] ??
            d['sizeBytes'] ??
            d['size_bytes'] ??
            0);
        final sizeInt = size is num
            ? size.toInt()
            : (int.tryParse('$size') ?? 0);
        final rawCat =
            '${d['category'] ?? d['discipline'] ?? d['fileType'] ?? ''}';
        final cat = LiteDigitalFileRecord.normalizeCategory(rawCat);
        final createdStr =
            '${d['createdAt'] ?? d['created_at'] ?? d['uploadedAt'] ?? ''}';
        final createdAt = DateTime.tryParse(createdStr)?.toLocal();
        final file = LiteDigitalFileRecord(
          id: '${d['id'] ?? ''}',
          title: '${d['title'] ?? d['name'] ?? d['fileName'] ?? 'Document'}',
          fileName: '${d['fileName'] ?? d['file_name'] ?? d['title'] ?? ''}',
          category: cat,
          sizeBytes: sizeInt,
          projectId: p.id,
          projectName: p.name,
          createdAt: createdAt,
          uploadedBy:
              '${d['uploadedByName'] ?? d['uploaded_by_name'] ?? d['uploadedBy'] ?? ''}',
          url: '${d['fileUrl'] ?? d['file_url'] ?? d['url'] ?? ''}',
        );
        files.add(file);
        computedFileBytes += sizeInt;
        byCatBytes[cat] = (byCatBytes[cat] ?? 0) + sizeInt;
        byCatCount[cat] = (byCatCount[cat] ?? 0) + 1;
        byProjBytes[p.name] = (byProjBytes[p.name] ?? 0) + sizeInt;
        byProjCount[p.name] = (byProjCount[p.name] ?? 0) + 1;
      }
    }

    files.sort((a, b) {
      final da = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });

    final stocks = <LiteMaterialStockRecord>[];
    for (final s in sites) {
      try {
        final reg = await _liteApi.cementRegister(s.id);
        double numVal(List<String> keys) {
          for (final k in keys) {
            final v = reg[k];
            if (v is num) return v.toDouble();
            if (v != null) {
              final parsed = double.tryParse('$v');
              if (parsed != null) return parsed;
            }
          }
          return 0;
        }

        final opening = numVal(const ['openingBags', 'opening_bags', 'opening', 'opening_balance']);
        final received = numVal(const ['receivedBags', 'received_bags', 'received', 'received_qty']);
        final issued = numVal(const ['issuedBags', 'issued_bags', 'used', 'used_qty']);
        final closing =
            reg.containsKey('closingBags') ||
                reg.containsKey('closing_bags') ||
                reg.containsKey('closing')
            ? numVal(const ['closingBags', 'closing_bags', 'closing'])
            : (opening + received - issued);
        stocks.add(
          LiteMaterialStockRecord(
            siteId: s.id,
            siteName: s.name,
            projectName: s.projectName,
            openingBags: opening,
            receivedBags: received,
            issuedBags: issued,
            closingBags: closing,
          ),
        );
      } catch (_) {
        // Skip sites where cement-register is unavailable/unauthorized
      }
    }

    final overviewBytes = parseUsedBytes();
    final usedBytes = overviewBytes > 0 ? overviewBytes : computedFileBytes;

    return LiteStorageSnapshot(
      capacityBytes: parseLimitBytes(),
      usedBytes: usedBytes,
      files: files,
      materialStocks: stocks,
      byCategoryBytes: byCatBytes,
      byCategoryCount: byCatCount,
      byProjectBytes: byProjBytes,
      byProjectCount: byProjCount,
    );
  }

  static PeriodStorageReport summarizeStorageForPeriod(
    List<LiteDigitalFileRecord> allFiles, {
    required DateTime start,
    required DateTime end,
  }) {
    final uploaded = <LiteDigitalFileRecord>[];
    final byCatBytes = <String, int>{};
    final byCatCount = <String, int>{};
    final byProjBytes = <String, int>{};
    final byProjCount = <String, int>{};
    var addedBytes = 0;

    for (final f in allFiles) {
      final dt = f.createdAt;
      if (dt == null || dt.isBefore(start) || dt.isAfter(end)) continue;
      uploaded.add(f);
      addedBytes += f.sizeBytes;
      byCatBytes[f.category] = (byCatBytes[f.category] ?? 0) + f.sizeBytes;
      byCatCount[f.category] = (byCatCount[f.category] ?? 0) + 1;
      byProjBytes[f.projectName] =
          (byProjBytes[f.projectName] ?? 0) + f.sizeBytes;
      byProjCount[f.projectName] = (byProjCount[f.projectName] ?? 0) + 1;
    }

    return PeriodStorageReport(
      periodStart: start,
      periodEnd: end,
      filesUploadedCount: uploaded.length,
      storageAddedBytes: addedBytes,
      uploadedFiles: uploaded,
      byCategoryBytes: byCatBytes,
      byCategoryCount: byCatCount,
      byProjectBytes: byProjBytes,
      byProjectCount: byProjCount,
      historicalSnapshotsAvailable: false,
    );
  }

  Future<bool> uploadStorageDocument({
    required String projectId,
    required String title,
    required String category,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final artifact = await _api.uploadProjectDocument(
      projectId,
      title: title,
      documentNumber: 'DOC-${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      revision: 'R0',
      fileName: fileName,
      bytes: bytes,
    );
    return artifact != null;
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
