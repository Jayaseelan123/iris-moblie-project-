import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/json_values.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/workforce/workforce_screen.dart';
import 'package:provider/provider.dart';

void main() {
  test('WorkerOption.fromJson parses full roster fields', () {
    final worker = WorkerOption.fromJson({
      'id': 'w-1',
      'name': 'Ramesh Kumar',
      'trade': 'Mason',
      'category': 'Skilled Craftsman',
      'payment_basis': 'daily',
      'wage_rate': 950,
      'status': 'active',
      'Zone_id': 'proj-1',
      'Zone_name': 'Alpha Towers',
      'site_id': 'site-1',
      'site_name': 'Alpha North Block',
      'phone': '9876543210',
      'emergency_contact_name': 'Suresh',
      'emergency_contact_phone': '9876500000',
    });

    expect(worker.id, 'w-1');
    expect(worker.name, 'Ramesh Kumar');
    expect(worker.trade, 'Mason');
    expect(worker.category, 'Skilled Craftsman');
    expect(worker.paymentBasis, 'daily');
    expect(worker.dailyRate, 950.0);
    expect(worker.isActive, isTrue);
    expect(worker.ZoneId, 'proj-1');
    expect(worker.ZoneName, 'Alpha Towers');
    expect(worker.siteId, 'site-1');
    expect(worker.siteName, 'Alpha North Block');
    expect(worker.phone, '9876543210');
    expect(worker.emergencyContactName, 'Suresh');
    expect(worker.emergencyContactPhone, '9876500000');
  });

  testWidgets(
      'Worker Trade Roster tab displays seeded workers, filters by status/search, and opens details/edit',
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
      workers: const [
        WorkerOption(
          id: 'w-1',
          name: 'Ramesh Kumar',
          trade: 'Mason',
          category: 'Skilled Craftsman',
          paymentBasis: 'daily',
          dailyRate: 950,
          status: 'active',
          ZoneId: 'proj-1',
          ZoneName: 'Alpha Towers',
          siteId: 'site-1',
          siteName: 'Alpha North Block',
          phone: '9876543210',
        ),
        WorkerOption(
          id: 'w-2',
          name: 'Vikram Singh',
          trade: 'Electrician',
          category: 'Skilled Craftsman',
          paymentBasis: 'hourly',
          dailyRate: 180,
          status: 'inactive',
          ZoneId: 'proj-1',
          ZoneName: 'Alpha Towers',
          phone: '9123456789',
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

    // Switch to Worker Trade Roster tab
    expect(find.text('Worker Trade Roster (2)'), findsOneWidget);
    await tester.ensureVisible(find.text('Worker Trade Roster (2)'));
    await tester.tap(find.text('Worker Trade Roster (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Vikram Singh'), findsOneWidget);
    expect(find.text('Mason • Skilled Craftsman'), findsOneWidget);
    expect(find.text('${formatInr(950)}/day'), findsOneWidget);
    expect(find.text('${formatInr(180)}/hr'), findsOneWidget);

    // Filter by Active status
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Active'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Active'));
    await tester.pumpAndSettle();
    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Vikram Singh'), findsNothing);

    // Reset to All Workers
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'All Workers'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'All Workers'));
    await tester.pumpAndSettle();
    expect(find.text('Vikram Singh'), findsOneWidget);

    // Open details sheet for Ramesh Kumar
    await tester.ensureVisible(find.text('Details').first);
    await tester.tap(find.text('Details').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Worker'), findsOneWidget);
    expect(find.text('9876543210'), findsWidgets);

    // Open Edit Worker modal from details sheet
    await tester.tap(find.text('Edit Worker'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Worker Profile'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('Worker Trade Roster hides manage actions for read-only role', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState()..switchRole(UserRole.teamMember);
    state.seedForTest(
      workers: const [
        WorkerOption(
          id: 'w-1',
          name: 'Ramesh Kumar',
          trade: 'Mason',
          category: 'Skilled Craftsman',
          paymentBasis: 'daily',
          dailyRate: 950,
          status: 'active',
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

    await tester.ensureVisible(find.text('Worker Trade Roster (1)'));
    await tester.tap(find.text('Worker Trade Roster (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Ramesh Kumar'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
  });
}
