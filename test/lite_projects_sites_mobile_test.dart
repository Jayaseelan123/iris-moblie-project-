import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_projects_sites_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'LiteProjectsSitesScreen renders cleanly across narrow mobile widths and supports search/filter/navigation',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        projects: [
          Project(
            id: 'p1',
            name: 'Metro Phase 1 Expansion',
            clientName: 'CMRL',
            location: 'Chennai',
            progress: 45,
            status: 'active',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
          Project(
            id: 'p2',
            name: 'Adyar Bridge Rehab',
            clientName: 'Highways Dept',
            location: 'Adyar',
            progress: 100,
            status: 'completed',
            startDate: '2025-01-01',
            endDate: '2025-12-01',
            value: 'Not recorded',
            manager: '',
            description: '',
          ),
        ],
        sites: [
          SiteItem(
            id: 's1',
            name: 'Central Depot',
            projectId: 'p1',
            projectName: 'Metro Phase 1 Expansion',
            location: 'Chennai',
            supervisor: '',
            progress: 45,
            activeWorkers: 18,
            status: 'active',
            gpsCoordinates: '',
            lastUpdated: 'Today',
          ),
        ],
      );
      addTearDown(state.dispose);

      // Verify 320x640, 360x800, 412x915 + 1.3x large text without overflow
      for (final size in const [
        Size(320, 640),
        Size(360, 800),
        Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: size.width == 320
                    ? const TextScaler.linear(1.3)
                    : TextScaler.noScaling,
              ),
              child: const MaterialApp(
                home: LiteProjectsSitesScreen(
                  persona: LitePersona.organizationAdmin,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      // Complete stat labels & subscription card visible
      expect(find.text('Total Projects'), findsOneWidget);
      expect(find.text('Active'), findsWidgets);
      expect(find.text('Total Sites'), findsOneWidget);
      expect(find.text('Team'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);

      // Filter by Completed
      await tester.ensureVisible(find.text('Completed').first);
      await tester.tap(find.text('Completed').first);
      await tester.pumpAndSettle();
      expect(find.text('Adyar Bridge Rehab'), findsOneWidget);
      expect(find.text('Metro Phase 1 Expansion'), findsNothing);

      // Reset to All & search
      await tester.tap(find.text('All').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Metro');
      await tester.pumpAndSettle();
      expect(find.text('Metro Phase 1 Expansion'), findsOneWidget);
      expect(find.text('Adyar Bridge Rehab'), findsNothing);

      // Open Project Details
      await tester.ensureVisible(find.text('Open Project').first);
      await tester.tap(find.text('Open Project').first);
      await tester.pumpAndSettle();
      expect(find.text('Manage Zone & Team'), findsOneWidget);
    },
  );
}
