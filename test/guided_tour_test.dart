import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/features/lite/guided_tour/guided_tour_catalog.dart';
import 'package:fudho_app/features/lite/guided_tour/guided_tour_prefs.dart';
import 'package:fudho_app/features/lite/guided_tour/guided_tour_targets.dart';
import 'package:fudho_app/features/lite/lite_modules.dart';
import 'package:fudho_app/features/lite/lite_persona.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GuidedTourCatalog', () {
    test('role-based full tours only include allowed modules', () {
      for (final persona in LitePersona.values) {
        final allowed =
            LiteModuleCatalog.modulesFor(persona).toSet();
        final tour = GuidedTourCatalog.fullTourFor(
          persona,
          allowed: allowed,
        );
        expect(tour.steps, isNotEmpty, reason: persona.name);
        for (final step in tour.steps) {
          if (step.module != null) {
            expect(
              allowed.contains(step.module) ||
                  (step.module == LiteModule.dailySummary &&
                      allowed.contains(LiteModule.dailyLogs)) ||
                  (step.module == LiteModule.dailyLogs &&
                      allowed.contains(LiteModule.dailySummary)),
              isTrue,
              reason: '${persona.name} step ${step.id} module ${step.module}',
            );
          }
        }
      }
    });

    test('site engineer tour excludes trade bills', () {
      final allowed =
          LiteModuleCatalog.modulesFor(LitePersona.siteEngineer).toSet();
      final tour = GuidedTourCatalog.fullTourFor(
        LitePersona.siteEngineer,
        allowed: allowed,
      );
      expect(
        tour.steps.any((s) => s.module == LiteModule.tradeBills),
        isFalse,
      );
      expect(
        tour.steps.any((s) => s.module == LiteModule.learning),
        isTrue,
      );
    });

    test('contextual helpers resolve for authorized modules', () {
      final allowed =
          LiteModuleCatalog.modulesFor(LitePersona.organizationAdmin).toSet();
      expect(
        GuidedTourCatalog.contextual(
          'how_create_project',
          allowed: allowed,
        )?.steps,
        isNotEmpty,
      );
      expect(
        GuidedTourCatalog.contextual(
          'how_view_drawings',
          allowed: allowed,
        )?.steps,
        isNotEmpty,
      );
      final se =
          LiteModuleCatalog.modulesFor(LitePersona.siteEngineer).toSet();
      // Site Engineer catalog includes projects (assigned zones), so the
      // projects contextual tour resolves; financial tours stay blocked.
      expect(
        GuidedTourCatalog.contextual('how_create_project', allowed: se),
        isNotNull,
      );
      expect(se.contains(LiteModule.tradeBills), isFalse);
    });
  });

  group('GuidedTourPrefs', () {
    test('welcome seen and progress persist per user/persona', () async {
      SharedPreferences.setMockInitialValues({});
      const user = 'user-1';
      const persona = 'siteEngineer';

      expect(
        await GuidedTourPrefs.hasSeenWelcome(
          userId: user,
          personaName: persona,
        ),
        isFalse,
      );
      await GuidedTourPrefs.setWelcomeSeen(
        userId: user,
        personaName: persona,
      );
      expect(
        await GuidedTourPrefs.hasSeenWelcome(
          userId: user,
          personaName: persona,
        ),
        isTrue,
      );

      var progress = await GuidedTourPrefs.loadProgress(
        userId: user,
        personaName: persona,
        tourId: GuidedTourCatalog.fullTourId,
      );
      expect(progress.started, isFalse);
      progress = progress.copyWith(started: true, stepIndex: 3);
      await GuidedTourPrefs.saveProgress(
        userId: user,
        personaName: persona,
        progress: progress,
      );
      final loaded = await GuidedTourPrefs.loadProgress(
        userId: user,
        personaName: persona,
        tourId: GuidedTourCatalog.fullTourId,
      );
      expect(loaded.started, isTrue);
      expect(loaded.stepIndex, 3);
    });
  });

  group('GuidedTourTargets', () {
    test('resolves known target ids', () {
      expect(GuidedTourTargets.byId('menu'), isNotNull);
      expect(GuidedTourTargets.byId('tab.overview'), isNotNull);
      expect(GuidedTourTargets.byId('drawer.learning'), isNotNull);
      expect(GuidedTourTargets.byId('header.drawings'), isNotNull);
      expect(GuidedTourTargets.byId('unknown.xyz'), isNull);
    });
  });
}
