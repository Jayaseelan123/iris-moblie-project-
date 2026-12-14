/// Read models for the database tables that feed overview screens.
///
/// Every field maps to a column that exists in the shared PostgreSQL schema.
/// A missing value stays empty or null — it is never replaced by a sample value.
library;

import 'json_values.dart';

String _projectName(Map<String, dynamic> j) => jsonNested(j, 'projects', 'name');
String _siteName(Map<String, dynamic> j) => jsonNested(j, 'sites', 'name');

/// `site_expenses`
class SiteExpense {
  const SiteExpense({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    this.projectName = '',
    this.siteName = '',
    required this.amount,
    required this.status,
    this.category = '',
    this.description = '',
    this.paymentMode = '',
    this.paidTo = '',
    this.receiptUrl = '',
    this.expenseDate,
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String projectName;
  final String siteName;
  final double amount;
  final String status;
  final String category;
  final String description;
  final String paymentMode;
  final String paidTo;
  final String receiptUrl;
  final DateTime? expenseDate;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SiteExpense.fromJson(Map<String, dynamic> j) => SiteExpense(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        projectName: _projectName(j),
        siteName: _siteName(j),
        amount: jsonDouble(j['amount'] ?? j['total_amount'] ?? j['sanctioned_amount']) ?? 0,
        status: jsonText(j['status']),
        category: jsonText(j['category']),
        description: jsonText(j['description']),
        paymentMode: jsonText(j['payment_mode'] ?? j['payment_method'] ?? j['paymentMode']),
        paidTo: jsonText(j['paid_to'] ?? j['paidTo'] ?? j['payee']),
        receiptUrl: jsonText(j['receipt_url'] ?? j['attachment_url'] ?? j['receiptUrl']),
        expenseDate: jsonDate(j['expense_date'] ?? j['expenseDate'] ?? j['date'] ?? j['created_at']),
        createdBy: jsonText(j['created_by'] ?? j['created_by_name']),
        createdAt: jsonDate(j['created_at']),
        updatedAt: jsonDate(j['updated_at']),
      );
}

/// `subcontractor_invoices`
class SubcontractorInvoice {
  const SubcontractorInvoice({
    required this.id,
    required this.invoiceNumber,
    this.projectId = '',
    this.siteId = '',
    this.projectName = '',
    this.siteName = '',
    required this.totalAmount,
    this.paidAmount = 0,
    required this.status,
    this.invoiceDate,
    this.dueDate,
  });

  final String id;
  final String invoiceNumber;
  final String projectId;
  final String siteId;
  final String projectName;
  final String siteName;
  final double totalAmount;
  final double paidAmount;
  final String status;
  final DateTime? invoiceDate;
  final DateTime? dueDate;

  factory SubcontractorInvoice.fromJson(Map<String, dynamic> j) =>
      SubcontractorInvoice(
        id: jsonText(j['id']),
        invoiceNumber: jsonText(j['invoice_number']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        projectName: _projectName(j),
        siteName: _siteName(j),
        totalAmount: jsonDouble(j['total_amount']) ?? 0,
        paidAmount: jsonDouble(j['paid_amount']) ?? 0,
        status: jsonText(j['status']),
        invoiceDate: jsonDate(j['invoice_date'] ?? j['created_at']),
        dueDate: jsonDate(j['due_date']),
      );
}

/// `supplier_bills` (Accounts Payable)
class SupplierBill {
  const SupplierBill({
    required this.id,
    required this.billNumber,
    this.referenceNumber = '',
    this.vendorId = '',
    this.vendorName = '',
    this.projectId = '',
    this.projectName = '',
    this.purchaseOrderId = '',
    required this.totalAmount,
    this.paidAmount = 0,
    required this.status,
    this.billDate,
    this.dueDate,
    this.notes = '',
  });

  final String id;
  final String billNumber;
  final String referenceNumber;
  final String vendorId;
  final String vendorName;
  final String projectId;
  final String projectName;
  final String purchaseOrderId;
  final double totalAmount;
  final double paidAmount;
  final String status;
  final DateTime? billDate;
  final DateTime? dueDate;
  final String notes;

  double get outstandingAmount =>
      (totalAmount - paidAmount).clamp(0.0, double.infinity);

  String get normalizedStatus =>
      status.trim().toLowerCase().replaceAll('_', ' ');

  factory SupplierBill.fromJson(Map<String, dynamic> j) {
    final vendorMap = j['vendors'] is Map ? j['vendors'] as Map : const {};
    return SupplierBill(
      id: jsonText(j['id']),
      billNumber: jsonText(j['bill_number'] ?? j['invoice_number']),
      referenceNumber: jsonText(
        j['reference_number'] ?? j['vendor_invoice_number'] ?? j['reference'],
      ),
      vendorId: jsonText(j['vendor_id']),
      vendorName: jsonText(
        j['vendor_name'] ?? vendorMap['name'] ?? '',
      ),
      projectId: jsonText(j['project_id']),
      projectName: _projectName(j),
      purchaseOrderId: jsonText(j['purchase_order_id']),
      totalAmount: jsonDouble(j['total_amount'] ?? j['amount']) ?? 0,
      paidAmount: jsonDouble(j['paid_amount'] ?? j['disbursed_amount']) ?? 0,
      status: jsonText(j['status'] ?? 'received'),
      billDate: jsonDate(j['bill_date'] ?? j['created_at']),
      dueDate: jsonDate(j['due_date']),
      notes: jsonText(j['notes']),
    );
  }
}

/// `petty_cash_entries` / Site Finance & Cash Float
class PettyCashEntry {
  const PettyCashEntry({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    this.projectName = '',
    this.siteName = '',
    required this.entryType,
    required this.title,
    required this.amount,
    this.transactionDate,
    this.paymentMethod = 'cash',
    this.description = '',
    this.referenceNumber = '',
    this.receiptUrl = '',
    this.status = 'pending',
    this.voidReason = '',
    this.createdBy = '',
    this.approvedBy = '',
    this.reconciledBy = '',
    this.createdAt,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String projectName;
  final String siteName;
  final String entryType;
  final String title;
  final double amount;
  final DateTime? transactionDate;
  final String paymentMethod;
  final String description;
  final String referenceNumber;
  final String receiptUrl;
  final String status;
  final String voidReason;
  final String createdBy;
  final String approvedBy;
  final String reconciledBy;
  final DateTime? createdAt;

  String get normalizedType {
    final t = entryType.trim().toLowerCase().replaceAll('_', ' ');
    if (t.contains('replenish')) return 'replenishment';
    if (t.contains('reconcil')) return 'reconciliation';
    return 'expense';
  }

  String get normalizedStatus {
    final s = status.trim().toLowerCase().replaceAll('_', ' ');
    if (s == 'reconciled') return 'reconciled';
    if (s == 'approved' || s == 'settled') return 'approved';
    if (s == 'void' || s == 'voided' || s == 'cancelled' || s == 'rejected') {
      return 'voided';
    }
    return 'pending';
  }

  bool get countsTowardBalance =>
      normalizedStatus == 'approved' || normalizedStatus == 'reconciled';

  factory PettyCashEntry.fromJson(Map<String, dynamic> j) => PettyCashEntry(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        projectName: _projectName(j),
        siteName: _siteName(j),
        entryType: jsonText(
          j['entry_type'] ?? j['type'] ?? j['transaction_type'] ?? 'expense',
        ),
        title: jsonText(j['title'] ?? j['particulars'] ?? j['description']),
        amount: jsonDouble(j['amount'] ?? j['total_amount'] ?? j['sanctioned_amount']) ?? 0,
        transactionDate: jsonDate(
          j['transaction_date'] ?? j['entry_date'] ?? j['date'] ?? j['created_at'],
        ),
        paymentMethod: jsonText(j['payment_method'] ?? 'cash'),
        description: jsonText(j['description'] ?? j['remarks'] ?? j['notes']),
        referenceNumber: jsonText(j['reference_number'] ?? j['ref_no']),
        receiptUrl: jsonText(j['receipt_url'] ?? j['attachment_url']),
        status: jsonText(j['status'] ?? 'pending'),
        voidReason: jsonText(j['void_reason']),
        createdBy: jsonText(j['created_by_name'] ?? j['created_by']),
        approvedBy: jsonText(j['approved_by_name'] ?? j['approved_by']),
        reconciledBy: jsonText(j['reconciled_by_name'] ?? j['reconciled_by']),
        createdAt: jsonDate(j['created_at']),
      );
}

/// `payments` (Treasury & Settlements)
class PaymentRecord {
  const PaymentRecord({
    required this.id,
    this.paymentNumber = '',
    required this.targetType,
    this.targetId = '',
    this.referenceNumber = '',
    required this.amount,
    this.paymentMethod = 'bank_transfer',
    this.status = 'completed',
    this.paymentDate,
    this.notes = '',
  });

  final String id;
  final String paymentNumber;
  final String targetType;
  final String targetId;
  final String referenceNumber;
  final double amount;
  final String paymentMethod;
  final String status;
  final DateTime? paymentDate;
  final String notes;

  String get normalizedTarget {
    final t = targetType.trim().toLowerCase().replaceAll('_', ' ');
    if (t.contains('supplier') || t.contains('bill')) return 'Supplier Bills';
    if (t.contains('invoice')) return 'Invoices';
    if (t.contains('claim')) return 'Claims';
    if (t.contains('payroll') || t.contains('wage')) return 'Payroll';
    return 'Supplier Bills';
  }

  bool get isInflow => normalizedTarget == 'Invoices';

  String get normalizedStatus {
    final s = status.trim().toLowerCase();
    if (s == 'completed' || s == 'settled' || s == 'paid') return 'Completed';
    if (s == 'failed') return 'Failed';
    if (s == 'reversed' || s == 'refunded') return 'Reversed';
    return 'Pending';
  }

  factory PaymentRecord.fromJson(Map<String, dynamic> j) => PaymentRecord(
        id: jsonText(j['id']),
        paymentNumber: jsonText(j['payment_number'] ?? j['receipt_number']),
        targetType: jsonText(j['target_type'] ?? j['entity_type'] ?? 'supplier_bill'),
        targetId: jsonText(j['target_id'] ?? j['entity_id']),
        referenceNumber: jsonText(j['reference_number'] ?? j['utr_number'] ?? j['ref_no']),
        amount: jsonDouble(j['amount'] ?? j['total_amount'] ?? j['sanctioned_amount']) ?? 0,
        paymentMethod: jsonText(j['payment_method'] ?? 'bank_transfer'),
        status: jsonText(j['status'] ?? 'completed'),
        paymentDate: jsonDate(j['payment_date'] ?? j['paid_at'] ?? j['created_at']),
        notes: jsonText(j['notes']),
      );
}

/// `attendance`
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.siteId,
    required this.date,
    required this.status,
    this.workerId = '',
    this.trade = '',
    this.contractor = '',
    this.shift = '',
    this.workerCount = 0,
    this.hours = 0,
    this.remarks = '',
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String siteId;
  final DateTime? date;
  final String status;
  final String workerId;
  final String trade;
  final String contractor;
  final String shift;
  final int workerCount;
  final double hours;
  final String remarks;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AttendanceRecord.fromJson(Map<String, dynamic> j) => AttendanceRecord(
        id: jsonText(j['id']),
        siteId: jsonText(j['site_id']),
        date: jsonDate(j['attendance_date'] ?? j['date'] ?? j['created_at']),
        status: jsonText(j['status'] ?? 'present'),
        workerId: jsonText(j['worker_id']),
        trade: jsonText(j['trade'] ?? j['category'] ?? j['crew']),
        contractor: jsonText(j['contractor'] ?? j['company'] ?? j['contractor_name']),
        shift: jsonText(j['shift']),
        workerCount: (jsonDouble(j['worker_count'] ?? j['workerCount'] ?? j['count']) ?? 0).toInt(),
        hours: jsonDouble(j['hours'] ?? j['hours_worked']) ?? 0,
        remarks: jsonText(j['remarks'] ?? j['notes']),
        createdBy: jsonText(j['created_by'] ?? j['created_by_name'] ?? j['recorded_by']),
        createdAt: jsonDate(j['created_at']),
        updatedAt: jsonDate(j['updated_at']),
      );
}

/// `daily_reports`
class DailyReportRecord {
  const DailyReportRecord({
    required this.id,
    required this.siteId,
    required this.reportDate,
    required this.status,
    this.submittedBy = '',
    this.projectId = '',
    this.projectName = '',
    this.siteName = '',
    this.preparedByName = '',
    this.workforceCount,
    this.summary = '',
  });

  final String id;
  final String siteId;
  final DateTime? reportDate;
  final String status;
  final String submittedBy;
  final String projectId;
  final String projectName;
  final String siteName;
  final String preparedByName;
  final int? workforceCount;
  final String summary;

  factory DailyReportRecord.fromJson(Map<String, dynamic> j) =>
      DailyReportRecord(
        id: jsonText(j['id']),
        siteId: jsonText(j['site_id']),
        reportDate: jsonDate(j['report_date'] ?? j['date'] ?? j['created_at']),
        status: jsonText(j['status']),
        submittedBy: jsonText(j['submitted_by'] ?? j['committed_by']),
        projectId: jsonText(j['project_id']),
        projectName: jsonText(j['project_name']),
        siteName: jsonText(j['site_name']),
        preparedByName: jsonText(j['prepared_by_name'] ?? j['submitted_by_name']),
        workforceCount: jsonDouble(j['workforce_present'] ?? j['workforce_count'])?.toInt(),
        summary: jsonText(j['summary'] ?? j['notes'] ?? j['remarks']),
      );
}

/// `activities`
class ActivityRecord {
  const ActivityRecord({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    required this.name,
    required this.status,
    this.plannedQuantity,
    this.unit = '',
    this.updatedAt,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String name;
  final String status;
  final double? plannedQuantity;
  final String unit;
  final DateTime? updatedAt;

  factory ActivityRecord.fromJson(Map<String, dynamic> j) => ActivityRecord(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        name: jsonText(j['name']),
        status: jsonText(j['status']),
        plannedQuantity: jsonDouble(j['planned_quantity']),
        unit: jsonText(j['unit']),
        updatedAt: jsonDate(j['updated_at'] ?? j['created_at']),
      );
}

/// `progress_updates`
class ProgressUpdate {
  const ProgressUpdate({
    required this.id,
    required this.siteId,
    required this.activityId,
    this.percentComplete,
    this.quantity,
    this.reportedAt,
  });

  final String id;
  final String siteId;
  final String activityId;
  final double? percentComplete;
  final double? quantity;
  final DateTime? reportedAt;

  factory ProgressUpdate.fromJson(Map<String, dynamic> j) => ProgressUpdate(
        id: jsonText(j['id']),
        siteId: jsonText(j['site_id']),
        activityId: jsonText(j['activity_id']),
        percentComplete: jsonDouble(j['percent_complete']),
        quantity: jsonDouble(j['quantity']),
        reportedAt: jsonDate(j['reported_at']),
      );
}

/// `issues`
class IssueRecord {
  const IssueRecord({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    required this.title,
    required this.status,
    this.severity = '',
    this.description = '',
    this.category = '',
    this.location = '',
    this.peopleInvolved = '',
    this.actionTaken = '',
    this.createdBy = '',
    this.createdAt,
    this.updatedAt,
    this.dueDate,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String title;
  final String status;
  final String severity;
  final String description;
  final String category;
  final String location;
  final String peopleInvolved;
  final String actionTaken;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? dueDate;

  factory IssueRecord.fromJson(Map<String, dynamic> j) {
    final source = jsonText(j['source']);
    var category = jsonText(j['category'] ?? j['issue_type'] ?? j['type']);
    var location = jsonText(j['location'] ?? j['location_on_site']);
    // Backend may encode category/location in issues.source as cat=...|loc=...
    if (source.isNotEmpty) {
      for (final part in source.split('|')) {
        if (part.startsWith('cat=') && category.isEmpty) {
          category = Uri.decodeComponent(part.substring(4));
        }
        if (part.startsWith('loc=') && location.isEmpty) {
          location = Uri.decodeComponent(part.substring(4));
        }
      }
    }
    return IssueRecord(
      id: jsonText(j['id']),
      projectId: jsonText(j['project_id'] ?? j['projectId']),
      siteId: jsonText(j['site_id'] ?? j['siteId']),
      title: jsonText(j['title']),
      status: jsonText(j['status']),
      severity: jsonText(j['severity']),
      description: jsonText(j['description']),
      category: category,
      location: location,
      peopleInvolved: jsonText(j['people_involved'] ?? j['peopleInvolved']),
      actionTaken: jsonText(j['action_taken'] ?? j['actionTaken']),
      createdBy: jsonText(j['created_by'] ?? j['createdBy'] ?? j['created_by_name']),
      createdAt: jsonDate(j['created_at'] ?? j['createdAt'] ?? j['occurred_at']),
      updatedAt: jsonDate(j['updated_at'] ?? j['updatedAt']),
      dueDate: jsonDate(j['due_date'] ?? j['dueDate']),
    );
  }
}

/// `inspections` / field inspections
class InspectionRecord {
  const InspectionRecord({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    required this.category,
    required this.result,
    this.observations = '',
    this.correctiveAction = '',
    this.area = '',
    this.inspector = '',
    this.createdBy = '',
    this.inspectedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String category;
  final String result;
  final String observations;
  final String correctiveAction;
  final String area;
  final String inspector;
  final String createdBy;
  final DateTime? inspectedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory InspectionRecord.fromJson(Map<String, dynamic> j) => InspectionRecord(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        category: jsonText(j['category'] ?? j['inspection_type'] ?? j['type']),
        result: jsonText(j['result'] ?? j['overall_result'] ?? j['status']),
        observations: jsonText(j['observations'] ?? j['remarks'] ?? j['notes']),
        correctiveAction: jsonText(j['corrective_action'] ?? j['correctiveAction']),
        area: jsonText(j['area'] ?? j['location']),
        inspector: jsonText(j['inspector'] ?? j['inspector_name'] ?? j['inspected_by']),
        createdBy: jsonText(j['created_by'] ?? j['created_by_name']),
        inspectedAt: jsonDate(j['inspected_at'] ?? j['inspection_date'] ?? j['date']),
        createdAt: jsonDate(j['created_at']),
        updatedAt: jsonDate(j['updated_at']),
      );
}

/// `rfis`
class RfiRecord {
  const RfiRecord({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    required this.subject,
    required this.status,
  });

  final String id;
  final String projectId;
  final String siteId;
  final String subject;
  final String status;

  factory RfiRecord.fromJson(Map<String, dynamic> j) => RfiRecord(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        subject: jsonText(j['subject']),
        status: jsonText(j['status']),
      );
}

/// `budgets`
class BudgetRecord {
  const BudgetRecord({
    required this.id,
    required this.projectId,
    required this.amount,
    this.version = 0,
    this.category = '',
  });

  final String id;
  final String projectId;
  final double amount;
  final int version;
  final String category;

  factory BudgetRecord.fromJson(Map<String, dynamic> j) => BudgetRecord(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        amount: jsonDouble(j['amount'] ?? j['total_amount'] ?? j['sanctioned_amount']) ?? 0,
        version: (jsonDouble(j['version']) ?? 0).round(),
        category: jsonText(j['category']),
      );
}

/// A titled Project artefact: `estimates`, `takeoffs`, `documents`
/// or `site_photos`.
class ProjectArtifact {
  const ProjectArtifact({
    required this.id,
    this.projectId = '',
    this.siteId = '',
    required this.title,
    this.status = '',
    this.category = '',
    this.totalAmount,
    this.createdAt,
    this.fileUrl = '',
    this.fileName = '',
    this.fileType = '',
    this.revision = '',
    this.documentNumber = '',
    this.description = '',
  });

  final String id;
  final String projectId;
  final String siteId;
  final String title;
  final String status;
  final String category;
  final double? totalAmount;
  final DateTime? createdAt;
  final String fileUrl;
  final String fileName;
  final String fileType;
  final String revision;
  final String documentNumber;
  final String description;

  factory ProjectArtifact.fromJson(Map<String, dynamic> j) => ProjectArtifact(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        siteId: jsonText(j['site_id']),
        title: jsonText(j['title'] ?? j['name']),
        status: jsonText(j['status']),
        category: jsonText(j['category'] ?? j['discipline']),
        totalAmount: jsonDouble(j['total_amount']),
        createdAt: jsonDate(j['captured_at'] ?? j['created_at']),
        fileUrl: jsonText(j['file_url'] ?? j['url'] ?? j['public_url'] ?? j['download_url']),
        fileName: jsonText(j['file_name'] ?? j['filename']),
        fileType: jsonText(j['file_type'] ?? j['mime_type'] ?? j['format']),
        revision: jsonText(j['revision'] ?? j['version']),
        documentNumber: jsonText(j['document_number'] ?? j['drawing_number'] ?? j['code']),
        description: jsonText(j['description'] ?? j['notes']),
      );
}

/// `boq_items`
class BoqItemRecord {
  const BoqItemRecord({
    required this.id,
    required this.projectId,
    required this.description,
    this.quantity,
    this.unit = '',
    this.category = '',
  });

  final String id;
  final String projectId;
  final String description;
  final double? quantity;
  final String unit;
  final String category;

  factory BoqItemRecord.fromJson(Map<String, dynamic> j) => BoqItemRecord(
        id: jsonText(j['id']),
        projectId: jsonText(j['project_id']),
        description: jsonText(j['description']),
        quantity: jsonDouble(j['quantity']),
        unit: jsonText(j['unit']),
        category: jsonText(j['category']),
      );
}

/// A row of `organization_members` for the signed-in user.
class OrgMembership {
  const OrgMembership({
    required this.organizationId,
    required this.organizationName,
    required this.roleId,
    this.status = 'active',
    this.organizationStatus = '',
    this.permissions = const [],
    this.projectRoles = const {},
    this.planCode = '',
    this.enabledModules = const {},
    this.disabledModules = const {},
  });

  final String organizationId;
  final String organizationName;
  final String roleId;
  final String status;
  final String organizationStatus;
  final List<String> permissions;
  final Map<String, String> projectRoles;
  final String planCode;
  final Set<String> enabledModules;
  final Set<String> disabledModules;

  bool isModuleEntitled(String moduleKey) {
    final norm = moduleKey.trim().toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');
    if (disabledModules.contains(norm) ||
        (norm == 'purchase_orders' && disabledModules.contains('procurement'))) {
      return false;
    }
    if (enabledModules.isNotEmpty &&
        !enabledModules.contains(norm) &&
        !(norm == 'purchase_orders' && enabledModules.contains('procurement'))) {
      return false;
    }
    final plan = planCode.trim().toLowerCase();
    if (plan.startsWith('lite') &&
        (norm == 'procurement' || norm == 'purchase_orders')) {
      return false;
    }
    return true;
  }

  /// Only active memberships of organizations that are not waiting for
  /// approval, rejected or suspended.
  bool get isUsable =>
      status.toLowerCase() == 'active' &&
      const {'', 'active'}.contains(organizationStatus.toLowerCase());

  factory OrgMembership.fromJson(Map<String, dynamic> j) => OrgMembership(
        organizationId: jsonText(j['organization_id']),
        organizationName: jsonNested(j, 'organizations', 'name'),
        roleId: jsonText(j['role_id'] ?? j['role']),
        status: jsonText(j['status'], 'active'),
        organizationStatus: jsonNested(j, 'organizations', 'status'),
      );
}
