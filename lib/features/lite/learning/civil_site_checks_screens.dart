import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'civil_site_checks_data.dart';
import 'civil_site_checks_progress.dart';
import 'construction_learning_data.dart';

/// Learning → Civil Site Checks — exactly five content cards.
class CivilSiteChecksHubScreen extends StatefulWidget {
  const CivilSiteChecksHubScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<CivilSiteChecksHubScreen> createState() =>
      _CivilSiteChecksHubScreenState();
}

class _CivilSiteChecksHubScreenState extends State<CivilSiteChecksHubScreen> {
  final Map<String, CivilLessonProgress> _progress = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final map = <String, CivilLessonProgress>{};
    for (final c in CivilSiteChecksCatalog.contents) {
      map[c.id] = await CivilSiteChecksProgressStore.lesson(c.id);
    }
    if (!mounted) return;
    setState(() {
      _progress
        ..clear()
        ..addAll(map);
      _loading = false;
    });
  }

  int get _completedCount => _progress.values
      .where((p) => p.status == CivilLearningStatus.completed)
      .length;

  @override
  Widget build(BuildContext context) {
    final total = CivilSiteChecksCatalog.contents.length;
    final overall = total == 0 ? 0.0 : _completedCount / total;

    return LiteScaffold(
      persona: widget.persona,
      title: CivilSiteChecksCatalog.categoryTitle,
      showBackButton: true,
      body: _loading
          ? const LiteStateView.loading()
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                IrisPageHeader(
                  eyebrow: 'Learning',
                  title: 'Civil Site Checks',
                  description: CivilSiteChecksCatalog.categorySummary,
                ),
                const SizedBox(height: 12),
                IrisModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IrisStatRow(
                        children: [
                          IrisStatCard(
                            label: 'Completed',
                            value: '$_completedCount',
                            icon: Icons.check_circle_outline,
                            background: AppColors.kpiProgressBg,
                            foreground: AppColors.kpiProgress,
                          ),
                          IrisStatCard(
                            label: 'Total',
                            value: '$total',
                            icon: Icons.menu_book_outlined,
                            background: AppColors.kpiActualBg,
                            foreground: AppColors.kpiActual,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: overall.clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: AppColors.surfaceElevated,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Overall progress: $_completedCount of $total contents completed',
                        style: AppTokens.caption,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Educational learning only — completion does not approve real site work.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final content in CivilSiteChecksCatalog.contents) ...[
                  _ContentCard(
                    content: content,
                    progress: _progress[content.id] ??
                        CivilLessonProgress.empty(content.id),
                    onOpen: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CivilSiteChecksLessonScreen(
                            persona: widget.persona,
                            content: content,
                          ),
                        ),
                      );
                      await _load();
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({
    required this.content,
    required this.progress,
    required this.onOpen,
  });

  final CivilSiteCheckContent content;
  final CivilLessonProgress progress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final status = progress.status;
    final statusLabel = switch (status) {
      CivilLearningStatus.notStarted => 'Not Started',
      CivilLearningStatus.inProgress => 'In Progress',
      CivilLearningStatus.completed => 'Completed',
    };
    final reviewed = progress.reviewedChecklistIds.length;
    final checklistPct = content.checklistCount == 0
        ? 0.0
        : reviewed / content.checklistCount;
    final buttonLabel = status == CivilLearningStatus.notStarted
        ? 'Start Learning'
        : status == CivilLearningStatus.completed
            ? 'Review Again'
            : 'Continue Learning';

    return IrisModuleCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(content.icon, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CONTENT ${content.number.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      content.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              IrisStatusBadge(
                label: statusLabel,
                tone: status == CivilLearningStatus.completed
                    ? IrisBadgeTone.success
                    : status == CivilLearningStatus.inProgress
                        ? IrisBadgeTone.warning
                        : IrisBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(content.shortDescription, style: AppTokens.caption),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MetaChip(
                icon: Icons.schedule_rounded,
                label: '${content.durationMinutes} min',
              ),
              _MetaChip(
                icon: Icons.signal_cellular_alt_rounded,
                label: content.difficulty,
              ),
              _MetaChip(
                icon: Icons.checklist_rounded,
                label: '${content.checklistCount} checklist items',
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: checklistPct.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: const Color(0xFFE2E8F0),
            color: AppColors.primary,
          ),
          const SizedBox(height: 4),
          Text(
            'Checklist reviewed: $reviewed / ${content.checklistCount}',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 12),
          IrisPrimaryButton(
            label: buttonLabel,
            expanded: true,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Structured 11-section learning experience for one Civil Site Checks content.
class CivilSiteChecksLessonScreen extends StatefulWidget {
  const CivilSiteChecksLessonScreen({
    super.key,
    required this.persona,
    required this.content,
  });

  final LitePersona persona;
  final CivilSiteCheckContent content;

  @override
  State<CivilSiteChecksLessonScreen> createState() =>
      _CivilSiteChecksLessonScreenState();
}

class _CivilSiteChecksLessonScreenState
    extends State<CivilSiteChecksLessonScreen> {
  static const _sectionTitles = [
    'Overview',
    'Learning Objectives',
    'Technical Explanation',
    'Site Inspection Procedure',
    'What to Check',
    'Practical Checklist',
    'Common Site Mistakes',
    'Safety Precautions',
    'Reference Materials',
    'Knowledge Check',
    'Completion',
  ];

  late CivilLessonProgress _progress;
  bool _loading = true;
  int _section = 0;
  bool _quizSubmitted = false;
  final Map<int, int> _quizSelections = {};

  CivilSiteCheckContent get content => widget.content;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final p = await CivilSiteChecksProgressStore.lesson(content.id);
    if (!mounted) return;
    setState(() {
      _progress = p.status == CivilLearningStatus.notStarted
          ? p.copyWith(
              status: CivilLearningStatus.inProgress,
              sectionIndex: 0,
            )
          : p;
      _section = _progress.sectionIndex.clamp(0, _sectionTitles.length - 1);
      _quizSubmitted = _progress.quizSubmitted;
      _quizSelections
        ..clear()
        ..addAll(_progress.quizSelections);
      _loading = false;
    });
    if (p.status == CivilLearningStatus.notStarted) {
      await _persist();
    }
  }

  Future<void> _persist() async {
    final next = _progress.copyWith(
      sectionIndex: _section,
      quizSelections: Map<int, int>.from(_quizSelections),
      quizSubmitted: _quizSubmitted,
    );
    _progress = next;
    await CivilSiteChecksProgressStore.upsert(content.id, next);
  }

  Future<void> _toggleChecklist(String id) async {
    final set = Set<String>.from(_progress.reviewedChecklistIds);
    if (!set.add(id)) set.remove(id);
    setState(() {
      _progress = _progress.copyWith(
        reviewedChecklistIds: set,
        status: CivilLearningStatus.inProgress,
      );
    });
    await CivilSiteChecksProgressStore.upsert(content.id, _progress);
  }

  Future<void> _goTo(int index) async {
    setState(() => _section = index.clamp(0, _sectionTitles.length - 1));
    await _persist();
  }

  Future<void> _submitQuiz() async {
    final quiz = content.lesson.quiz;
    var score = 0;
    for (var i = 0; i < quiz.length; i++) {
      if (_quizSelections[i] == quiz[i].correctIndex) score++;
    }
    setState(() {
      _quizSubmitted = true;
      _progress = _progress.copyWith(
        quizSubmitted: true,
        quizScore: score,
        status: CivilLearningStatus.inProgress,
      );
    });
    await CivilSiteChecksProgressStore.upsert(content.id, _progress);
  }

  Future<void> _retryQuiz() async {
    setState(() {
      _quizSubmitted = false;
      _quizSelections.clear();
      _progress = _progress.copyWith(
        quizSubmitted: false,
        quizScore: 0,
        quizSelections: {},
      );
    });
    await CivilSiteChecksProgressStore.upsert(content.id, _progress);
  }

  Future<void> _markComplete() async {
    final allReviewed = content.lesson.inspectionChecklist
        .every((c) => _progress.reviewedChecklistIds.contains(c.id));
    final quizOk = content.lesson.quiz.isEmpty || _quizSubmitted;
    if (!allReviewed || !quizOk) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Finish required activities'),
          content: Text(
            !allReviewed
                ? 'Review every educational checklist item before marking complete.'
                : 'Submit the knowledge assessment before marking complete.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() {
      _progress = _progress.copyWith(status: CivilLearningStatus.completed);
    });
    await CivilSiteChecksProgressStore.upsert(content.id, _progress);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Content marked complete (educational only — not site approval).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'CONTENT ${content.number.toString().padLeft(2, '0')}',
      showBackButton: true,
      body: _loading
          ? const LiteStateView.loading()
          : Column(
              children: [
                _SectionHeader(
                  title: content.title,
                  sectionIndex: _section,
                  sectionTitle: _sectionTitles[_section],
                  total: _sectionTitles.length,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppTokens.md),
                    children: [
                      _buildSectionBody(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: IrisSecondaryButton(
                            label: 'Previous',
                            expanded: true,
                            onPressed: _section == 0
                                ? null
                                : () => _goTo(_section - 1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: IrisPrimaryButton(
                            label: 'Next',
                            expanded: true,
                            onPressed: _section >= _sectionTitles.length - 1
                                ? null
                                : () => _goTo(_section + 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionBody() {
    final lesson = content.lesson;
    switch (_section) {
      case 0:
        return _ExpandableBlocks(
          blocks: [
            ('What this inspection is', lesson.introduction),
            ('Why it matters', lesson.importance),
            ('Learning outcome', content.learningOutcome),
          ],
        );
      case 1:
        return _BulletCard(
          title: 'Learning objectives',
          items: lesson.objectives,
        );
      case 2:
        return Column(
          children: [
            _ExpandableBlocks(
              blocks: [
                for (final t in content.topics) (t, _topicBlurb(t)),
              ],
            ),
            const SizedBox(height: 10),
            _BulletCard(
              title: 'Materials typically involved',
              items: lesson.requiredMaterials,
            ),
            const SizedBox(height: 10),
            _BulletCard(
              title: 'Tools & equipment',
              items: lesson.toolsEquipment,
            ),
          ],
        );
      case 3:
        return _NumberedCard(
          title: 'Site inspection procedure',
          items: content.procedureSteps,
        );
      case 4:
        return _BulletCard(
          title: 'Important inspection points',
          items: [
            for (final s in lesson.executionSteps)
              '${s.activity}: ${s.description}',
          ],
        );
      case 5:
        return _ChecklistSection(
          items: lesson.inspectionChecklist,
          reviewed: _progress.reviewedChecklistIds,
          onToggle: _toggleChecklist,
        );
      case 6:
        return _BulletCard(
          title: 'Common site mistakes',
          items: [
            ...lesson.commonMistakes,
            ...content.commonMistakesExtra,
          ],
        );
      case 7:
        return _BulletCard(
          title: 'Safety precautions',
          items: [
            ...content.safetyNotes,
            ...lesson.safetyChecklist,
          ],
        );
      case 8:
        return Column(
          children: [
            _BulletCard(
              title: 'Standards & project references',
              items: [
                for (final r in lesson.references)
                  '${r.code} — ${r.title} (${r.requirementType})',
              ],
            ),
            const SizedBox(height: 10),
            for (final table in lesson.measurementTables)
              _TableCard(table: table),
            const SizedBox(height: 10),
            const _InfoBanner(
              text:
                  'Visuals: use approved project drawings and site photos on your project. This module uses construction icons — not stock or misleading diagrams.',
            ),
          ],
        );
      case 9:
        return _QuizSection(
          questions: lesson.quiz,
          selections: _quizSelections,
          submitted: _quizSubmitted,
          score: _progress.quizScore,
          onSelect: (qi, oi) {
            if (_quizSubmitted) return;
            setState(() => _quizSelections[qi] = oi);
          },
          onSubmit: _submitQuiz,
          onRetry: _retryQuiz,
        );
      default:
        return _CompletionSection(
          content: content,
          progress: _progress,
          onMarkComplete: _markComplete,
        );
    }
  }

  String _topicBlurb(String topic) {
    return 'Study how to inspect “$topic” on site using approved drawings and the applicable project specification. Record observations before accepting the work stage.';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.sectionIndex,
    required this.sectionTitle,
    required this.total,
  });

  final String title;
  final int sectionIndex;
  final String sectionTitle;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Section ${sectionIndex + 1} of $total — $sectionTitle',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (sectionIndex + 1) / total,
            minHeight: 5,
            backgroundColor: const Color(0xFFE2E8F0),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _ExpandableBlocks extends StatelessWidget {
  const _ExpandableBlocks({required this.blocks});

  final List<(String, String)> blocks;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final b in blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                title: Text(
                  b.$1,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                children: [
                  Text(b.$2, style: AppTokens.body),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: TextStyle(color: AppColors.primary)),
                  Expanded(child: Text(item, style: AppTokens.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NumberedCard extends StatelessWidget {
  const _NumberedCard({required this.title, required this.items});

  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(items[i], style: AppTokens.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ChecklistSection extends StatelessWidget {
  const _ChecklistSection({
    required this.items,
    required this.reviewed,
    required this.onToggle,
  });

  final List<LessonChecklistItem> items;
  final Set<String> reviewed;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final done = items.where((i) => reviewed.contains(i.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InfoBanner(
          text:
              'Educational checklist — reviewing an item does not create a real site inspection record or approve work.',
        ),
        const SizedBox(height: 10),
        Text(
          'Reviewed $done of ${items.length} items',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: ExpansionTile(
                leading: Checkbox(
                  value: reviewed.contains(item.id),
                  activeColor: AppColors.primary,
                  onChanged: (_) => onToggle(item.id),
                ),
                title: Text(
                  item.item,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(item.phase, style: AppTokens.caption),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  _kv('What to check', item.whatToInspect),
                  _kv('How / why', item.howToInspect),
                  _kv('Reference', item.standardRef),
                  _kv('Expected', item.acceptanceCriteria),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: AppTokens.body,
          children: [
            TextSpan(
              text: '$k: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: v),
          ],
        ),
      ),
    );
  }
}

class _QuizSection extends StatelessWidget {
  const _QuizSection({
    required this.questions,
    required this.selections,
    required this.submitted,
    required this.score,
    required this.onSelect,
    required this.onSubmit,
    required this.onRetry,
  });

  final List<QuizQuestion> questions;
  final Map<int, int> selections;
  final bool submitted;
  final int score;
  final void Function(int questionIndex, int optionIndex) onSelect;
  final VoidCallback onSubmit;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final allAnswered = questions.isNotEmpty &&
        List.generate(questions.length, (i) => i)
            .every(selections.containsKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Knowledge assessment',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Answers stay hidden until you submit.',
          style: AppTokens.caption,
        ),
        const SizedBox(height: 12),
        for (var qi = 0; qi < questions.length; qi++) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Q${qi + 1}. ${questions[qi].question}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (var oi = 0; oi < questions[qi].options.length; oi++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      selections[qi] == oi
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    title: Text(
                      questions[qi].options[oi],
                      style: AppTokens.body,
                    ),
                    onTap: submitted ? null : () => onSelect(qi, oi),
                  ),
                if (submitted) ...[
                  const SizedBox(height: 6),
                  Text(
                    selections[qi] == questions[qi].correctIndex
                        ? 'Correct'
                        : 'Incorrect',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: selections[qi] == questions[qi].correctIndex
                          ? AppColors.success
                          : const Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(questions[qi].explanation, style: AppTokens.caption),
                ],
              ],
            ),
          ),
        ],
        if (submitted)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Score: $score / ${questions.length}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: IrisPrimaryButton(
                label: 'Submit assessment',
                expanded: true,
                onPressed: submitted || !allAnswered ? null : onSubmit,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: IrisSecondaryButton(
                label: 'Retry',
                expanded: true,
                onPressed: submitted ? onRetry : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompletionSection extends StatelessWidget {
  const _CompletionSection({
    required this.content,
    required this.progress,
    required this.onMarkComplete,
  });

  final CivilSiteCheckContent content;
  final CivilLessonProgress progress;
  final VoidCallback onMarkComplete;

  @override
  Widget build(BuildContext context) {
    final reviewed = progress.reviewedChecklistIds.length;
    final total = content.checklistCount;
    final completed = progress.status == CivilLearningStatus.completed;

    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            completed ? 'Content completed' : 'Mark learning complete',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            content.learningOutcome,
            style: AppTokens.body,
          ),
          const SizedBox(height: 10),
          Text('Checklist reviewed: $reviewed / $total'),
          Text(
            progress.quizSubmitted
                ? 'Assessment score: ${progress.quizScore} / ${content.lesson.quiz.length}'
                : 'Assessment: not submitted',
          ),
          const SizedBox(height: 12),
          const _InfoBanner(
            text:
                'Marking complete tracks your learning progress only. It does not approve real construction work.',
          ),
          const SizedBox(height: 12),
          IrisPrimaryButton(
            label: completed ? 'Already completed' : 'Mark as completed',
            expanded: true,
            onPressed: completed ? null : onMarkComplete,
          ),
        ],
      ),
    );
  }
}

class _TableCard extends StatelessWidget {
  const _TableCard({required this.table});

  final MeasurementTable table;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IrisModuleCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              table.title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 36,
                columns: [
                  for (final h in table.headers)
                    DataColumn(label: Text(h, style: AppTokens.caption)),
                ],
                rows: [
                  for (final row in table.rows)
                    DataRow(
                      cells: [
                        for (final cell in row)
                          DataCell(Text(cell, style: AppTokens.caption)),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(table.note, style: AppTokens.caption),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
      ),
    );
  }
}
