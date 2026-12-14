import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/database/db_contract.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/claims/claims_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('ApiBodies.claim sends WBS work items and valuation period notes', () {
    final claim = ClaimItem(
      id: 'clm-1',
      claimNumber: 'CLM-2026-001',
      title: 'Rebar Valuation #1',
      vendorId: 'v-1',
      submittedBy: 'Apex Steel',
      role: 'Subcontractor',
      ZoneId: 'p-1',
      ZoneName: 'Tower A',
      siteId: 's-1',
      siteName: 'North Site',
      amount: 10000,
      retentionPercentage: 5,
      periodStart: '2026-11-01',
      periodEnd: '2026-11-30',
      items: const [
        ClaimWorkItem(
          description: '2nd Floor Rebar Binding',
          unit: 'tons',
          quantity: 5,
          unitRate: 2000,
        ),
      ],
      status: 'Draft',
      submissionDate: '2026-12-01',
      category: 'Progress Valuation',
      description: 'Checked by site engineer',
    );

    final body = ApiBodies.claim(claim);
    expect(body['ZoneId'], 'p-1');
    expect(body['siteId'], 's-1');
    expect(body['vendorId'], 'v-1');
    expect(body['description'], 'Rebar Valuation #1');
    expect(body['notes'], contains('Valuation Period: 2026-11-01 to 2026-11-30'));
    expect(body['items'], [
      {
        'description': '2nd Floor Rebar Binding',
        'quantity': 5.0,
        'unit': 'tons',
        'unitRate': 2000.0,
      }
    ]);
  });

  testWidgets(
      'Create Subcontractor Valuation Claim modal adds WBS items, calculates retention, and validates on mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest(
      Zones: [
        Zone(
          id: 'p-1',
          name: 'Tower A',
          location: 'Chennai',
          status: 'Active',
          progress: 0.4,
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          value: '₹1,00,000',
          manager: 'Admin',
          description: 'Main tower',
        ),
      ],
      vendors: [
        VendorItem(
          id: 'v-1',
          name: 'Apex Subcontractors',
          category: 'subcontractor',
          contactPerson: 'Raj',
          email: 'raj@example.com',
          phone: '9876543210',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ClaimsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Subcontractor Claim').first);
    await tester.pumpAndSettle();

    expect(find.text('Create Subcontractor Valuation Claim'), findsOneWidget);
    expect(find.text('Work Breakdown Schedule (WBS) *'), findsOneWidget);
    expect(find.text('Work Item #1'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Qty *').first, '4');
    await tester.enterText(
      find.widgetWithText(TextField, 'Contract Rate (₹) *').first,
      '1000',
    );
    await tester.pumpAndSettle();

    // Gross = 4,000.00; 5% Retention = 200.00; Net Certified Payable = 3,800.00
    expect(find.text('Work Value: ₹4,000.00'), findsOneWidget);
    expect(find.text('₹4,000.00'), findsOneWidget);
    expect(find.text('- ₹200.00'), findsOneWidget);
    expect(find.text('₹3,800.00'), findsOneWidget);

    // Add second WBS item row
    final addWorkBtn = find.text('+ Add Work Item');
    await tester.ensureVisible(addWorkBtn);
    await tester.tap(addWorkBtn);
    await tester.pumpAndSettle();
    expect(find.text('Work Item #2'), findsOneWidget);

    // Submitting without subcontractor / title / dates shows inline validation error
    final submitBtn = find.widgetWithText(ElevatedButton, 'Create Valuation Claim');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();
    expect(find.text('Please select a subcontractor trade partner.'), findsOneWidget);
  });
}
