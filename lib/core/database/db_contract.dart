/// What the app sends to the Next.js API when it creates or changes a record.
///
/// Field names follow the route handlers under `app/api/v1` in the backend
/// source. The backend assigns ids, document numbers and totals.
library;

import '../models/models.dart';
import '../models/overview_records.dart';

class DbStatus {
  DbStatus._();

  static const projects = {'active', 'planning', 'on_hold', 'completed', 'archived'};
  static const sites = {'active', 'completed', 'inactive'};
  static const clientInvoices = {'draft', 'sent', 'partially_paid', 'paid', 'overdue', 'cancelled'};
  static const supplierBills = {'received', 'under_review', 'approved', 'partially_paid', 'paid', 'rejected'};
  static const pettyCashTypes = {'expense', 'replenishment', 'reconciliation'};
  static const paymentTargets = {'client_invoice', 'supplier_bill', 'subcontractor_claim', 'wage_payable'};
  static const purchaseOrders = {'draft', 'submitted', 'approved', 'rejected', 'cancelled', 'closed'};
  static const wagePayables = {'draft', 'submitted', 'approved', 'rejected', 'cancelled', 'settled'};
  static const subcontractorClaims = {'draft', 'submitted', 'under_review', 'approved', 'rejected', 'closed'};
  static const vendors = {'active', 'inactive', 'suspended'};
  static const vendorCategories = {'materials_supplier', 'equipment_rental', 'subcontractor', 'services', 'other'};

  /// `Partially Paid` → `partially_paid`, or null if the database enum
  /// [allowed] has no such value.
  static String? value(String label, Set<String> allowed) {
    final candidate = label.trim().toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');
    return allowed.contains(candidate) ? candidate : null;
  }
}

/// A form submission the database could never accept.
class InvalidWrite implements Exception {
  const InvalidWrite(this.message);
  final String message;
  @override
  String toString() => message;
}

String _status(String label, Set<String> allowed, String what) =>
    DbStatus.value(label, allowed) ??
    (throw InvalidWrite('"$label" is not a valid $what status.'));

/// `yyyy-MM-dd`, or null for free text such as "Today" or an empty field.
String? isoDate(String value) =>
    DateTime.tryParse(value)?.toIso8601String().split('T').first;

/// Trimmed text, or null when empty or one of the app's own placeholders.
String? _text(String value) {
  final v = value.trim();
  return v.isEmpty || v.endsWith('not recorded') || v == 'Not set' ? null : v;
}

String _required(String value, String message) =>
    _text(value) ?? (throw InvalidWrite(message));

double _positive(double value, String message) =>
    value > 0 ? value : (throw InvalidWrite(message));

/// Request bodies. Each throws [InvalidWrite] for input the API would refuse.
class ApiBodies {
  ApiBodies._();

  static Map<String, dynamic> project(Project p,
          {required String organizationId}) =>
      {
        'organizationId': organizationId,
        'name': _required(p.name, 'Enter the Project name.'),
        'location': ?_text(p.location),
        'clientName': ?_text(p.clientName),
        'contractValue': ?p.contractValue?.toString(),
      };

  static Map<String, dynamic> projectUpdate(Project p) => {
        'name': _required(p.name, 'Enter the Project name.'),
        'location': ?_text(p.location),
        'status': _status(p.status, DbStatus.projects, 'Project'),
      };

  static Map<String, dynamic> site(SiteItem s) {
    _required(s.projectId, 'Select the parent Project for this site.');
    return {
      'name': _required(s.name, 'Enter the site name.'),
      'location': ?_text(s.location),
      'timezone': ?_text(s.timezone),
    };
  }

  static Map<String, dynamic> siteUpdate(Map<String, dynamic> updates) {
    final body = {
      for (final key in const ['name', 'location', 'timezone'])
        if (updates[key] != null) key: updates[key],
      if (updates['status'] != null)
        'status': _status('${updates['status']}', DbStatus.sites, 'site'),
    };
    if (body.isEmpty) throw const InvalidWrite('There is nothing to change.');
    return body;
  }

  static Map<String, dynamic> clientInvoice(ClientInvoice i) => {
        'projectId': _required(i.projectId, 'Select the Project to invoice.'),
        'invoiceNumber': ?_text(i.invoiceNumber),
        'clientName': ?_text(i.clientName),
        'title': ?_text(i.notes),
        'baseAmount': _positive(i.amount, 'Enter an invoice amount.'),
        // The form takes the full amount, so no tax is added on top.
        'taxRate': 0,
        'dueDate': ?isoDate(i.dueDate),
        'status': _status(i.status, DbStatus.clientInvoices, 'invoice'),
      };

  static Map<String, dynamic> supplierBill(SupplierBill b) => {
        'vendorId': _required(b.vendorId, 'Select a vendor.'),
        if (_text(b.projectId) != null) 'projectId': b.projectId.trim(),
        if (_text(b.purchaseOrderId) != null)
          'purchaseOrderId': b.purchaseOrderId.trim(),
        if (_text(b.billNumber) != null) 'billNumber': b.billNumber.trim(),
        if (_text(b.referenceNumber) != null)
          'referenceNumber': b.referenceNumber.trim(),
        'totalAmount': _positive(b.totalAmount, 'Enter a valid bill amount.'),
        if (b.billDate != null)
          'billDate': b.billDate!.toIso8601String().split('T').first,
        if (b.dueDate != null)
          'dueDate': b.dueDate!.toIso8601String().split('T').first,
        if (_text(b.notes) != null) 'notes': b.notes.trim(),
      };

