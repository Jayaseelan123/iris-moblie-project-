import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_drawings_screen.dart';
import 'package:fudho_app/shared/components/drawing_viewer_screen.dart';
import 'package:provider/provider.dart';

AppState _seededState() {
  final state = AppState();
  state.seedForTest(
    projects: [
      Project(
        id: 'p1',
        name: 'Chennai Zone',
        location: 'Chennai',
        progress: 50,
        status: 'active',
        startDate: '2026-01-01',
        endDate: '2026-12-31',
        value: 'Not recorded',
        manager: '',
        description: '',
      ),
    ],
    sites: [
      SiteItem(
        id: 's1',
        name: 'Block A',
        projectId: 'p1',
        projectName: 'Chennai Zone',
        location: 'Chennai',
        supervisor: '',
        progress: 50,
        activeWorkers: 10,
        status: 'active',
        gpsCoordinates: '',
        lastUpdated: '',
      ),
    ],
  );
  return state;
}

void main() {
  testWidgets(
    'LiteDrawingsScreen filters by search, category, superseded status, and sort',
    (tester) async {
      final state = _seededState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteDrawingsScreen(
              persona: LitePersona.siteEngineer,
              initialDrawings: [
                {
                  'id': 'd1',
                  'projectId': 'p1',
                  'projectName': 'Chennai Zone',
                  'title': 'Foundation Layout',
                  'documentNumber': 'STR-101',
                  'category': 'Structural',
                  'revision': 'R2',
                  'status': 'current',
                  'created_at': '2026-04-10T10:00:00Z',
                },
                {
                  'id': 'd2',
                  'projectId': 'p1',
                  'projectName': 'Chennai Zone',
                  'title': 'Old Ground Plan',
                  'documentNumber': 'ARC-099',
                  'category': 'Architectural',
                  'revision': 'R0',
                  'status': 'superseded',
                  'created_at': '2026-04-01T10:00:00Z',
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Foundation Layout'), findsOneWidget);
      expect(find.text('Old Ground Plan'), findsOneWidget);
      expect(
        find.text('SUPERSEDED — DO NOT USE FOR EXECUTION'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilterChip, 'Structural'));
      await tester.pumpAndSettle();
      expect(find.text('Foundation Layout'), findsOneWidget);
      expect(find.text('Old Ground Plan'), findsNothing);

      await tester.tap(find.widgetWithText(FilterChip, 'All').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ARC-099');
      await tester.pumpAndSettle();
      expect(find.text('Old Ground Plan'), findsOneWidget);
      expect(find.text('Foundation Layout'), findsNothing);
    },
  );

  testWidgets(
    'DrawingViewerScreen displays Details, Revision History with superseded warning, CAD fallback, PDF error/retry, and role menu',
    (tester) async {
      final state = _seededState();
      addTearDown(state.dispose);

      final cadDoc = const ProjectArtifact(
        id: 'd-cad',
        projectId: 'p1',
        siteId: 's1',
        title: 'Beam Schedule CAD',
        documentNumber: 'STR-202',
        category: 'Structural',
        revision: 'R1',
        status: 'superseded',
        fileName: 'beam_schedule.dwg',
        fileType: 'dwg',
        fileUrl: 'https://example.com/beam_schedule.dwg',
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: DrawingViewerScreen(
              document: cadDoc,
              versionsLoader: (pId, dId) async => [
                {
                  'id': 'd-cad-r2',
                  'revision': 'R2',
                  'latest': true,
                  'notes': 'Updated stirrup spacing',
                },
                {
                  'id': 'd-cad',
                  'revision': 'R1',
                  'latest': false,
                  'superseded': true,
                  'notes': 'Initial issue',
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Superseded banner & CAD fallback (never blank)
      expect(
        find.text('SUPERSEDED — DO NOT USE FOR EXECUTION'),
        findsOneWidget,
      );
      expect(find.text('Open Externally'), findsOneWidget);
      // No upload/delete menu without designUpload permission
      expect(find.byType(PopupMenuButton<String>), findsNothing);

      // Details sheet
      await tester.tap(find.byTooltip('Drawing Details'));
      await tester.pumpAndSettle();
      expect(find.text('Drawing Number'), findsOneWidget);
      expect(find.text('STR-202'), findsOneWidget);
      expect(find.text('Chennai Zone'), findsOneWidget);
      Navigator.of(tester.element(find.text('STR-202'))).pop();
      await tester.pumpAndSettle();

      // Revision history sheet
      await tester.tap(find.byTooltip('Revision History'));
      await tester.pumpAndSettle();
      expect(find.text('CURRENT REVISION'), findsOneWidget);
      expect(find.text('Updated stirrup spacing'), findsOneWidget);
      Navigator.of(tester.element(find.text('CURRENT REVISION'))).pop();
      await tester.pumpAndSettle();

      // PDF error + Retry state
      const pdfDoc = ProjectArtifact(
        id: 'd-pdf',
        projectId: 'p1',
        title: 'Roof Slab PDF',
        fileName: 'roof_slab.pdf',
        fileType: 'pdf',
        fileUrl: 'https://example.com/roof_slab.pdf',
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            key: const ValueKey('pdf_err'),
            home: DrawingViewerScreen(
              document: pdfDoc,
              bytesLoader: (_, _) async => throw Exception('403 Forbidden'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not load PDF drawing'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Download PDF'), findsOneWidget);
    },
  );
}
