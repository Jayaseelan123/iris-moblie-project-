import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'Log Site Field Expense renders categories, validates description & INR amount, and cancels cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = SiteItem(
      id: 'site-1',
      name: 'Karthik House',
      ZoneId: 'proj-1',
      ZoneName: 'Karthik Residence',
      location: 'Chennai',
      supervisor: 'Karthik',
      progress: 0.4,
      activeWorkers: 12,
      status: 'Active',
      gpsCoordinates: '',
      lastUpdated: 'Today',
    );
    final state = AppState();
    state.seedForTest(sites: [site]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('💵 Field Expense'));
    await tester.pumpAndSettle();

    expect(find.text('💵 Log Site Field Expense'), findsOneWidget);
    expect(find.text('Category *'), findsOneWidget);
    expect(find.text('Description *'), findsOneWidget);
    expect(find.text('Amount (₹) *'), findsOneWidget);
    expect(find.text('Payment Mode *'), findsOneWidget);
    expect(find.text('Paid To *'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Log Field Expense'), findsOneWidget);

    // Verify categories are present in the dropdown
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    expect(find.text('Labour'), findsWidgets);
    expect(find.text('Transport (Freight / haulage)'), findsWidgets);
    expect(find.text('Food'), findsWidgets);
    expect(find.text('Tools & Consumables'), findsWidgets);
    expect(find.text('Miscellaneous'), findsWidgets);
    await tester.tap(find.text('Tools & Consumables').last);
    await tester.pumpAndSettle();

    // Empty description validation
    await tester.tap(find.text('Log Field Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an expense description.'), findsOneWidget);

    // Valid description + zero amount validation
    await tester.enterText(
      find.widgetWithText(TextField, 'Description *'),
      'Grinder blades and safety gloves',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Amount (₹) *'), '0');
    await tester.tap(find.text('Log Field Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid positive amount in ₹ (> 0).'), findsOneWidget);

    // Decimal precision input (max 2 decimals)
    await tester.enterText(find.widgetWithText(TextField, 'Amount (₹) *'), '1250.50');
    expect(find.text('1250.50'), findsOneWidget);

    // Cancel closes cleanly
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('💵 Log Site Field Expense'), findsNothing);
  });
}
