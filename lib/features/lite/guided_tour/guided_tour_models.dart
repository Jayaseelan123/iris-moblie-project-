import '../lite_modules.dart';
import '../lite_persona.dart';

enum GuidedTourKind {
  full,
  module,
  contextual,
}

class GuidedTourStep {
  const GuidedTourStep({
    required this.id,
    required this.title,
    required this.description,
    required this.targetId,
    this.module,
    this.selectTabModule,
    this.openModule,
    this.openDrawer = false,
    this.section = 'General',
  });

  final String id;
  final String title;
  final String description;

  /// Key id resolved by [GuidedTourTargets.byId].
  final String targetId;

  /// Logical module this step belongs to (for progress / role filtering).
  final LiteModule? module;

  /// If set, switch bottom-nav to this module before highlighting.
  final LiteModule? selectTabModule;

  /// If set, push the module screen via [LiteNavigator] before highlighting.
  final LiteModule? openModule;

  /// Open the sidebar drawer before highlighting (for drawer targets).
  final bool openDrawer;

  final String section;
}

class GuidedTourDefinition {
  const GuidedTourDefinition({
    required this.id,
    required this.title,
    required this.kind,
    required this.steps,
    this.version = 1,
  });

  final String id;
  final String title;
  final GuidedTourKind kind;
  final List<GuidedTourStep> steps;
  final int version;
}

class GuidedTourProgress {
  const GuidedTourProgress({
    required this.tourId,
    required this.version,
    required this.started,
    required this.completed,
    required this.skipped,
    required this.stepIndex,
    required this.completedSections,
    this.completedAtIso,
    this.updatedAtIso,
  });

  factory GuidedTourProgress.empty(String tourId, {int version = 1}) =>
      GuidedTourProgress(
        tourId: tourId,
        version: version,
        started: false,
        completed: false,
        skipped: false,
        stepIndex: 0,
        completedSections: const {},
      );

  factory GuidedTourProgress.fromJson(Map<String, dynamic> json) {
    final sections = <String>{};
    final raw = json['completedSections'];
    if (raw is List) {
      for (final s in raw) {
        if (s != null && '$s'.isNotEmpty) sections.add('$s');
      }
    }
    return GuidedTourProgress(
      tourId: '${json['tourId'] ?? ''}',
      version: int.tryParse('${json['version']}') ?? 1,
      started: json['started'] == true,
      completed: json['completed'] == true,
      skipped: json['skipped'] == true,
      stepIndex: int.tryParse('${json['stepIndex']}') ?? 0,
      completedSections: sections,
      completedAtIso: json['completedAtIso']?.toString(),
      updatedAtIso: json['updatedAtIso']?.toString(),
    );
  }

  final String tourId;
  final int version;
  final bool started;
  final bool completed;
  final bool skipped;
  final int stepIndex;
  final Set<String> completedSections;
  final String? completedAtIso;
  final String? updatedAtIso;

  Map<String, dynamic> toJson() => {
        'tourId': tourId,
        'version': version,
        'started': started,
        'completed': completed,
        'skipped': skipped,
        'stepIndex': stepIndex,
        'completedSections': completedSections.toList(),
        'completedAtIso': completedAtIso,
        'updatedAtIso': updatedAtIso,
      };

  GuidedTourProgress copyWith({
    bool? started,
    bool? completed,
    bool? skipped,
    int? stepIndex,
    Set<String>? completedSections,
    String? completedAtIso,
    String? updatedAtIso,
    int? version,
  }) {
    return GuidedTourProgress(
      tourId: tourId,
      version: version ?? this.version,
      started: started ?? this.started,
      completed: completed ?? this.completed,
      skipped: skipped ?? this.skipped,
      stepIndex: stepIndex ?? this.stepIndex,
      completedSections: completedSections ?? this.completedSections,
      completedAtIso: completedAtIso ?? this.completedAtIso,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    );
  }
}

typedef GuidedTourPersonaFilter = bool Function(LitePersona persona);
