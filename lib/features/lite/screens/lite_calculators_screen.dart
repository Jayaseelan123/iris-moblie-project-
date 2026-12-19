import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../calculators/civil_advanced_calculators_screen.dart';
import '../calculators/civil_calculator_screens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

/// Hub for deterministic Indian civil engineering calculators (zero AI).
class LiteCalculatorsScreen extends StatefulWidget {
  const LiteCalculatorsScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  State<LiteCalculatorsScreen> createState() => _LiteCalculatorsScreenState();
}

class _LiteCalculatorsScreenState extends State<LiteCalculatorsScreen> {
  final _searchCtrl = TextEditingController();
  String _category = 'All';
  String _query = '';

  static const _categories = [
    'All',
    'Measurements',
    'Concrete & Masonry',
    'Steel & Structure',
    'Earthwork & Survey',
    'Cost & Estimation',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final persona = widget.persona;
    final items = <_CalcMenuSpec>[
      _CalcMenuSpec(
        title: 'Length & Diagonal Calculator',
        subtitle: 'Rectangle, square, cuboid space diagonal & triangle check',
        category: 'Measurements',
        icon: Icons.square_foot_outlined,
        badge: 'Geometry',
        builder: () => LengthDiagonalCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Area Calculator',
        subtitle: '20 basic, combined & land plot shapes with diagrams',
        category: 'Measurements',
        icon: Icons.crop_square_rounded,
        badge: '20 Shapes',
        builder: () => AreaCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Volume Calculator',
        subtitle: '15 3D shapes, excavation & concrete volumes in m³/cft',
        category: 'Measurements',
        icon: Icons.view_in_ar_rounded,
        badge: '15 Shapes',
        builder: () => VolumeCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Concrete & Construction Calculator',
        subtitle: 'Slab, beam, column, footing & IS 456 mix quantities',
        category: 'Concrete & Masonry',
        icon: Icons.layers_outlined,
        badge: 'IS 456',
        builder: () => ConcreteConstructionScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Weight & Material Calculator',
        subtitle: 'IS 1786 rebar steel weight, 12m bars & tile boxes',
        category: 'Steel & Structure',
        icon: Icons.linear_scale_rounded,
        badge: 'IS 1786',
        builder: () => WeightMaterialScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Indian Civil Unit Converter',
        subtitle: 'Length, Area (cent/ground/acre), Volume (brass/cft) & Mass',
        category: 'Measurements',
        icon: Icons.swap_horiz_rounded,
        badge: 'Indian Units',
        builder: () => IndianUnitConverterScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Slope & Gradient Calculator',
        subtitle: 'Grade percentage, 1:N ratio, angle & inclined length',
        category: 'Measurements',
        icon: Icons.trending_up_rounded,
        badge: 'Gradient',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.slopeGradient,
        ),
      ),
      _CalcMenuSpec(
        title: 'Brickwork & Blockwork Estimator',
        subtitle: 'Custom brick/block sizes, deductions, mortar & wastage',
        category: 'Concrete & Masonry',
        icon: Icons.grid_view_rounded,
        badge: 'Masonry',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.brickwork,
        ),
      ),
      _CalcMenuSpec(
        title: 'Plaster, Putty & Paint Estimator',
        subtitle: 'Wall/ceiling plaster mortar, putty & paint litres',
        category: 'Concrete & Masonry',
        icon: Icons.format_paint_outlined,
        badge: 'Finishing',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.plasterPaint,
        ),
      ),
      _CalcMenuSpec(
        title: 'Bar Bending Schedule (BBS)',
        subtitle: 'Straight, L-bar, U-bar & stirrup cutting lengths (IS 2502)',
        category: 'Steel & Structure',
        icon: Icons.architecture_outlined,
        badge: 'IS 2502',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.bbsSteel,
        ),
      ),
      _CalcMenuSpec(
        title: 'Staircase & Waist Slab Estimator',
        subtitle: 'Risers, treads, slope angle & staircase concrete volume',
        category: 'Steel & Structure',
        icon: Icons.stairs_outlined,
        badge: 'Stairs',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.staircase,
        ),
      ),
      _CalcMenuSpec(
        title: 'Earthwork, Swell & Compaction',
        subtitle: 'In-situ, loose haulage & compacted backfill volumes',
        category: 'Earthwork & Survey',
        icon: Icons.terrain_outlined,
        badge: 'Earthwork',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.earthwork,
        ),
      ),
      _CalcMenuSpec(
        title: 'Surveying & Levelling (RL)',
        subtitle: 'Height of Instrument & Rise/Fall Reduced Level calculator',
        category: 'Earthwork & Survey',
        icon: Icons.explore_outlined,
        badge: 'Survey',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.surveying,
        ),
      ),
      _CalcMenuSpec(
        title: 'Road & Highway Layer Estimator',
        subtitle: 'GSB, WMM, bituminous layer volume & crown camber',
        category: 'Earthwork & Survey',
        icon: Icons.add_road_outlined,
        badge: 'Highway',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.roadHighway,
        ),
      ),
      _CalcMenuSpec(
        title: 'Construction Cost & Rate Analysis',
        subtitle: 'Material, labour, wastage, overheads, GST & rate/sq.ft',
        category: 'Cost & Estimation',
        icon: Icons.currency_rupee_rounded,
        badge: 'BOQ / Cost',
        builder: () => CivilAdvancedCalculatorScreen(
          persona: persona,
          kind: CivilAdvancedToolKind.costEstimator,
        ),
      ),
    ];

    final q = _query.trim().toLowerCase();
    final filtered = items.where((item) {
      if (_category != 'All' && item.category != _category) return false;
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.subtitle.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();

    return LiteScaffold(
      persona: persona,
      title: 'Civil Calculators',
      activeModule: LiteModule.calculators,
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Deterministic Pure Math · Zero AI',
            title: 'Civil Engineering Calculators',
            description:
                '15 specialized on-device construction calculators with step-by-step formulas, IS standards, and Indian civil units.',
          ),
          const SizedBox(height: 12),
          IrisSearchBar(
            controller: _searchCtrl,
            hintText: 'Search calculators (BBS, brickwork, slope, survey)…',
            onChanged: (v) => setState(() => _query = v),
            onClear: () {
              _searchCtrl.clear();
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: 10),
          IrisFilterChips(
            options: _categories,
            selected: _category,
            onSelected: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const IrisEmptyState(
              message: 'No calculators match your search.',
              icon: Icons.calculate_outlined,
            )
          else
            for (var i = 0; i < filtered.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _CalcTileCard(item: filtered[i]),
            ],
        ],
      ),
    );
  }
}

class _CalcTileCard extends StatelessWidget {
  const _CalcTileCard({required this.item});

  final _CalcMenuSpec item;

  @override
  Widget build(BuildContext context) {
    return IrisModuleCard(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => item.builder())),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IrisStatusBadge(label: item.badge),
                  ],
                ),
                const SizedBox(height: 3),
                Text(item.subtitle, style: AppTokens.caption),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _CalcMenuSpec {
  const _CalcMenuSpec({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.badge,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final String badge;
  final Widget Function() builder;
}
