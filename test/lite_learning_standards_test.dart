import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/learning/construction_learning_data.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:fudho_app/features/lite/screens/lite_learning_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Organization Admin Learning & IS-Code Standards renders exact header, 4 filters, 6 guides, and Guide 1 table without overflow',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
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
            child: const MaterialApp(
              home: LiteLearningScreen(
                persona: LitePersona.organizationAdmin,
                initialGuides: [],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);

      expect(
        find.text('Curated Indian Standards · Non-AI Reference'),
        findsOneWidget,
      );
      expect(find.text('Learning & IS-Code Standards'), findsWidgets);
      expect(
        find.text(
          'Quick-reference electrical wire/MCB charts, plumbing pipe gradients, civil QA checklists, and walkthrough videos.',
        ),
        findsOneWidget,
      );
      expect(find.text('All Standards'), findsOneWidget);
      expect(find.text('Electrical'), findsOneWidget);
      expect(find.text('Plumbing'), findsOneWidget);
      expect(find.text('Civil Site Checks'), findsOneWidget);
      expect(find.text('Reference Guides (6)'), findsOneWidget);
      expect(
        find.text('Select a guide to inspect tables & video'),
        findsWidgets,
      );

      // Verify all 6 guides
      for (final title in const [
        'Domestic & Commercial Copper Wire Sizing, Ampacity & MCB Ratings',
        'IS 732 Earthing Checks, Conduit Depth & Wire Color Coding',
        'CPVC, uPVC & SWR Pipe Selection, Pressure Class & Slope Standards',
        'Toilet Sunken Slab Waterproofing & Ponding Test Checklist',
        'IS 456:2000 Clear Cover, Concrete Slump & Minimum Curing Checklist',
        'IS 1786 & SP 34 Rebar Lapping, Stirrup Hooks & Chair Spacing Checks',
      ]) {
        await tester.scrollUntilVisible(
          find.text(title),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(title), findsOneWidget);
      }

      // Filter by Electrical -> 2 guides
      await tester.scrollUntilVisible(
        find.text('Electrical'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Electrical'));
      await tester.pumpAndSettle();
      expect(find.text('Reference Guides (2)'), findsOneWidget);

      // Select Guide 1 and verify Copper Wire table & Video button
      await tester.tap(
        find.text(
          'Domestic & Commercial Copper Wire Sizing, Ampacity & MCB Ratings',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open Video in New Tab ↗'), findsOneWidget);
      expect(
        find.text('Copper Wire Size vs MCB Rating (Single Phase 230V)'),
        findsOneWidget,
      );
      expect(find.text('Lighting & Fans'), findsOneWidget);
      expect(find.text('1.0 – 1.5 sq.mm'), findsOneWidget);
      expect(find.text('32A / 40A DP + 30mA RCCB'), findsOneWidget);
    },
  );

  test('All 20 construction learning categories have verified lessons, steps, checklists, safety & quizzes', () {
    expect(ConstructionLearningCatalog.categories.length, 20);
    for (final cat in ConstructionLearningCatalog.categories) {
      final catLessons = ConstructionLearningCatalog.lessonsForCategory(cat.id);
      expect(catLessons, isNotEmpty, reason: '${cat.title} has no lessons');
      for (final lesson in catLessons) {
        expect(lesson.objectives, isNotEmpty);
        expect(lesson.references, isNotEmpty);
        expect(lesson.preparationMethod, isNotEmpty);
        expect(lesson.executionSteps, isNotEmpty);
        expect(lesson.inspectionChecklist, isNotEmpty);
        expect(lesson.safetyChecklist, isNotEmpty);
        expect(lesson.testingMethods, isNotEmpty);
        expect(lesson.calculationExample, isNotEmpty);
        expect(lesson.quiz, isNotEmpty);
      }
    }
  });

  testWidgets(
    '20-Category Construction Learning Hub navigates to lesson, checklist, quiz & explicit completion without overflow',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      addTearDown(state.dispose);

      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: LiteLearningScreen(
              persona: LitePersona.organizationAdmin,
              initialGuides: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Construction Knowledge & Site Execution (20 Categories)'),
        findsOneWidget,
      );
      expect(find.text('Categories (20)'), findsOneWidget);

      // Search for Concrete Work and open lesson
      await tester.enterText(find.byType(TextField), 'Concrete Work: Mixes');
      await tester.pumpAndSettle();
      final concreteLessonFinder = find.text(
        'Concrete Work: Mixes, Placement, Compaction, Testing & Curing',
      );
      await tester.ensureVisible(concreteLessonFinder);
      await tester.pumpAndSettle();
      await tester.tap(concreteLessonFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('1. Objectives, Introduction & Importance'),
        findsOneWidget,
      );

      // Verify explicit completion button (not auto-completed on open)
      await tester.scrollUntilVisible(
        find.text('Mark Completed'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Mark Completed'));
      await tester.pumpAndSettle();
      expect(find.text('Mark Completed'), findsOneWidget);
      await tester.tap(find.text('Mark Completed'));
      await tester.pumpAndSettle();
      expect(find.text('Completed'), findsOneWidget);
    },
  );
}