  static Map<String, dynamic> pettyCashEntry(PettyCashEntry e) => {
        'projectId': _required(e.projectId, 'Select a project.'),
        'siteId': _required(e.siteId, 'Select a site.'),
        'entryType': _status(e.normalizedType, DbStatus.pettyCashTypes, 'entry type'),
        'title': _required(e.title, 'Enter a title or details.'),
        'amount': _positive(e.amount, 'Enter an amount greater than zero.'),
        if (e.transactionDate != null)
          'transactionDate': e.transactionDate!.toIso8601String().split('T').first,
        if (_text(e.paymentMethod) != null) 'paymentMethod': e.paymentMethod.trim(),
        if (_text(e.description) != null) 'description': e.description.trim(),
        if (_text(e.referenceNumber) != null)
          'referenceNumber': e.referenceNumber.trim(),
        if (_text(e.receiptUrl) != null) 'receiptUrl': e.receiptUrl.trim(),
      };

  static Map<String, dynamic> paymentRecord(PaymentRecord p) => {
        'targetType': _status(p.targetType, DbStatus.paymentTargets, 'payment target'),
        'targetId': _required(p.targetId, 'Select or enter the target record.'),
        'amount': _positive(p.amount, 'Enter a payment amount greater than zero.'),
        if (_text(p.paymentMethod) != null) 'paymentMethod': p.paymentMethod.trim(),
        if (_text(p.referenceNumber) != null)
          'referenceNumber': p.referenceNumber.trim(),
        if (p.paymentDate != null)
          'paymentDate': p.paymentDate!.toIso8601String().split('T').first,
        if (_text(p.notes) != null) 'notes': p.notes.trim(),
      };

  /// Sends line items when provided, or a single lump-sum line otherwise.
  /// The backend creates the order as a draft.
  static Map<String, dynamic> purchaseOrder(ProcurementItem item) {
    final title = _required(item.title, 'Enter what is being ordered.');
    final lineItems = item.items.isNotEmpty
        ? [
            for (final line in item.items)
              {
                'description': _required(line.description, 'Enter item description.'),
                'quantity': _positive(line.quantity, 'Quantity must be greater than zero.'),
                'unit': line.unit.trim().isEmpty ? 'nos' : line.unit.trim(),
                'unitPrice': _positive(line.unitPrice, 'Unit price must be greater than zero.'),
              },
          ]
        : [
            {
              'description': title,
              'quantity': 1,
              'unit': 'ls',
              'unitPrice': _positive(item.amount, 'Enter the order value.'),
            }
          ];
    return {
      'projectId': _required(item.projectId, 'Select the project.'),
      'siteId': ?_text(item.siteId),
      'vendorId': _required(item.vendorId, 'Select a vendor from the list.'),
      'expectedDeliveryDate': ?isoDate(item.deliveryDate),
      'notes': [title, ?_text(item.itemsSummary)].join(' — '),
      'taxRate': item.taxRate,
      'items': lineItems,
    };
  }

  static Map<String, dynamic> wagePayable(WagePayable w) {
    final workerId = _required(w.workerId, 'Select the worker.');
    final start = isoDate(w.periodStart);
    final end = isoDate(w.periodEnd);
    if (start == null || end == null) {
      throw const InvalidWrite('Enter the period as yyyy-mm-dd.');
    }
    if (start.compareTo(end) > 0) {
      throw const InvalidWrite('The period cannot end before it starts.');
    }
    return {
      'workerId': workerId,
      'projectId': ?_text(w.projectId),
      'siteId': ?_text(w.siteId),
      'periodStart': start,
      'periodEnd': end,
      'paymentBasis': 'daily',
      'unitsWorked': _positive(w.totalDays.toDouble(), 'Enter the days worked.').toInt(),
      'ratePerUnit': _positive(w.ratePerDay, 'Enter the rate per day.'),
    };
  }

  /// Sends WBS work items when provided, or a single lump-sum line otherwise.
  /// The backend creates the claim as a draft.
  static Map<String, dynamic> claim(ClaimItem c) {
    final title = _required(c.title, 'Enter the claim title.');
    final workItems = c.items.isNotEmpty
        ? [
            for (final line in c.items)
              {
                'description': _required(line.description, 'Enter work item description.'),
                'quantity': _positive(line.quantity, 'Quantity must be greater than zero.'),
                'unit': line.unit.trim().isEmpty ? 'nos' : line.unit.trim(),
                'unitRate': _positive(line.unitRate, 'Contract rate must be greater than zero.'),
              },
          ]
        : [
            {
              'description': title,
              'quantity': 1,
              'unit': 'ls',
              'unitRate': _positive(c.amount, 'Enter the claim amount.'),
            }
          ];
    final periodNote = (c.periodStart.isNotEmpty && c.periodEnd.isNotEmpty)
        ? 'Valuation Period: ${c.periodStart} to ${c.periodEnd}'
        : '';
    final combinedNotes = [periodNote, ?_text(c.description)]
        .where((s) => s.isNotEmpty)
        .join(' • ');
    return {
      'projectId': _required(c.projectId, 'Select the project.'),
      'siteId': ?_text(c.siteId),
      'vendorId': _required(c.vendorId, 'Select a subcontractor from the list.'),
      'description': title,
      if (combinedNotes.isNotEmpty) 'notes': combinedNotes,
      'items': workItems,
    };
  }

  static Map<String, dynamic> vendor(VendorItem v) => {
        'name': _required(v.name, 'Enter the vendor name.'),
        'category': DbStatus.value(v.category, DbStatus.vendorCategories) ??
            (throw InvalidWrite('"${v.category}" is not a valid vendor category.')),
        if (v.status.isNotEmpty)
          'status': _status(v.status, DbStatus.vendors, 'vendor'),
        'contactName': ?_text(v.contactPerson),
        'contactEmail': ?_text(v.email),
        'contactPhone': ?_text(v.phone),
        'taxId': ?_text(v.gstin),
      };
}
