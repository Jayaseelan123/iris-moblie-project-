import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_Zones_sites_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Organization Admin Zones & Sites renders exact headings, Zone cards, and workflows without overflow',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        Zones: [
          Zone(
            id: 'p1',
            name: 'chennai Zone',
            location: 'chennai',
            clientName: 'Jayaseelan R',
            progress: 0,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
        members: [
          Employee(
            id: 'u1',
            name: 'Srinath',
            role: 'Zone Manager',
            department: 'Office',
            status: 'Active',
            phone: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              key: ValueKey('ps_${size.width}'),
              home: const LiteZonesSitesScreen(
                persona: LitePersona.organizationAdmin,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('Unlimited Zones & Sites'), findsOneWidget);
      expect(find.text('Zones & Sites'), findsWidgets);
      expect(
        find.text(
          'Manage Zone schedules, site start & end dates, and assigned teams.',
        ),
        findsOneWidget,
      );
      expect(find.text('+ New Zone'), findsOneWidget);
      expect(find.text('Add Sites'), findsOneWidget);
      expect(find.text('chennai Zone — ACTIVE'), findsOneWidget);
      expect(
        find.text('Client: Jayaseelan R · chennai · 0 site(s)'),
        findsOneWidget,
      );
      expect(
        find.text('No sites created under this Zone yet.'),
        findsOneWidget,
      );
      expect(find.text('Open Zone'), findsOneWidget);
      expect(find.text('Manage Zone & Team'), findsOneWidget);
      expect(find.text('+ Add Site'), findsOneWidget);

      // 1. Open New Zone and validate required Zone Name
      await tester.tap(find.text('+ New Zone'));
      await tester.pumpAndSettle();
      expect(find.text('New Zone'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Create Zone'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Create Zone'));
      await tester.pumpAndSettle();
      expect(find.text('Zone Name is required.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 2. Open Zone Details
      await tester.tap(find.text('Open Zone'));
      await tester.pumpAndSettle();
      expect(find.text('chennai Zone — ACTIVE'), findsOneWidget);
      expect(find.text('Client: Jayaseelan R'), findsOneWidget);
      expect(find.text('Sites: 0'), findsOneWidget);

      // 3. Open Manage Zone & Team
      await tester.tap(find.text('Manage Zone & Team'));
      await tester.pumpAndSettle();
      expect(find.text('Zone Information'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Srinath'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Srinath'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. Open Add Site and validate required Site Name & exact schedule UI
      await tester.tap(find.text('+ Add Site'));
      await tester.pumpAndSettle();
      expect(find.text('Add Site With Schedule Dates'), findsOneWidget);
      expect(
        find.text(
          'Set Start Date and End Date to track site progress automatically.',
        ),
        findsOneWidget,
      );
      expect(find.text('Site Name *'), findsOneWidget);
      expect(find.text('Location'), findsOneWidget);
      expect(find.text('Start Date'), findsOneWidget);
      expect(find.text('End Date'), findsOneWidget);
      expect(find.text('dd-mm-yyyy'), findsNWidgets(2));
      expect(find.text('Cancel'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.widgetWithText(FilledButton, 'Add Site'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add Site'));
      await tester.pumpAndSettle();
      expect(find.text('Site Name is required.'), findsOneWidget);
    },
  );

  testWidgets(
    'Zones & Sites search button filters Zones and clears cleanly',
    (tester) async {
      final state = AppState()..switchRole(UserRole.organizationAdmin);
      state.seedForTest(
        Zones: [
          Zone(
            id: 'p1',
            name: 'chennai Zone',
            location: 'chennai',
            clientName: 'Jayaseelan R',
            progress: 0,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
          Zone(
            id: 'p2',
            name: 'madurai tower',
            location: 'madurai',
            clientName: 'Arun K',
            progress: 0,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteZonesSitesScreen(
              persona: LitePersona.organizationAdmin,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Search button in app bar
      await tester.tap(find.byTooltip('Search Zones'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);

      // Filter by location/name
      await tester.enterText(find.byType(TextField), 'madurai');
      await tester.pumpAndSettle();
      expect(find.text('madurai tower — ACTIVE'), findsOneWidget);
      expect(find.text('chennai Zone — ACTIVE'), findsNothing);

      // Empty query match shows Clear Search
      await tester.enterText(find.byType(TextField), 'unknown');
      await tester.pumpAndSettle();
      expect(find.text('No Zones match "unknown".'), findsOneWidget);
      await tester.tap(find.text('Clear Search'));
      await tester.pumpAndSettle();
      expect(find.text('chennai Zone — ACTIVE'), findsOneWidget);
      expect(find.text('madurai tower — ACTIVE'), findsOneWidget);
    },
  );
}
