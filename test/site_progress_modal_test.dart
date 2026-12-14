import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:provider/provider.dart';

void main() {
  SiteItem buildSite() => SiteItem(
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

  testWidgets('Record Progress Update shows empty state when no site activities exist', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final state = AppState();
    state.seedForTest(sites: [site], activities: []);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('🏗️ Progress Update'));
    await tester.pumpAndSettle();

    expect(find.text('🏗️ Record Progress Update'), findsOneWidget);
    expect(
      find.text('No activities available for this site. Sync or configure site activities before recording progress.'),
      findsOneWidget,
    );
    final submitBtn = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Record Progress Update'),
    );
    expect(submitBtn.onPressed, isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('🏗️ Record Progress Update'), findsNothing);
  });

  testWidgets('Record Progress Update renders all 3 fields, unit suffix, and validates quantity', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final state = AppState();
    state.seedForTest(
      sites: [site],
      activities: const [
        ActivityRecord(
          id: 'act-1',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          name: 'Blockwork Masonry',
          status: 'In Progress',
          unit: 'm2',
        ),
        ActivityRecord(
          id: 'act-2',
          siteId: 'site-1',
          ZoneId: 'proj-1',
          name: 'Slab Concrete Pour',
          status: 'Planned',
          unit: 'm3',
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('🏗️ Progress Update'));
    await tester.pumpAndSettle();

    expect(find.text('🏗️ Record Progress Update'), findsOneWidget);
    expect(find.text('Select Activity *'), findsOneWidget);
    expect(find.text('Executed Quantity *'), findsOneWidget);
    expect(find.text('Percent Complete (0–100) *'), findsOneWidget);
    expect(find.text('Field Note / Observations (Optional)'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Record Progress Update'), findsOneWidget);

    // Empty quantity shows validation error
    await tester.tap(find.text('Record Progress Update'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid positive executed quantity (> 0).'), findsOneWidget);

    // Zero quantity shows validation error
    await tester.enterText(find.widgetWithText(TextField, 'Executed Quantity *'), '0');
    await tester.tap(find.text('Record Progress Update'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid positive executed quantity (> 0).'), findsOneWidget);

    // Switching activity updates dropdown and clears prior error
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Slab Concrete Pour (m3)').last);
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid positive executed quantity (> 0).'), findsNothing);

    // Decimal quantity and optional field note are accepted by input fields
    await tester.enterText(find.widgetWithText(TextField, 'Executed Quantity *'), '12.75');
    await tester.enterText(
      find.widgetWithText(TextField, 'Field Note / Observations (Optional)'),
      'North bay pour completed',
    );
    expect(find.text('12.75'), findsOneWidget);
    expect(find.text('North bay pour completed'), findsOneWidget);

    // Cancel closes modal cleanly
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('🏗️ Record Progress Update'), findsNothing);
  });
}
