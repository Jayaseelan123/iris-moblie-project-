import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
      'Record Field Inspection renders types, checklist, results, and validates notes',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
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

    await tester.tap(find.text('📋 Field Inspection'));
    await tester.pumpAndSettle();

    expect(find.text('📋 Record Field Inspection'), findsOneWidget);
    expect(find.text('Inspection Type *'), findsOneWidget);
    expect(find.text('Area / Location *'), findsOneWidget);
    expect(find.text('Result *'), findsOneWidget);
    expect(find.text('Inspector *'), findsOneWidget);
    expect(find.text('Inspector Notes *'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Record Inspection'), findsOneWidget);

    // Verify all 5 inspection types
    await tester.tap(find.text('Foundation Check'));
    await tester.pumpAndSettle();
    expect(find.text('Foundation Check'), findsWidgets);
    expect(find.text('Rebar Inspection'), findsWidgets);
    expect(find.text('Concrete Slump Test'), findsWidgets);
    expect(find.text('Waterproofing Inspection'), findsWidgets);
    expect(find.text('Safety Walk'), findsWidgets);
    await tester.tap(find.text('Rebar Inspection').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Record Inspection'));
    await tester.tap(find.text('Record Inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Enter area or location.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Area / Location *'), 'Block A');
    await tester.enterText(find.widgetWithText(TextField, 'Inspector *'), 'Site Engineer');

    await tester.ensureVisible(find.text('Record Inspection'));
    await tester.tap(find.text('Record Inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Enter inspection observations or findings.'), findsOneWidget);

    await tester.ensureVisible(find.text('PASSED (Compliant)'));
    await tester.tap(find.text('PASSED (Compliant)'));
    await tester.pumpAndSettle();
    expect(find.text('PASSED (Compliant)'), findsWidgets);
    expect(find.text('CONDITIONAL (Minor rectification required)'), findsWidgets);
    expect(find.text('FAILED (Work halted pending resolution)'), findsWidgets);
    await tester.tap(find.text('CONDITIONAL (Minor rectification required)').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Record Inspection'));
    await tester.tap(find.text('Record Inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Enter inspector notes describing the required minor rectification.'), findsOneWidget);

    await tester.ensureVisible(find.text('CONDITIONAL (Minor rectification required)'));
    await tester.tap(find.text('CONDITIONAL (Minor rectification required)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FAILED (Work halted pending resolution)').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Record Inspection'));
    await tester.tap(find.text('Record Inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Enter inspector notes explaining the failure and work stoppage reason.'), findsOneWidget);

    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('📋 Record Field Inspection'), findsNothing);
  });
}
