/// The independently loaded data sets behind the overview screens.
enum DataSource {
  projects('Projects'),
  sites('Sites'),
  members('Team members'),
  invoices('Client invoices'),
  purchaseOrders('Purchase orders'),
  vendors('Vendors'),
  wages('Wage payables'),
  claims('Subcontractor claims'),
  subcontractorInvoices('Subcontractor invoices'),
  supplierBills('Supplier bills'),
  pettyCash('Petty cash & float'),
  payments('Payments & settlements'),
  siteExpenses('Site expenses'),
  attendance('Attendance'),
  dailyReports('Daily reports'),
  activities('Activities'),
  progress('Progress updates'),
  issues('Issues'),
  inspections('Field inspections'),
  rfis('RFIs'),
  budgets('Budgets'),
  estimates('Estimates'),
  takeoffs('Takeoffs'),
  boq('BOQ items'),
  documents('Documents'),
  sitePhotos('Site photos'),
  materials('Materials'),
  auditLogs('Audit logs'),
  invitations('Invitations');

  const DataSource(this.label);

  final String label;
}
