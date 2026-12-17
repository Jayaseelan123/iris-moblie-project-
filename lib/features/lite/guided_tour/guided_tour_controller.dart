import 'package:flutter/material.dart';

import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import 'guided_tour_catalog.dart';
import 'guided_tour_models.dart';
import 'guided_tour_overlay.dart';
import 'guided_tour_prefs.dart';
import 'guided_tour_targets.dart';
import 'guided_tour_welcome.dart';

typedef TourSelectTab = Future<void> Function(LiteModule module);
typedef TourOpenDrawer = Future<void> Function();

/// Drives interactive guided tours over real IRIS Lite UI targets.
class GuidedTourController extends ChangeNotifier {
  GuidedTourController({
    required this.persona,
    required this.userId,
    required this.allowedModules,
    required this.selectTab,
    required this.openDrawer,
    required this.navigatorContext,
  });

  final LitePersona persona;
  final String? userId;
  final Set<LiteModule> allowedModules;
  final TourSelectTab selectTab;
  final TourOpenDrawer openDrawer;
  final BuildContext Function() navigatorContext;

  GuidedTourDefinition? _tour;
  GuidedTourProgress? _progress;
  int _index = 0;
  bool _active = false;
  OverlayEntry? _entry;
  Rect? _targetRect;

  bool get isActive => _active;
  GuidedTourStep? get currentStep =>
      (_tour == null || _tour!.steps.isEmpty || !_active)
          ? null
          : _tour!.steps[_index.clamp(0, _tour!.steps.length - 1)];
  int get stepIndex => _index;
  int get totalSteps => _tour?.steps.length ?? 0;

  Future<void> maybeShowWelcome() async {
    final seen = await GuidedTourPrefs.hasSeenWelcome(
      userId: userId,
      personaName: persona.name,
    );
    if (seen) {
      // Resume unfinished full tour if interrupted.
      final progress = await GuidedTourPrefs.loadProgress(
        userId: userId,
        personaName: persona.name,
        tourId: GuidedTourCatalog.fullTourId,
        version: GuidedTourCatalog.tourVersion,
      );
      if (progress.started && !progress.completed && !progress.skipped) {
        await startFullTour(resume: true);
      }
      return;
    }
    final ctx = navigatorContext();
    if (!ctx.mounted) return;
    final choice = await showGuidedTourWelcome(ctx, persona: persona);
    await GuidedTourPrefs.setWelcomeSeen(
      userId: userId,
      personaName: persona.name,
    );
    if (choice == GuidedTourWelcomeChoice.start) {
      await startFullTour();
    } else {
      final skipProgress = GuidedTourProgress.empty(
        GuidedTourCatalog.fullTourId,
        version: GuidedTourCatalog.tourVersion,
      ).copyWith(skipped: true, started: true);
      await GuidedTourPrefs.saveProgress(
        userId: userId,
        personaName: persona.name,
        progress: skipProgress,
      );
    }
  }

  Future<void> startFullTour({bool resume = false}) async {
    final def = GuidedTourCatalog.fullTourFor(
      persona,
      allowed: allowedModules,
    );
    if (def.steps.isEmpty) return;
    var progress = await GuidedTourPrefs.loadProgress(
      userId: userId,
      personaName: persona.name,
      tourId: def.id,
      version: def.version,
    );
    final startIndex =
        resume && progress.started && !progress.completed ? progress.stepIndex : 0;
    progress = progress.copyWith(started: true, skipped: false, completed: false);
    await _begin(def, progress, startIndex: startIndex);
  }

  Future<void> replayFullTour() async {
    await startFullTour(resume: false);
  }

  Future<void> startModuleTour(LiteModule module) async {
    final def = GuidedTourCatalog.moduleTour(module, allowed: allowedModules);
    if (def == null || def.steps.isEmpty) return;
    final progress = GuidedTourProgress.empty(def.id, version: def.version)
        .copyWith(started: true);
    await _begin(def, progress);
  }

  Future<void> startContextual(String helpId) async {
    final def =
        GuidedTourCatalog.contextual(helpId, allowed: allowedModules);
    if (def == null || def.steps.isEmpty) return;
    final progress = GuidedTourProgress.empty(def.id, version: def.version)
        .copyWith(started: true);
    await _begin(def, progress);
  }

  Future<void> _begin(
    GuidedTourDefinition def,
    GuidedTourProgress progress, {
    int startIndex = 0,
  }) async {
    await stop(save: false);
    _tour = def;
    _progress = progress;
    _index = startIndex.clamp(0, def.steps.length - 1);
    _active = true;
    notifyListeners();
    await _showCurrent();
  }

  Future<void> next() async {
    if (_tour == null) return;
    if (_index >= _tour!.steps.length - 1) {
      await finish();
      return;
    }
    _index += 1;
    await _persist();
    await _showCurrent();
  }

