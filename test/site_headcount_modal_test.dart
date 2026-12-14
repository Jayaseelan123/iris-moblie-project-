import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/site_update/site_update_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Record Headcount modal renders fields and validates inputs', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState();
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
    state.seedForTest(sites: [site]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('👷‍♂️ Record Headcount'));
    await tester.pumpAndSettle();

    expect(find.text('👷‍♂️ Record Headcount (Attendance)'), findsOneWidget);
    expect(find.text('Trade / Crew *'), findsOneWidget);
    expect(find.text('Worker Count *'), findsOneWidget);
    expect(find.text('Hours *'), findsOneWidget);
    expect(find.text('Date *'), findsOneWidget);
    expect(find.text('Contractor / Company *'), findsOneWidget);
    expect(find.text('Shift *'), findsOneWidget);
    expect(find.text('Worker / Lead Name (Optional)'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Record Headcount'), findsOneWidget);

    // Empty Worker Count triggers validation error
    await tester.tap(find.text('Record Headcount'));
    await tester.pumpAndSettle();
    expect(find.text('Enter contractor or company name.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Contractor / Company *'),
      'ABC Contractors',
    );
    await tester.tap(find.text('Record Headcount'));
    await tester.pumpAndSettle();
    expect(find.text('Worker Count must be a whole number of 0 or more.'), findsOneWidget);

    // Cancel closes modal cleanly
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('👷‍♂️ Record Headcount (Attendance)'), findsNothing);
  });
}
