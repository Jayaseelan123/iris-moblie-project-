import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../learning/civil_site_checks_data.dart';
import '../learning/civil_site_checks_screens.dart';
import '../learning/construction_learning_screens.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

class _ReferenceGuide {
  const _ReferenceGuide({
    required this.id,
    required this.category,
    required this.standard,
    required this.title,
    required this.description,
    this.videoUrl,
    this.tableTitle,
    this.tableHeaders = const [],
    this.tableRows = const [],
    this.checklistTopics = const [],
  });

  final String id;
  final String category; // 'ELECTRICAL', 'PLUMBING', 'CIVIL SITE CHECKS'
  final String standard;
  final String title;
  final String description;
  final String? videoUrl;
  final String? tableTitle;
  final List<String> tableHeaders;
  final List<List<String>> tableRows;
  final List<String> checklistTopics;
}

const List<_ReferenceGuide> _kCuratedIsGuides = [
  _ReferenceGuide(
    id: 'guide_1',
    category: 'ELECTRICAL',
    standard: 'IS 732:2019 / IS 694',
    title: 'Domestic & Commercial Copper Wire Sizing, Ampacity & MCB Ratings',
    description: 'Standard IS 694 / IS 732 copper conductor sizes, current-carrying capacities, and matching MCB / RCCB ratings for Indian building circuits.',
    videoUrl: 'https://www.youtube-nocookie.com/embed/videoseries',
    tableTitle: 'Copper Wire Size vs MCB Rating (Single Phase 230V)',
    tableHeaders: [
      'Circuit Application',
      'Copper Wire (sq.mm)',
      'Max Safe Load (A)',
      'Recommended MCB',
      'Earthing Wire',
    ],
    tableRows: [
      [
        'Lighting & Fans',
        '1.0 – 1.5 sq.mm',
        '10 – 14 A',
        '6A / 10A Type B',
        '1.0 sq.mm Green',
      ],
      [
        '6A General Sockets',
        '1.5 sq.mm',
        '14 A',
        '10A Type B',
        '1.5 sq.mm Green',
      ],
      [
        '16A Power / Geyser / Microwave',
        '2.5 sq.mm',
        '20 A',
        '16A Type C',
        '1.5 sq.mm Green',
      ],
      [
        '1.5 Ton – 2 Ton Split AC',
        '4.0 sq.mm',
        '27 A',
        '20A / 25A Type C',
        '2.5 sq.mm Green',
      ],
      [
        'Main Sub-Distribution Feeder',
        '6.0 – 10.0 sq.mm',
        '36 – 50 A',
        '32A / 40A DP + 30mA RCCB',
        '4.0 sq.mm Green',
      ],
    ],
  ),
  _ReferenceGuide(
    id: 'guide_2',
    category: 'ELECTRICAL',
    standard: 'IS 732 / IS 3043',
    title: 'IS 732 Earthing Checks, Conduit Depth & Wire Color Coding',
    description: 'Field verification rules for phase/neutral/earth insulation colors, concealed PVC conduit wall-chasing limits, and RCCB trip testing.',
    checklistTopics: [
      'Earthing checks',
      'Conduit depth',
      'Wire colour coding',
      'RCCB trip testing',
    ],
  ),
  _ReferenceGuide(
    id: 'guide_3',
    category: 'PLUMBING',
    standard: 'IS 15778 / IS 4985 / IS 13592',
    title: 'CPVC, uPVC & SWR Pipe Selection, Pressure Class & Slope Standards',
    description: 'Practical guide to choosing SDR-11 / SDR-13.5 CPVC for hot/cold lines, uPVC Schedule 40/80 for cold risers, and Type A/B SWR drainage slopes.',
    checklistTopics: [
      'CPVC and uPVC pipe selection',
      'Pressure class',
      'SWR pipe selection',
      'Drainage gradients',
    ],
  ),
  _ReferenceGuide(
    id: 'guide_4',
    category: 'PLUMBING',
    standard: 'IS 3067 / NBC Part 9',
    title: 'Toilet Sunken Slab Waterproofing & Ponding Test Checklist',
    description: 'Step-by-step field checklist for brick-bat coba / polymer coating, sleeve sealing around Nahani traps, and mandatory 72-hour ponding test.',
    checklistTopics: [
      'Toilet sunken slab waterproofing',
      'Brick-bat coba / polymer coating',
      'Sleeve sealing',
      'Ponding test checklist',
    ],
  ),
  _ReferenceGuide(
    id: 'guide_5',
    category: 'CIVIL SITE CHECKS',
    standard: 'IS 456:2000',
    title: 'IS 456:2000 Clear Cover, Concrete Slump & Minimum Curing Checklist',
    description: 'Essential pre-pour and post-pour concrete checks for Site Engineers: nominal cover blocks, slump tolerances, cube sampling, and deshuttering days.',
    checklistTopics: [
      'Clear cover',
      'Concrete slump',
      'Cube sampling',
      'Minimum curing',
      'Deshuttering checks',
    ],
  ),
  _ReferenceGuide(
    id: 'guide_6',
    category: 'CIVIL SITE CHECKS',
    standard: 'IS 1786 / SP 34 / IS 13920',
    title:
        'IS 1786 & SP 34 Rebar Lapping, Stirrup Hooks & Chair Spacing Checks',
    description: 'Before-pour steel inspection checks: staggered lap zones (≤50% bars at one section), 135° seismic stirrup hooks, and spacer chair spacing.',
    checklistTopics: [
      'Rebar lapping',
      'Stirrup hooks',
      'Chair spacing',
      'Reinforcement inspection',
    ],
  ),
];

