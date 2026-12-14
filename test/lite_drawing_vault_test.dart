import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_drawings_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'Organization Admin Drawing Vault renders exact headings, empty state, and revision lifecycle without overflow',
    (tester) async {
      final state = AppState();
      state.seedForTest(
        Zones: [
          Zone(
            id: 'p1',
            name: 'chennai Zone',
            location: 'Chennai',
            progress: 40,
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

      // 1. Empty state across 320x640, 360x800, 412x915
      for (final size in [
        const Size(320, 640),
        const Size(360, 800),
        const Size(412, 915),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(
              home: LiteDrawingsScreen(
                persona: LitePersona.organizationAdmin,
                initialDrawings: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(find.text('Drawing Revision Control'), findsOneWidget);
      expect(find.text('Drawing Vault'), findsWidgets);
      expect(
        find.text(
          'Uploading a new revision automatically locks prior revisions as TERMINATED / SUPERSEDED and notifies field teams.',
        ),
        findsOneWidget,
      );
      expect(find.text('chennai Zone'), findsOneWidget);
      expect(find.text('+ Upload Drawing (R0)'), findsOneWidget);
      expect(find.text('Zone Drawings (0)'), findsOneWidget);
      expect(
        find.text('Click a sheet to inspect full revision history'),
        findsOneWidget,
      );
      expect(
        find.text('No drawings uploaded for this Zone yet.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text(
          'Select a drawing on the left to inspect its revision lifecycle.',
        ),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(
          'Select a drawing on the left to inspect its revision lifecycle.',
        ),
        findsOneWidget,
      );

      // 2. Populated state + revision lifecycle inspection on mobile
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteDrawingsScreen(
              key: ValueKey('populated_vault'),
              persona: LitePersona.organizationAdmin,
              initialDrawings: [
                {
                  'id': 'doc1',
                  'Zone_id': 'p1',
                  'title': 'Foundation Plan',
                  'document_number': 'STR-001',
                  'revision': 'R1',
                  'status': 'current',
                },
              ],
              initialVersions: {
                'doc1': [
                  {
                    'revision': 'R0',
                    'status': 'TERMINATED',
                    'created_at': '2026-01-10T10:00:00Z',
                    'uploaded_by_name': 'Design Lead',
                    'notes': 'Initial issue',
                  },
                  {
                    'revision': 'R1',
                    'status': 'CURRENT',
                    'latest': true,
                    'created_at': '2026-02-15T14:30:00Z',
                    'uploaded_by_name': 'Org Admin',
                    'notes': 'Updated footing depth',
                  },
                ],
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Zone Drawings (1)'), findsOneWidget);
      expect(find.text('Foundation Plan'), findsOneWidget);
      expect(find.text('STR-001'), findsOneWidget);
      expect(find.text('R1'), findsOneWidget);

      await tester.tap(find.text('Foundation Plan'));
      await tester.pumpAndSettle();

      expect(find.text('Revision Lifecycle'), findsOneWidget);
      expect(find.text('R0'), findsOneWidget);
      expect(find.text('TERMINATED'), findsOneWidget);
      expect(
        find.text('SUPERSEDED — DO NOT USE FOR EXECUTION'),
        findsOneWidget,
      );
      expect(find.text('Uploaded by: Design Lead'), findsOneWidget);
      expect(find.text('Initial issue'), findsOneWidget);
      expect(find.text('Updated footing depth'), findsOneWidget);
      expect(find.text('Upload New Revision'), findsOneWidget);
    },
  );
}