  Future<void> previous() async {
    if (_tour == null || _index <= 0) return;
    _index -= 1;
    await _persist();
    await _showCurrent();
  }

  Future<void> skip() async {
    if (_tour?.id == GuidedTourCatalog.fullTourId) {
      _progress = (_progress ??
              GuidedTourProgress.empty(
                GuidedTourCatalog.fullTourId,
                version: GuidedTourCatalog.tourVersion,
              ))
          .copyWith(skipped: true, started: true);
      await GuidedTourPrefs.saveProgress(
        userId: userId,
        personaName: persona.name,
        progress: _progress!,
      );
    }
    await stop(save: false);
  }

  Future<void> finish() async {
    if (_tour != null) {
      final sections = <String>{
        ...?_progress?.completedSections,
        for (final s in _tour!.steps) s.section,
      };
      _progress = (_progress ??
              GuidedTourProgress.empty(_tour!.id, version: _tour!.version))
          .copyWith(
        completed: true,
        started: true,
        skipped: false,
        stepIndex: _tour!.steps.length - 1,
        completedSections: sections,
        completedAtIso: DateTime.now().toUtc().toIso8601String(),
      );
      await GuidedTourPrefs.saveProgress(
        userId: userId,
        personaName: persona.name,
        progress: _progress!,
      );
    }
    await stop(save: false);
  }

  Future<void> stop({bool save = true}) async {
    if (save) await _persist();
    _entry?.remove();
    _entry = null;
    _active = false;
    _tour = null;
    notifyListeners();
  }

  Future<void> _persist() async {
    if (_tour == null) return;
    final sections = <String>{
      ...?_progress?.completedSections,
      if (currentStep != null) currentStep!.section,
    };
    _progress = (_progress ??
            GuidedTourProgress.empty(_tour!.id, version: _tour!.version))
        .copyWith(
      started: true,
      stepIndex: _index,
      completedSections: sections,
    );
    await GuidedTourPrefs.saveProgress(
      userId: userId,
      personaName: persona.name,
      progress: _progress!,
    );
  }

  Future<void> _showCurrent() async {
    final step = currentStep;
    if (step == null) return;

    // Navigate first so the target can mount.
    if (step.selectTabModule != null &&
        allowedModules.contains(step.selectTabModule)) {
      await selectTab(step.selectTabModule!);
      await Future<void>.delayed(const Duration(milliseconds: 280));
    }
    if (step.openModule != null && allowedModules.contains(step.openModule)) {
      final ctx = navigatorContext();
      if (ctx.mounted) {
        // Prefer tab when available; otherwise push module.
        final tabsPrefer = step.selectTabModule == step.openModule;
        if (!tabsPrefer) {
          LiteNavigator.open(
            ctx,
            persona: persona,
            module: step.openModule!,
          );
          await Future<void>.delayed(const Duration(milliseconds: 350));
        }
      }
    }
    if (step.openDrawer) {
      await openDrawer();
      await Future<void>.delayed(const Duration(milliseconds: 280));
    }

    _targetRect = await _resolveTargetRect(step.targetId);
    _mountOverlay();
    notifyListeners();
  }

  Future<Rect?> _resolveTargetRect(String targetId) async {
    for (var attempt = 0; attempt < 12; attempt++) {
      final key = GuidedTourTargets.byId(targetId);
      final ctx = key?.currentContext;
      if (ctx != null && ctx.mounted) {
        final render = ctx.findRenderObject();
        if (render is RenderBox && render.hasSize && render.attached) {
          await Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 220),
            alignment: 0.2,
          );
          await Future<void>.delayed(const Duration(milliseconds: 80));
          final ctx2 = key?.currentContext;
          final render2 = ctx2?.findRenderObject();
          if (ctx2 != null &&
              ctx2.mounted &&
              render2 is RenderBox &&
              render2.hasSize &&
              render2.attached) {
            final origin = render2.localToGlobal(Offset.zero);
            return origin & render2.size;
          }
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }
    return null;
  }

  void _mountOverlay() {
    final step = currentStep;
    if (step == null) return;
    final overlay = Overlay.maybeOf(navigatorContext());
    if (overlay == null) return;

    _entry?.remove();
    _entry = OverlayEntry(
      builder: (ctx) => GuidedTourOverlay(
        step: step,
        stepIndex: _index,
        totalSteps: totalSteps,
        targetRect: _targetRect,
        onNext: () {
          next();
        },
        onPrevious: () {
          previous();
        },
        onSkip: () {
          skip();
        },
        onFinish: () {
          finish();
        },
      ),
    );
    overlay.insert(_entry!);
  }

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    super.dispose();
  }
}
