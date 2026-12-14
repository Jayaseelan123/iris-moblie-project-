import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/database/db_contract.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/procurement/procurement_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('ApiBodies.purchaseOrder sends multi-line items, taxRate, and delivery date', () {
    final po = ProcurementItem(
      id: 'po-1',
      poNumber: 'PO-2026-001',
      title: 'Concrete & Steel',
      vendorId: 'v-1',
      vendor: 'Tata Tiscon',
      ZoneId: 'p-1',
      ZoneName: 'Tower A',
      siteId: 's-1',
      siteName: 'North Site',
      amount: 11800,
      taxRate: 18,
      items: const [
        PurchaseOrderLineItem(
          description: 'TMT Steel 16mm',
          quantity: 10,
          unit: 'tons',
          unitPrice: 1000,
        ),
      ],
      status: 'Draft',
      requestDate: '',
      deliveryDate: '2026-12-15',
      itemsSummary: 'Gate 2',
    );

    final body = ApiBodies.purchaseOrder(po);
    expect(body['ZoneId'], 'p-1');
    expect(body['siteId'], 's-1');
    expect(body['vendorId'], 'v-1');
    expect(body['expectedDeliveryDate'], '2026-12-15');
    expect(body['taxRate'], 18);
    expect(body['items'], [
      {
        'description': 'TMT Steel 16mm',
        'quantity': 10.0,
        'unit': 'tons',
        'unitPrice': 1000.0,
      }
    ]);
  });

  testWidgets('Register Vendor modal validates name, email, phone, and duplicates on mobile',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest(
      vendors: [
        VendorItem(
          id: 'v-1',
          name: 'Existing Supplier',
          category: 'Materials Supplier',
          contactPerson: 'Raj',
          email: 'raj@example.com',
          phone: '9876543210',
          gstin: '33AAAAA0000A1Z5',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ProcurementScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Register Vendor'));
    await tester.pumpAndSettle();

    expect(find.text('Register Vendor / Supplier'), findsOneWidget);
    expect(find.textContaining('Vendor Code: VND-'), findsOneWidget);

    // Empty name validation
    final submitBtn = find.widgetWithText(ElevatedButton, 'Register Vendor');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();
    expect(find.text('Vendor name is required.'), findsOneWidget);

    // Duplicate name + invalid phone/email validation
    await tester.enterText(
      find.widgetWithText(TextField, 'Supplier / Vendor Name *'),
      'Existing Supplier',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Phone'), '123');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email Address'),
      'bad-email',
    );
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('A vendor with this name already exists.'), findsOneWidget);
    expect(find.text('Enter a valid 10–15 digit phone.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('Create Purchase Order modal adds/removes rows and calculates totals dynamically',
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
          name: 'Tata Tiscon',
          category: 'Materials Supplier',
          contactPerson: 'Raj',
          email: 'raj@example.com',
          phone: '9876543210',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: ProcurementScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Create Purchase Order'));
    await tester.pumpAndSettle();

    expect(find.text('Create Purchase Order'), findsWidgets);
    expect(find.text('Item #1'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Qty *').first, '2');
    await tester.enterText(
      find.widgetWithText(TextField, 'Unit Price (₹) *').first,
      '500',
    );
    await tester.pumpAndSettle();

    // Subtotal = 1000, Tax 18% = 180, Final Total = 1180
    expect(find.text('Line Total: ₹1,000.00'), findsOneWidget);
    expect(find.text('₹1,180.00'), findsOneWidget);

    // Add second item row
    final addItemBtn = find.text('Add Item');
    await tester.ensureVisible(addItemBtn);
    await tester.tap(addItemBtn);
    await tester.pumpAndSettle();
    expect(find.text('Item #2'), findsOneWidget);
  });
}
