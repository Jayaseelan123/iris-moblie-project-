import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/models/models.dart';
import 'package:fudho_app/core/models/overview_records.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/overview/all_modules_overview_catalog.dart';
import 'package:fudho_app/features/lite/screens/lite_manual_check_screen.dart';
import 'package:fudho_app/features/lite/screens/lite_overview_screen.dart';
import 'package:provider/provider.dart';

AppState _seededState({List<InspectionRecord> inspections = const []}) {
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
        activeWorkers: 12,
        status: 'active',
        gpsCoordinates: '',
        lastUpdated: '',
      ),
    ],
    inspections: inspections,
  );
  return state;
}

void main() {
  testWidgets(
    'LiteOverviewScreen shows Manual Check summary, AI Disabled card, and navigates to ManualCheckScreen',
    (tester) async {
      final state = _seededState(
        inspections: [
          InspectionRecord(
            id: 'insp-1',
            projectId: 'p1',
            siteId: 's1',
            category: 'Quality / Concrete',
            result: 'passed',
            observations: 'Slump 95 mm verified',
          ),
        ],
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteOverviewScreen(
              persona: LitePersona.organizationAdmin,
              initialOverview: {'plan_code': 'lite_500'},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Manual Check & Verification'), findsOneWidget);
      expect(
        find.textContaining(
          'Checks: 1 total · 1 passed · 0 conditional · 0 failed',
        ),
        findsOneWidget,
      );
      final mainScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('AI Availability'),
        200,
        scrollable: mainScroll,
      );
      expect(find.text('AI Availability'), findsOneWidget);
      expect(
        find.textContaining('0 AI credits · AI Disabled (Non-AI Workspace)'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Open Manual Check'),
        -200,
        scrollable: mainScroll,
      );
      await tester.tap(find.text('Open Manual Check'));
      await tester.pumpAndSettle();
      expect(find.text('New Manual Check'), findsOneWidget);
    },
  );

  testWidgets(
    'ManualCheckScreen validates observations/fail action, saves via callback, handles failure, and enforces role access',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = _seededState();
      addTearDown(state.dispose);

      final recorded = <Map<String, dynamic>>[];
      var shouldSucceed = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: ManualCheckScreen(
              persona: LitePersona.organizationAdmin,
              onRefreshInspections: () async {},
              onRecordInspection:
                  (
                    siteId, {
                    required category,
                    required result,
                    required observations,
                    correctiveAction = '',
                    projectId,
                    area = '',
                    inspector = '',
                  }) async {
                    if (!shouldSucceed) return false;
                    recorded.add({
                      'siteId': siteId,
                      'projectId': projectId,
                      'category': category,
                      'result': result,
                      'observations': observations,
                      'correctiveAction': correctiveAction,
                    });
                    return true;
                  },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Empty observations blocked
      await tester.tap(find.text('Save Manual Check'));
      await tester.pumpAndSettle();
      expect(find.text('Manual observations are required.'), findsOneWidget);
      expect(recorded, isEmpty);

      // Failed backend save preserves input & shows error
      await tester.enterText(
        find.widgetWithText(TextField, 'Manual Observations *'),
        'Cover blocks spacing verified',
      );
      await tester.tap(find.text('Save Manual Check'));
      await tester.pumpAndSettle();
      expect(
        find.text('Backend refused or could not save the manual check.'),
        findsOneWidget,
      );
      expect(find.text('Cover blocks spacing verified'), findsOneWidget);

      // Succeeding save clears form and records payload
      shouldSucceed = true;
      await tester.tap(find.text('Save Manual Check'));
      await tester.pumpAndSettle();
      expect(recorded, hasLength(1));
      expect(recorded.single['siteId'], 's1');
      expect(recorded.single['projectId'], 'p1');
      expect(recorded.single['observations'], 'Cover blocks spacing verified');

      // Accounts Manager blocked by default
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            key: ValueKey('accounts_blocked'),
            home: ManualCheckScreen(persona: LitePersona.accountsManager),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Manual Check is not available for your current role permissions.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'LiteOverviewScreen renders Organization Summary, All Modules Overview, status filters, and enforces persona catalog RBAC',
    (tester) async {
      final state = _seededState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteOverviewScreen(
              persona: LitePersona.organizationAdmin,
              initialOverview: {
                'plan_code': 'lite_500',
                'organization_name': 'Fudho Constructions',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final mainScroll = find.byType(Scrollable).first;
      expect(find.text('Organization Summary'), findsOneWidget);
      expect(find.textContaining('Fudho Constructions'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('All Modules Overview'),
        200,
        scrollable: mainScroll,
      );
      expect(find.text('All Modules Overview'), findsOneWidget);

      // Filter to BLOCKED only -> Ask IRIS / AI remains visible
      final blockedChip = find.widgetWithText(FilterChip, 'BLOCKED');
      await tester.scrollUntilVisible(blockedChip, 200, scrollable: mainScroll);
      await tester.ensureVisible(blockedChip);
      await tester.pumpAndSettle();
      await tester.tap(blockedChip);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Ask IRIS / AI'),
        200,
        scrollable: mainScroll,
      );
      expect(find.text('Ask IRIS / AI'), findsOneWidget);

      // Open Module Guide & Verification assistant from AppBar
      await tester.tap(find.byTooltip('Module Guide & Verification'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'AI Assistant: Disabled on lite_500 (0 AI credits · 403 AI_DISABLED_ON_PLAN)',
        ),
        findsOneWidget,
      );
      expect(find.text('Open Manual Check'), findsWidgets);
      Navigator.of(tester.element(find.text('Guided Workflow'))).pop();
      await tester.pumpAndSettle();

      // Role catalog checks: Design Team and Site Engineer cannot see financial specs/modules
      final designSpecs = AllModulesOverviewCatalog.specsForPersona(
        LitePersona.designTeam,
      );
      final siteSpecs = AllModulesOverviewCatalog.specsForPersona(
        LitePersona.siteEngineer,
      );
      expect(designSpecs.any((s) => s.isFinancial), isFalse);
      expect(siteSpecs.any((s) => s.isFinancial), isFalse);
      expect(
        LiteModuleCatalog.allows(
          LitePersona.accountsManager,
          LiteModule.purchaseManagement,
        ),
        isTrue,
      );
      expect(
        LiteModuleCatalog.authorizedModules(
          LitePersona.projectManager,
          financeAuthorized: false,
        ).any((m) => m.isFinancial),
        isFalse,
      );
    },
  );
}
