import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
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

  testWidgets('Record Material Transaction shows empty state when no materials exist', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final state = AppState();
    state.seedForTest(sites: [site], materials: []);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(home: SiteUpdateScreen(site: site)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('📦 Material Transaction'));
    await tester.pumpAndSettle();

    expect(find.text('📦 Record Material Transaction'), findsOneWidget);
    expect(
      find.text('No materials found in the backend catalogue for this site.'),
      findsOneWidget,
    );
    final submitBtn = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Record Material Transaction'),
    );
    expect(submitBtn.onPressed, isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('📦 Record Material Transaction'), findsNothing);
  });

  testWidgets('Record Material Transaction renders all 5 fields, transaction types, and attachment validation',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final site = buildSite();
    final state = AppState();
    state.seedForTest(
      sites: [site],
      materials: [
        MaterialItem(
          id: 'mat-1',
          name: 'OPC 53 Cement',
          code: 'CEM-53',
          quantity: '45',
          unit: 'bags',
          status: 'In Stock',
          category: 'Cement',
          lastUpdated: 'Today',
        ),
        MaterialItem(
          id: 'mat-2',
          name: 'TMT Steel 12mm',
          code: 'STL-12',
          quantity: '10',
          unit: 'tons',
          status: 'In Stock',
          category: 'Steel',
          lastUpdated: 'Today',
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

    await tester.tap(find.text('📦 Material Transaction'));
    await tester.pumpAndSettle();

    expect(find.text('📦 Record Material Transaction'), findsOneWidget);
    expect(find.textContaining('Photo of delivered material'), findsOneWidget);
    expect(find.text('Photo / Camera'), findsOneWidget);
    expect(find.text('Gallery / File'), findsOneWidget);
    expect(find.text('Transaction Type *'), findsOneWidget);
    expect(find.text('RECEIVE (Delivery to site)'), findsOneWidget);
    expect(find.text('Select Material *'), findsOneWidget);
    expect(find.text('OPC 53 Cement [CEM-53] — 45 bags'), findsOneWidget);
    expect(find.text('Quantity *'), findsOneWidget);
    expect(find.text('PO / Delivery Note Reference'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Record Material Transaction'), findsOneWidget);

    // Switch transaction type to ISSUE and verify stock hint appears
    await tester.tap(find.text('RECEIVE (Delivery to site)'));
    await tester.pumpAndSettle();
    expect(find.text('ISSUE (Material issued from site)'), findsWidgets);
    expect(find.text('RETURNED (Returned to site stock)'), findsWidgets);
    expect(find.text('WASTED (Damaged / wasted)'), findsWidgets);
    await tester.tap(find.text('ISSUE (Material issued from site)').last);
    await tester.pumpAndSettle();
    expect(find.text('Available stock: 45.0 bags'), findsOneWidget);

    // Submitting without quantity shows validation error
    await tester.ensureVisible(find.text('Record Material Transaction'));
    await tester.tap(find.text('Record Material Transaction'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid positive quantity (> 0).'), findsOneWidget);

    // Cancel closes modal cleanly
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('📦 Record Material Transaction'), findsNothing);
  });
}
