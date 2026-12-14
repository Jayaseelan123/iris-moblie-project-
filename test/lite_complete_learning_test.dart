import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/learning/construction_learning_data.dart';
import 'package:fudho_app/features/lite/learning/construction_learning_extensions.dart';
import 'package:fudho_app/features/lite/learning/construction_learning_screens.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ConstructionLearningExtensions & Catalog', () {
    test('All 8 main engineering domains map to catalog categories', () {
      final mappedDomains = {
        for (final c in ConstructionLearningCatalog.categories)
          ConstructionLearningExtensions.domainForCategory(c.id),
      };
      for (final expected in const [
        'Civil Engineering',
        'Electrical Engineering',
        'Plumbing Engineering',
        'Structural Engineering',
        'Architectural & Finishing',
        'Site Management',
        'Quality Control',
        'Health, Safety & Environment',
      ]) {
        expect(mappedDomains.contains(expected), isTrue);
      }
    });

    test(
      'Dedicated Electrical & Plumbing lessons exist with steps & measurements',
      () {
        final elec = ConstructionLearningCatalog.lessons
            .where((l) => l.id == 'lesson_electrical_full')
            .first;
        expect(elec.executionSteps.length, greaterThanOrEqualTo(4));
        expect(elec.safetyChecklist, isNotEmpty);

        final plumb = ConstructionLearningCatalog.lessons
            .where((l) => l.id == 'lesson_plumbing_full')
            .first;
        expect(plumb.executionSteps.length, greaterThanOrEqualTo(3));
        expect(plumb.testingMethods, isNotEmpty);
      },
    );
  });

  group('Learning Module Screens', () {
    testWidgets(
      'ConstructionLearningHubScreen filters domains & opens Daily Checklists',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final state = AppState();
        addTearDown(state.dispose);

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(
              home: ConstructionLearningHubScreen(
                persona: LitePersona.siteEngineer,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Daily Checklists'), findsOneWidget);
        await tester.tap(find.text('Daily Checklists'));
        await tester.pumpAndSettle();

        expect(find.text('Site Engineer Daily Checklist'), findsOneWidget);
        expect(find.text('Civil'), findsOneWidget);
        expect(find.text('Electrical'), findsOneWidget);
        expect(find.text('Plumbing'), findsOneWidget);
        expect(find.text('General'), findsOneWidget);
      },
    );

    testWidgets(
      'ConstructionLessonDetailScreen renders 15-section nav, measurements & software',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(900, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = AppState();
        addTearDown(state.dispose);
        final lesson = ConstructionLearningCatalog.lessons.firstWhere(
          (l) => l.id == 'lesson_electrical_full',
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              home: ConstructionLessonDetailScreen(
                persona: LitePersona.siteEngineer,
                lesson: lesson,
                isBookmarked: false,
                isCompleted: false,
                onToggleBookmark: () {},
                onSetCompleted: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1. Overview'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('14. Demo Apps & Software'),
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.right,
              )
              .last,
        );
        expect(find.text('14. Demo Apps & Software'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('15. Knowledge Check'),
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.right,
              )
              .last,
        );
        expect(find.text('15. Knowledge Check'), findsOneWidget);
        expect(
          find.textContaining('Standard Heights & Measurements — Electrical'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.textContaining('Never execute site work from superseded'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.textContaining('Never execute site work from superseded'),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.textContaining('AutoCAD'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('AutoCAD'), findsWidgets);
      },
    );
  });
}
