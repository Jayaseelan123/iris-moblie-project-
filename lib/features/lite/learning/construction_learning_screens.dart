import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'construction_learning_data.dart';
import 'construction_learning_extensions.dart';

class ConstructionLearningHubScreen extends StatefulWidget {
  const ConstructionLearningHubScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<ConstructionLearningHubScreen> createState() =>
      _ConstructionLearningHubScreenState();
}

class _ConstructionLearningHubScreenState
    extends State<ConstructionLearningHubScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedDomain = 'All Domains';
  String _selectedRole = 'All Roles';
  bool _bookmarksOnly = false;
  Set<String> _bookmarks = {};
  Set<String> _completed = {};
  List<String> _recentIds = [];

  static const _kBookmarksKey = 'iris_learning_bookmarks';
  static const _kCompletedKey = 'iris_learning_completed';
  static const _kRecentKey = 'iris_learning_recent';

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _bookmarks = (prefs.getStringList(_kBookmarksKey) ?? const []).toSet();
        _completed = (prefs.getStringList(_kCompletedKey) ?? const []).toSet();
        _recentIds = prefs.getStringList(_kRecentKey) ?? const [];
      });
    } catch (_) {}
  }

  Future<void> _toggleBookmark(String lessonId) async {
    final next = Set<String>.from(_bookmarks);
    if (!next.add(lessonId)) next.remove(lessonId);
    setState(() => _bookmarks = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kBookmarksKey, next.toList());
    } catch (_) {}
  }

  Future<void> _setCompleted(String lessonId, bool done) async {
    final next = Set<String>.from(_completed);
    if (done) {
      next.add(lessonId);
    } else {
      next.remove(lessonId);
    }
    setState(() => _completed = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kCompletedKey, next.toList());
    } catch (_) {}
  }

  Future<void> _recordViewed(String lessonId) async {
    final next = [lessonId, ..._recentIds.where((id) => id != lessonId)];
    if (next.length > 5) next.removeRange(5, next.length);
    setState(() => _recentIds = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kRecentKey, next);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final totalLessons = ConstructionLearningCatalog.lessons.length;
    final completedCount = _completed.length;
    final progress = totalLessons == 0 ? 0.0 : completedCount / totalLessons;

    final filteredCategories = ConstructionLearningCatalog.categories.where((
      c,
    ) {
      if (_selectedDomain != 'All Domains' &&
          ConstructionLearningExtensions.domainForCategory(c.id) !=
              _selectedDomain) {
        return false;
      }
      if (_selectedRole != 'All Roles' &&
          !c.primaryRoles.contains(_selectedRole)) {
        return false;
      }
      final catLessons = ConstructionLearningCatalog.lessonsForCategory(c.id);
      if (_bookmarksOnly && !catLessons.any((l) => _bookmarks.contains(l.id))) {
        return false;
      }
      if (query.isNotEmpty) {
        final catMatch =
            c.title.toLowerCase().contains(query) ||
            c.summary.toLowerCase().contains(query);
        final lessonMatch = catLessons.any(
          (l) =>
              l.title.toLowerCase().contains(query) ||
              l.references.any((r) => r.code.toLowerCase().contains(query)),
        );
        return catMatch || lessonMatch;
      }
      return true;
    }).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Construction Learning',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Construction Knowledge & Site Execution (20 Categories)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: Colors.white,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  'Progress: $completedCount of $totalLessons lessons explicitly completed',
                  style: AppTokens.caption,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search categories, lessons, or IS codes…',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role View',
                    isDense: true,
                  ),
                  items: ConstructionLearningCatalog.roles
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(r, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedRole = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text('Bookmarks (${_bookmarks.length})'),
                selected: _bookmarksOnly,
                onSelected: (v) => setState(() => _bookmarksOnly = v),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedDomain,
                  decoration: const InputDecoration(
                    labelText: 'Discipline / Domain',
                    isDense: true,
                  ),
                  items: ConstructionLearningExtensions.mainDomains
                      .map(
                        (d) => DropdownMenuItem(
                          value: d,
                          child: Text(d, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedDomain = v);
                  },
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        DailySiteChecklistScreen(persona: widget.persona),
                  ),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: const Text('Daily Checklists'),
              ),
            ],
          ),
          if (_recentIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Recently Viewed', style: AppTokens.h2),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final id in _recentIds)
                  ...ConstructionLearningCatalog.lessons
                      .where((l) => l.id == id)
                      .map(
                        (l) => ActionChip(
                          avatar: const Icon(Icons.history_rounded, size: 16),
                          label: Text(
                            l.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => _openLesson(l),
                        ),
                      ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'Categories (${filteredCategories.length})',
            style: AppTokens.h2,
          ),
          const SizedBox(height: 8),
          if (filteredCategories.isEmpty)
            const LiteStateView.empty(
              'No construction learning categories match your filter.',
            )
          else
            for (final cat in filteredCategories) ...[
              _CategoryCard(
                category: cat,
                lessons: ConstructionLearningCatalog.lessonsForCategory(cat.id),
                bookmarks: _bookmarks,
                completed: _completed,
                onOpenLesson: _openLesson,
                onToggleBookmark: _toggleBookmark,
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Future<void> _openLesson(ConstructionLesson lesson) async {
    _recordViewed(lesson.id);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConstructionLessonDetailScreen(
          persona: widget.persona,
          lesson: lesson,
          isBookmarked: _bookmarks.contains(lesson.id),
          isCompleted: _completed.contains(lesson.id),
          onToggleBookmark: () => _toggleBookmark(lesson.id),
          onSetCompleted: (done) => _setCompleted(lesson.id, done),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.lessons,
    required this.bookmarks,
    required this.completed,
    required this.onOpenLesson,
    required this.onToggleBookmark,
  });

  final ConstructionCategory category;
  final List<ConstructionLesson> lessons;
  final Set<String> bookmarks;
  final Set<String> completed;
  final ValueChanged<ConstructionLesson> onOpenLesson;
  final ValueChanged<String> onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    '${category.number}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    category.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(category.summary, style: AppTokens.caption),
            const SizedBox(height: 8),
            for (final l in lessons)
              Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  onTap: () => onOpenLesson(l),
                  leading: Icon(
                    completed.contains(l.id)
                        ? Icons.check_circle_rounded
                        : Icons.menu_book_outlined,
                    color: completed.contains(l.id)
                        ? AppColors.success
                        : AppColors.primary,
                  ),
                  title: Text(
                    l.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    l.references.map((r) => r.code).join(' · '),
                    style: AppTokens.caption,
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      bookmarks.contains(l.id)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: () => onToggleBookmark(l.id),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ConstructionLessonDetailScreen extends StatefulWidget {
  const ConstructionLessonDetailScreen({
    super.key,
    required this.persona,
    required this.lesson,
    required this.isBookmarked,
    required this.isCompleted,
    required this.onToggleBookmark,
    required this.onSetCompleted,
  });

  final LitePersona persona;
  final ConstructionLesson lesson;
  final bool isBookmarked;
  final bool isCompleted;
  final VoidCallback onToggleBookmark;
  final ValueChanged<bool> onSetCompleted;

  @override
  State<ConstructionLessonDetailScreen> createState() =>
      _ConstructionLessonDetailScreenState();
}

class _ConstructionLessonDetailScreenState
    extends State<ConstructionLessonDetailScreen> {
  late bool _bookmarked = widget.isBookmarked;
  late bool _completed = widget.isCompleted;
  final Map<String, ChecklistStatus> _checkStates = {};
  final Map<String, FailedChecklistActionRecord> _failedActions = {};
  final Map<int, int> _quizSelections = {};
  bool _quizSubmitted = false;
  int _activeJumpIndex = 0;

  late final List<GlobalKey> _sectionKeys = List.generate(
    15,
    (_) => GlobalKey(),
  );

  static const List<String> _sectionNavTitles = [
    '1. Overview',
    '2. Standards & Measurements',
    '3. Materials & Specs',
    '4. Step-by-Step Process',
    '5. Execution Method',
    '6. Site Checklist',
    '7. Quality Control',
    '8. Safety Checklist',
    '9. Testing & Acceptance',
    '10. Common Mistakes',
    '11. Corrective Actions',
    '12. Calculations',
    '13. Drawing References',
    '14. Demo Apps & Software',
    '15. Knowledge Check',
  ];

  void _jumpToSection(int index) {
    setState(() => _activeJumpIndex = index);
    final ctx = _sectionKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 250),
        alignment: 0.05,
      );
    }
  }

  Future<void> _openFailedActionDialog(String itemId, String itemTitle) async {
    final existing = _failedActions[itemId];
    final obsCtrl = TextEditingController(text: existing?.observation ?? '');
    final ncrCtrl = TextEditingController(text: existing?.nonConformity ?? '');
    final actCtrl = TextEditingController(text: existing?.assignedAction ?? '');
    final dateCtrl = TextEditingController(
      text:
          existing?.targetDate ??
          DateTime.now()
              .add(const Duration(days: 2))
              .toIso8601String()
              .split('T')
              .first,
    );
    final compCtrl = TextEditingController(
      text: existing?.completionNotes ?? '',
    );
    var reinspect = existing?.reinspectionRequested ?? false;

    final saved = await showDialog<FailedChecklistActionRecord>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text('Failed Item NCR: $itemTitle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: obsCtrl,
                  decoration: const InputDecoration(labelText: 'Observation *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ncrCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Non-Conformity Description',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: actCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Assigned Corrective Action *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Target Completion Date (YYYY-MM-DD)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: compCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Corrective Work Notes',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: reinspect,
                  onChanged: (v) => setModal(() => reinspect = v == true),
                  title: const Text('Request Re-inspection'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (obsCtrl.text.trim().isEmpty ||
                    actCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Observation and Assigned Corrective Action are required.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.of(ctx).pop(
                  FailedChecklistActionRecord(
                    itemId: itemId,
                    observation: obsCtrl.text.trim(),
                    nonConformity: ncrCtrl.text.trim(),
                    assignedAction: actCtrl.text.trim(),
                    targetDate: dateCtrl.text.trim(),
                    completionNotes: compCtrl.text.trim(),
                    reinspectionRequested: reinspect,
                  ),
                );
              },
              child: const Text('Save NCR'),
            ),
          ],
        ),
      ),
    );
    obsCtrl.dispose();
    ncrCtrl.dispose();
    actCtrl.dispose();
    dateCtrl.dispose();
    compCtrl.dispose();

    if (saved != null && mounted) {
      setState(() {
        _failedActions[itemId] = saved;
        // Never auto-mark failed item as Pass on edit; move to Reinspection Required if requested
        if (saved.reinspectionRequested) {
          _checkStates[itemId] = ChecklistStatus.reinspectionRequired;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    final correctCount = [
      for (var i = 0; i < l.quiz.length; i++)
        if (_quizSelections[i] == l.quiz[i].correctIndex) 1,
    ].length;

    return LiteScaffold(
      persona: widget.persona,
      title: 'Lesson Reference',
      showBackButton: true,
      actions: [
        IconButton(
          tooltip: 'Bookmark',
          onPressed: () {
            setState(() => _bookmarked = !_bookmarked);
            widget.onToggleBookmark();
          },
          icon: Icon(
            _bookmarked
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
          ),
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                Text(l.title, style: AppTokens.h1),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in l.targetRoles)
                      Chip(
                        label: Text(r, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[0],
                  title: '1. Objectives, Introduction & Importance',
                  children: [
                    for (final o in l.objectives) Text('• $o'),
                    const SizedBox(height: 8),
                    Text(l.introduction),
                    const SizedBox(height: 6),
                    Text(
                      'Why important: ${l.importance}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[1],
                  title: '2. Applicable Standards & Standard Heights / Measurements',
                  children: [
                    for (final ref in l.references)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '${ref.code} — ${ref.title} [${ref.requirementType} · Verified ${ref.verifiedDate}]',
                        ),
                      ),
                    const SizedBox(height: 8),
                    ...() {
                      final stdTbl =
                          ConstructionLearningExtensions.standardHeightsForCategory(
                            l.categoryId,
                          );
                      return [
                        Text(
                          stdTbl.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: [
                              for (final h in stdTbl.headers)
                                DataColumn(label: Text(h)),
                            ],
                            rows: [
                              for (final row in stdTbl.rows)
                                DataRow(
                                  cells: [
                                    for (final c in row) DataCell(Text(c)),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(stdTbl.note, style: AppTokens.caption),
                      ];
                    }(),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[2],
                  title: '3. Materials, Specifications, Tools & Preparation',
                  children: [
                    const Text(
                      'Materials:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final m in l.requiredMaterials) Text('• $m'),
                    const SizedBox(height: 6),
                    const Text(
                      'Tools & Equipment:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final t in l.toolsEquipment) Text('• $t'),
                    const SizedBox(height: 6),
                    const Text(
                      'Before Starting:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final p in l.preparationMethod) Text('• $p'),
                  ],
                ),
                if (l.measurementTables.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final tbl in l.measurementTables)
                    _SectionCard(
                      title: tbl.title,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: [
                              for (final h in tbl.headers)
                                DataColumn(label: Text(h)),
                            ],
                            rows: [
                              for (final row in tbl.rows)
                                DataRow(
                                  cells: [
                                    for (final c in row) DataCell(Text(c)),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(tbl.note, style: AppTokens.caption),
                      ],
                    ),
                ],
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[3],
                  title: '4 & 5. Step-by-Step Execution Method',
                  children: [
                    SizedBox(key: _sectionKeys[4], height: 0),
                    for (final s in l.executionSteps) ...[
                      Text(
                        'Step ${s.stepNumber}: ${s.activity}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(s.description),
                      Text(
                        '• Materials: ${s.materials}',
                        style: AppTokens.caption,
                      ),
                      Text('• Tools: ${s.tools}', style: AppTokens.caption),
                      Text(
                        '• Measurement: ${s.measurement}',
                        style: AppTokens.caption,
                      ),
                      Text(
                        '• Quality Check: ${s.qualityCheck}',
                        style: AppTokens.caption,
                      ),
                      Text('• Safety: ${s.safety}', style: AppTokens.caption),
                      Text(
                        '• Expected Result: ${s.expectedResult}',
                        style: AppTokens.caption,
                      ),
                      const Divider(height: 14),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[5],
                  title: '6. Topic-Specific Site Inspection Checklist',
                  children: [
                    for (final c in l.inspectionChecklist) ...[
                      Text(
                        '[${c.phase}] ${c.item}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Inspect: ${c.whatToInspect} | Method: ${c.howToInspect} | Ref: ${c.standardRef} | Criteria: ${c.acceptanceCriteria}',
                        style: AppTokens.caption,
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<ChecklistStatus>(
                        isExpanded: true,
                        initialValue:
                            _checkStates[c.id] ?? ChecklistStatus.pending,
                        decoration: const InputDecoration(
                          labelText: 'Inspection Status',
                          isDense: true,
                        ),
                        items: ChecklistStatus.values
                            .map(
                              (st) => DropdownMenuItem(
                                value: st,
                                child: Text(st.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _checkStates[c.id] = v);
                          if (v == ChecklistStatus.fail) {
                            _openFailedActionDialog(c.id, c.item);
                          }
                        },
                      ),
                      if (_failedActions.containsKey(c.id)) ...[
                        const SizedBox(height: 4),
                        Text(
                          'NCR: ${_failedActions[c.id]!.observation} · Action: ${_failedActions[c.id]!.assignedAction} (Due ${_failedActions[c.id]!.targetDate})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[6],
                  title: '7–12. Quality, Safety, Testing, Mistakes, Corrective Actions & Calculations',
                  children: [
                    SizedBox(key: _sectionKeys[7], height: 0),
                    SizedBox(key: _sectionKeys[8], height: 0),
                    SizedBox(key: _sectionKeys[9], height: 0),
                    SizedBox(key: _sectionKeys[10], height: 0),
                    SizedBox(key: _sectionKeys[11], height: 0),
                    Text(
                      'Quality Control: ${l.qualityInspection}',
                      style: AppTokens.body,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Safety & HSE:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final s in l.safetyChecklist) Text('• $s'),
                    const SizedBox(height: 6),
                    const Text(
                      'Testing Methods:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final t in l.testingMethods) Text('• $t'),
                    const SizedBox(height: 6),
                    const Text(
                      'Common Mistakes & Defects:',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    for (final m in l.commonMistakes) Text('• $m'),
                    for (final d in l.defectIdentification)
                      Text('• Defect: $d'),
                    for (final a in l.correctiveActions) Text('• Fix: $a'),
                    const SizedBox(height: 6),
                    Text('Practical Example: ${l.practicalExample}'),
                    const SizedBox(height: 4),
                    Text(
                      'Calculation Example: ${l.calculationExample}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Final Approval: ${l.finalApproval}',
                      style: AppTokens.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[12],
                  title: '13. Drawing References & Coordination',
                  children: [
                    for (final d
                        in ConstructionLearningExtensions.drawingReferencesForCategory(
                          l.categoryId,
                        ))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $d'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[13],
                  title: '14. Demo Apps & Engineering Software',
                  children: [
                    for (final sw
                        in ConstructionLearningExtensions.softwareForCategory(
                          l.categoryId,
                        ))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${sw.name} — ${sw.process}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${sw.purpose} Example: ${sw.practicalExample}',
                              style: AppTokens.caption,
                            ),
                            InkWell(
                              onTap: () async {
                                final uri = Uri.tryParse(sw.officialWebsite);
                                if (uri != null) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              child: Text(
                                sw.officialWebsite,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _SectionCard(
                  key: _sectionKeys[14],
                  title: '15. Knowledge Assessment & Completion',
                  children: [
                    for (var qi = 0; qi < l.quiz.length; qi++) ...[
                      Text(
                        'Q${qi + 1}. ${l.quiz[qi].question}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      RadioGroup<int>(
                        groupValue: _quizSelections[qi],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _quizSelections[qi] = v);
                          }
                        },
                        child: Column(
                          children: [
                            for (
                              var oi = 0;
                              oi < l.quiz[qi].options.length;
                              oi++
                            )
                              RadioListTile<int>(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                value: oi,
                                title: Text(l.quiz[qi].options[oi]),
                              ),
                          ],
                        ),
                      ),
                      if (_quizSubmitted)
                        Text(
                          _quizSelections[qi] == l.quiz[qi].correctIndex
                              ? 'Correct: ${l.quiz[qi].explanation}'
                              : 'Incorrect: ${l.quiz[qi].explanation}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color:
                                _quizSelections[qi] == l.quiz[qi].correctIndex
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _quizSubmitted = true),
                            child: Text(
                              _quizSubmitted
                                  ? 'Score: $correctCount / ${l.quiz.length}'
                                  : 'Check Quiz Answers',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              final next = !_completed;
                              setState(() => _completed = next);
                              widget.onSetCompleted(next);
                            },
                            icon: Icon(
                              _completed
                                  ? Icons.check_circle_rounded
                                  : Icons.check_circle_outline_rounded,
                            ),
                            label: Text(
                              _completed ? 'Completed' : 'Mark Completed',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _sectionNavTitles.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) => ChoiceChip(
                label: Text(
                  _sectionNavTitles[idx],
                  style: const TextStyle(fontSize: 11),
                ),
                selected: _activeJumpIndex == idx,
                onSelected: (_) => _jumpToSection(idx),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTokens.h2),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Dedicated Site Engineer Daily Checklist Screen (Civil, Electrical, Plumbing, General).
class DailySiteChecklistScreen extends StatefulWidget {
  const DailySiteChecklistScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<DailySiteChecklistScreen> createState() =>
      _DailySiteChecklistScreenState();
}

class _DailySiteChecklistScreenState extends State<DailySiteChecklistScreen> {
  static const _kStorageKey = 'iris_daily_site_checklist_v1';
  String _discipline = 'All';
  final Map<String, ChecklistStatus> _statuses = {};
  final Map<String, String> _remarks = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStorageKey);
      if (raw == null || !mounted) return;
      final map = jsonDecode(raw);
      if (map is Map) {
        setState(() {
          for (final e in map.entries) {
            if (e.value is Map) {
              final stName = '${e.value['status'] ?? 'pending'}';
              _statuses['${e.key}'] = ChecklistStatus.values.firstWhere(
                (v) => v.name == stName,
                orElse: () => ChecklistStatus.pending,
              );
              _remarks['${e.key}'] = '${e.value['remarks'] ?? ''}';
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final out = <String, dynamic>{};
      for (final item in ConstructionLearningExtensions.dailySiteChecklist) {
        out[item.id] = {
          'status': (_statuses[item.id] ?? ChecklistStatus.pending).name,
          'remarks': _remarks[item.id] ?? '',
        };
      }
      await prefs.setString(_kStorageKey, jsonEncode(out));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final items = ConstructionLearningExtensions.dailySiteChecklist.where((i) {
      return _discipline == 'All' || i.discipline == _discipline;
    }).toList();

    return LiteScaffold(
      persona: widget.persona,
      title: 'Site Engineer Daily Checklist',
      showBackButton: true,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in const [
                'All',
                'Civil',
                'Electrical',
                'Plumbing',
                'General',
              ])
                ChoiceChip(
                  label: Text(d),
                  selected: _discipline == d,
                  onSelected: (_) => setState(() => _discipline = d),
                ),
            ],
          ),
          const SizedBox(height: 12),
          for (final item in items) ...[
            _SectionCard(
              title: '[${item.discipline}] ${item.title}',
              children: [
                Text(
                  '${item.whatToVerify} (${item.standardRef})',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ChecklistStatus>(
                  isExpanded: true,
                  initialValue: _statuses[item.id] ?? ChecklistStatus.pending,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    isDense: true,
                  ),
                  items: ChecklistStatus.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _statuses[item.id] = v);
                    _save();
                  },
                ),
                const SizedBox(height: 6),
                TextFormField(
                  initialValue: _remarks[item.id] ?? '',
                  decoration: const InputDecoration(
                    labelText: 'Site Remarks / Corrective Action',
                    isDense: true,
                  ),
                  onChanged: (val) {
                    _remarks[item.id] = val;
                    _save();
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
