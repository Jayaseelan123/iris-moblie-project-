import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'Register Direct Labour Worker opens from Workforce, filters sites by Zone, validates fields, and cancels',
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
          description: 'Tower A construction',
        ),
        Zone(
          id: 'proj-2',
          name: 'Beta Villas',
          location: 'Bengaluru',
          status: 'Active',
          progress: 0.2,
          value: '₹5L',
          startDate: '2026-01-01',
          endDate: '2026-12-31',
          manager: 'Kiran',
          description: 'Villa phase 1',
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
        SiteItem(
          id: 'site-2',
          name: 'Beta East Gate',
          ZoneId: 'proj-2',
          ZoneName: 'Beta Villas',
          location: 'Bengaluru',
          supervisor: 'Kiran',
          progress: 0.2,
          activeWorkers: 5,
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

    await tester.tap(find.byTooltip('Register Worker'));
    await tester.pumpAndSettle();

    expect(find.text('Register Direct Labour Worker'), findsOneWidget);
    expect(find.text('Full Legal Name *'), findsOneWidget);
    expect(find.text('Craft / Trade Specification *'), findsOneWidget);
    expect(find.text('Category *'), findsOneWidget);
    expect(find.text('Payment Basis *'), findsOneWidget);
    expect(find.text('Approved Standard Wage Rate (₹) *'), findsOneWidget);
    expect(find.text('Primary Zone Assignment *'), findsOneWidget);
    expect(find.text('Primary Site Assignment'), findsOneWidget);
    expect(find.text('Contact Phone'), findsOneWidget);
    expect(find.text('Emergency Contact Name'), findsOneWidget);
    expect(find.text('Emergency Contact Phone'), findsOneWidget);

    // Site dropdown only lists Alpha North Block for Alpha Towers
    await tester.ensureVisible(find.text('Primary Site Assignment'));
    await tester.tap(find.text('All Zone Sites / Unassigned'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha North Block'), findsWidgets);
    expect(find.text('Beta East Gate'), findsNothing);
    await tester.tap(find.text('Alpha North Block').last);
    await tester.pumpAndSettle();

    // Switching Zone to Beta Villas resets site and shows Beta East Gate
    await tester.tap(find.text('Alpha Towers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beta Villas').last);
    await tester.pumpAndSettle();
    expect(find.text('All Zone Sites / Unassigned'), findsOneWidget);

    // Empty name validation
    await tester.ensureVisible(find.text('Save Worker'));
    await tester.tap(find.text('Save Worker'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Full Legal Name is required.'));
    expect(find.text('Full Legal Name is required.'), findsOneWidget);

    // Cancel closes cleanly
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Register Direct Labour Worker'), findsNothing);
  });
}