const List<String> _kLearningCategories = [
  'All Standards',
  'Electrical',
  'Plumbing',
  'Civil Site Checks',
];

class LiteLearningScreen extends StatefulWidget {
  const LiteLearningScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialGuides,
  });

  final LitePersona persona;
  final List<Map<String, dynamic>>? initialGuides;

  @override
  State<LiteLearningScreen> createState() => _LiteLearningScreenState();
}

class _LiteLearningScreenState extends State<LiteLearningScreen> {
  final _api = LiteApi();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  List<_ReferenceGuide> _guides = _kCuratedIsGuides;
  String _selectedCategory = 'All Standards';
  _ReferenceGuide? _selectedGuide;

  bool get _isOrgAdmin => widget.persona == LitePersona.organizationAdmin;

  @override
  void initState() {
    super.initState();
    if (widget.initialGuides != null) {
      if (widget.initialGuides!.isNotEmpty) {
        _guides = _mapBackendGuides(widget.initialGuides!);
      } else {
        _guides = _kCuratedIsGuides;
      }
      _loading = false;
    } else {
      _load();
    }
  }

  List<_ReferenceGuide> _mapBackendGuides(List<Map<String, dynamic>> rows) {
    final mapped = <_ReferenceGuide>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final title = '${r['title'] ?? r['name'] ?? ''}'.trim();
      if (title.isEmpty) continue;
      final cat = '${r['category'] ?? ''}'.trim().toUpperCase();
      final curatedMatch = _kCuratedIsGuides
          .where((g) => g.title.toLowerCase() == title.toLowerCase())
          .toList();
      final fallback = curatedMatch.isNotEmpty ? curatedMatch.first : null;
      mapped.add(
        _ReferenceGuide(
          id: '${r['id'] ?? fallback?.id ?? 'guide_$i'}',
          category: cat.isNotEmpty
              ? cat
              : (fallback?.category ?? 'CIVIL SITE CHECKS'),
          standard:
              '${r['standard'] ?? r['is_code'] ?? fallback?.standard ?? ''}',
          title: title,
          description:
              '${r['description'] ?? r['summary'] ?? fallback?.description ?? ''}',
          videoUrl: (r['video_url'] ?? r['videoUrl'] ?? fallback?.videoUrl)
              ?.toString(),
          tableTitle: fallback?.tableTitle,
          tableHeaders: fallback?.tableHeaders ?? const [],
          tableRows: fallback?.tableRows ?? const [],
          checklistTopics: fallback?.checklistTopics ?? const [],
        ),
      );
    }
    return mapped.isEmpty ? _kCuratedIsGuides : mapped;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _api.learning();
      if (!mounted) return;
      setState(() {
        _items = rows;
        if (_isOrgAdmin) {
          _guides = rows.isNotEmpty
              ? _mapBackendGuides(rows)
              : _kCuratedIsGuides;
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).message;
      });
    }
  }

  List<_ReferenceGuide> get _filteredGuides {
    if (_selectedCategory == 'All Standards') return _guides;
    final target = _selectedCategory.toUpperCase();
    return _guides.where((g) => g.category.toUpperCase() == target).toList();
  }

  IconData _categoryIcon(String category) {
    final upper = category.toUpperCase();
    if (upper.contains('ELECTRICAL')) return Icons.bolt_outlined;
    if (upper.contains('PLUMBING')) return Icons.water_drop_outlined;
    return Icons.engineering_outlined;
  }

  void _openGuideDetail(_ReferenceGuide guide, bool isWide) {
    setState(() => _selectedGuide = guide);
    if (!isWide) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.85,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 8, 4),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.arrow_back, size: 18),
                        label: const Text('Back to Reference Guides'),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _GuideDetailPanel(guide: guide),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOrgAdmin) {
      return _buildOrgAdminLearning(context);
    }
    return _buildStandardLearning(context);
  }

  Widget _buildOrgAdminLearning(BuildContext context) {
    final filtered = _filteredGuides;
    return LiteScaffold(
      persona: widget.persona,
      title: 'Learning & IS-Code Standards',
      onRefresh: _load,
      actions: [
        IconButton(
          tooltip: 'Full Construction Learning & Daily Checklists',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  ConstructionLearningHubScreen(persona: widget.persona),
            ),
          ),
          icon: const Icon(Icons.menu_book_rounded),
        ),
      ],
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                return ListView(
                  padding: const EdgeInsets.all(AppTokens.md),
                  children: [
                    const IrisPageHeader(
                      eyebrow: 'Curated Indian Standards · Non-AI Reference',
                      title: 'Learning & IS-Code Standards',
                      description:
                          'Quick-reference electrical wire/MCB charts, plumbing pipe gradients, civil QA checklists, and walkthrough videos.',
                    ),
                    const SizedBox(height: 12),
                    IrisModuleCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Complete Construction Learning (20 Categories · Checklists · Quizzes)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IrisPrimaryButton(
                            label: 'Open',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ConstructionLearningHubScreen(
                                  persona: widget.persona,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Learning Categories (4 filters)
                    IrisFilterChips(
                      options: _kLearningCategories,
                      selected: _selectedCategory,
                      onSelected: (cat) => setState(() {
                        _selectedCategory = cat;
                        _selectedGuide = null;
                      }),
                    ),
                    const SizedBox(height: 16),

                    if (_selectedCategory == 'Civil Site Checks') ...[
                      _buildCivilSiteChecksEntry(),
                    ] else if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildGuidesSection(filtered, isWide: true),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: _selectedGuide == null
                                ? const _EmptyGuideSelectionCard()
                                : _GuideDetailPanel(guide: _selectedGuide!),
                          ),
                        ],
                      )
                    else ...[
                      _buildGuidesSection(filtered, isWide: false),
                      const SizedBox(height: 14),
                      const _EmptyGuideSelectionCard(),
                    ],
                  ],
                );
              },
            ),
    );
  }

  Widget _buildCivilSiteChecksEntry() {
    final contents = CivilSiteChecksCatalog.contents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IrisModuleCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Civil Site Checks',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Exactly five inspection learning contents with procedures, educational checklists, and knowledge assessments.',
                style: AppTokens.caption,
              ),
              const SizedBox(height: 10),
              IrisPrimaryButton(
                label: 'Open full Civil Site Checks hub',
                expanded: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        CivilSiteChecksHubScreen(persona: widget.persona),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final c in contents) ...[
          IrisModuleCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CivilSiteChecksLessonScreen(
                  persona: widget.persona,
                  content: c,
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  '${c.number}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: 13,
                  ),
                ),
              ),
              title: Text(
                c.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                '${c.difficulty} · ${c.durationMinutes} min · ${c.checklistCount} checklist items\n${c.shortDescription}',
                style: AppTokens.caption,
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const Text(
          'Educational only — completion does not approve real site work. Related IS guides remain under All Standards.',
          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _buildGuidesSection(
    List<_ReferenceGuide> filtered, {
    required bool isWide,
  }) {
    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reference Guides (${filtered.length})', style: AppTokens.h2),
          const SizedBox(height: 4),
          const Text(
            'Select a guide to inspect tables & video',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const IrisEmptyState(
              message: 'No reference guides in this category.',
              icon: Icons.menu_book_outlined,
            )
          else
            Column(
              children: [
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _GuideCard(
                    guide: filtered[i],
                    icon: _categoryIcon(filtered[i].category),
                    selected: _selectedGuide?.id == filtered[i].id,
                    onTap: () => _openGuideDetail(filtered[i], isWide),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStandardLearning(BuildContext context) {
    return LiteScaffold(
      persona: widget.persona,
      title: 'Learning Resources',
      onRefresh: _load,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ConstructionLearningHubScreen(persona: widget.persona),
          ),
        ),
        icon: const Icon(Icons.menu_book_rounded),
        label: const Text('20-Category Guide'),
      ),
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                const IrisPageHeader(
                  title: 'Learning Resources',
                  description:
                      'Civil site checks and construction learning references.',
                ),
                const SizedBox(height: 14),
                _buildCivilSiteChecksEntry(),
                const SizedBox(height: 14),
                if (_items.isEmpty)
                  const IrisEmptyState(
                    message:
                        'No additional learning resources from the server.',
                    icon: Icons.school_outlined,
                  )
                else ...[
                  const IrisSectionHeader(title: 'Other resources'),
                  const SizedBox(height: 10),
                  for (final item in _items) ...[
                    IrisModuleCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ConstructionLearningHubScreen(
                            persona: widget.persona,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.school_outlined),
                        title: Text(
                          '${item['title'] ?? item['name'] ?? 'Resource'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: _resourceSubtitle(item),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
    );
  }

  Widget? _resourceSubtitle(Map<String, dynamic> item) {
    final subtitle =
        '${item['description'] ?? item['summary'] ?? item['category'] ?? ''}';
    if (subtitle.trim().isEmpty) return null;
    return Text(subtitle);
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.guide,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final _ReferenceGuide guide;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.05)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(icon, size: 16, color: AppColors.primary),
                Text(
                  guide.category,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                if (guide.standard.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      guide.standard,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              guide.title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(guide.description, style: AppTokens.caption),
          ],
        ),
      ),
    );
  }
}

class _EmptyGuideSelectionCard extends StatelessWidget {
  const _EmptyGuideSelectionCard();

  @override
  Widget build(BuildContext context) {
    return const IrisEmptyState(
      message: 'Select a guide to inspect tables & video',
      icon: Icons.menu_book_outlined,
    );
  }
}

class _GuideDetailPanel extends StatelessWidget {
  const _GuideDetailPanel({required this.guide});

  final _ReferenceGuide guide;

  Future<void> _openVideo(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return IrisModuleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              IrisStatusBadge(label: guide.category),
              if (guide.standard.isNotEmpty)
                Text(
                  guide.standard,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(guide.title, style: AppTokens.h2),
          const SizedBox(height: 6),
          Text(guide.description, style: AppTokens.body),
          const SizedBox(height: 14),

          // Video Section
          if (guide.videoUrl != null && guide.videoUrl!.isNotEmpty) ...[
            Text(
              guide.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 6),
            IrisSecondaryButton(
              label: 'Open Video in New Tab ↗',
              icon: Icons.play_circle_outline,
              onPressed: () => _openVideo(context, guide.videoUrl!),
            ),
            const SizedBox(height: 14),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Video walkthrough is unavailable for this guide.',
                style: AppTokens.caption,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Reference Table (Guide 1) or Subject Checklist Topics (Guides 2-6)
          if (guide.tableTitle != null && guide.tableRows.isNotEmpty) ...[
            Text(
              guide.tableTitle!,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  AppColors.primaryLight,
                ),
                columnSpacing: 16,
                columns: [
                  for (final h in guide.tableHeaders)
                    DataColumn(
                      label: Text(
                        h,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
                rows: [
                  for (final r in guide.tableRows)
                    DataRow(
                      cells: [
                        for (final c in r)
                          DataCell(
                            Text(c, style: const TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ] else if (guide.checklistTopics.isNotEmpty) ...[
            const Text(
              'Covered Inspection Topics',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 6),
            for (final topic in guide.checklistTopics)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Expanded(child: Text(topic, style: AppTokens.body)),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.amberLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.amberDark),
              ),
              child: const Text(
                'Quick-reference summary only — detailed numeric tables are NOT VERIFIED in the local dataset. Consult official BIS standards and qualified engineering review.',
                style: TextStyle(fontSize: 12, color: AppColors.textPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

