import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/providers/app_state.dart';
import 'package:fudho_app/features/lite/learning/civil_site_checks_data.dart';
import 'package:fudho_app/features/lite/learning/civil_site_checks_progress.dart';
import 'package:fudho_app/features/lite/learning/civil_site_checks_screens.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CivilSiteChecksCatalog', () {
    test('contains exactly five contents with checklists and quizzes', () {
      expect(CivilSiteChecksCatalog.contents.length, 5);
      for (final c in CivilSiteChecksCatalog.contents) {
        expect(c.number, inInclusiveRange(1, 5));
        expect(c.title, isNotEmpty);
        expect(c.checklistCount, greaterThanOrEqualTo(8));
        expect(c.lesson.quiz.length, greaterThanOrEqualTo(3));
        expect(c.lesson.inspectionChecklist, isNotEmpty);
        expect(c.procedureSteps, isNotEmpty);
        expect(c.learningOutcome, isNotEmpty);
      }
      final ids = CivilSiteChecksCatalog.contents.map((c) => c.id).toSet();
      expect(ids.length, 5);
    });
  });

  group('CivilSiteChecksProgressStore', () {
    test('persists checklist review and completion status', () async {
      SharedPreferences.setMockInitialValues({});
      const id = 'csc_01_site_prep';
      var progress = CivilLessonProgress.empty(id).copyWith(
        status: CivilLearningStatus.inProgress,
        reviewedChecklistIds: {'csc01_c1', 'csc01_c2'},
        sectionIndex: 5,
      );
      await CivilSiteChecksProgressStore.upsert(id, progress);
      final loaded = await CivilSiteChecksProgressStore.lesson(id);
      expect(loaded.status, CivilLearningStatus.inProgress);
      expect(loaded.reviewedChecklistIds, containsAll(['csc01_c1', 'csc01_c2']));
      expect(loaded.sectionIndex, 5);

      progress = loaded.copyWith(status: CivilLearningStatus.completed);
      await CivilSiteChecksProgressStore.upsert(id, progress);
      final done = await CivilSiteChecksProgressStore.lesson(id);
      expect(done.status, CivilLearningStatus.completed);
    });
  });

  group('CivilSiteChecks UI', () {
    testWidgets('hub shows exactly five content cards', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      addTearDown(state.dispose);
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: CivilSiteChecksHubScreen(
              persona: LitePersona.siteEngineer,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Civil Site Checks'), findsWidgets);
      for (final label in [
        'CONTENT 01',
        'CONTENT 02',
        'CONTENT 03',
        'CONTENT 04',
        'CONTENT 05',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }
      expect(find.textContaining('Start Learning'), findsWidgets);
    });

    testWidgets('lesson opens section navigation and checklist', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      addTearDown(state.dispose);
      final content = CivilSiteChecksCatalog.contents.first;
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: CivilSiteChecksLessonScreen(
              persona: LitePersona.siteEngineer,
              content: content,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Section 1 of 11'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);

      // Jump toward checklist section.
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.widgetWithText(FilledButton, 'Next'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('Educational checklist'), findsOneWidget);
    });
  });
}
