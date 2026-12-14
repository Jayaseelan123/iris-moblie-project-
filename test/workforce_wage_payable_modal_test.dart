import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'Generate Certified Wage Payable modal renders fields, calculates dynamic payable, validates, and cancels',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.organizationAdmin);
    state.seedForTest(
      Zones: [
        Zone(
          id: 'proj-1',
          name: 'Alpha Towers',
          location: 'Chennai',
          status: 'Active',
          progress: 0.4,
          value: '₹10L',
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          manager: 'Arun',
          description: 'Tower A',
        ),
      ],
      sites: [
        SiteItem(
          id: 'site-1',
          name: 'Alpha North Block',
          ZoneId: 'proj-1',
          ZoneName: 'Alpha Towers',
          location: 'Chennai',
          supervisor: 'Arun',
          progress: 0.4,
          activeWorkers: 10,
          status: 'Active',
          gpsCoordinates: '',
          lastUpdated: 'Today',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: WorkforceScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Generate Wage Payable'));
    await tester.pumpAndSettle();

    expect(find.text('Generate Certified Wage Payable'), findsOneWidget);
    expect(find.text('Worker *'), findsOneWidget);
    expect(find.text('Zone'), findsOneWidget);
    expect(find.text('Site'), findsOneWidget);
    expect(find.text('Period Start Date *'), findsOneWidget);
    expect(find.text('Period End Date *'), findsOneWidget);
    expect(find.text('Units Worked (Days) *'), findsOneWidget);
    expect(find.text('Approved Rate / Unit (₹) *'), findsOneWidget);
    expect(find.text('Adjustments (Overtime / Bonus / Deductions) (₹)'), findsOneWidget);
    expect(find.text('Estimated Payable (Draft)'), findsOneWidget);

    // Dynamic Estimated Payable calculation: 5 * 800 + 250 = ₹4,250
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 6'), '5');
    await tester.enterText(find.widgetWithText(TextField, 'e.g. 800'), '800');
    await tester.enterText(
      find.widgetWithText(TextField, 'Adjustments (Overtime / Bonus / Deductions) (₹)'),
      '250',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('4,250'), findsOneWidget);

    // Validation when worker is not selected
    final genBtn = find.widgetWithText(ElevatedButton, 'Generate Payable');
    await tester.ensureVisible(genBtn);
    await tester.tap(genBtn);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Please select a worker.'));
    expect(find.text('Please select a worker.'), findsOneWidget);

    // Cancel closes cleanly
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Generate Certified Wage Payable'), findsNothing);
  });
}
