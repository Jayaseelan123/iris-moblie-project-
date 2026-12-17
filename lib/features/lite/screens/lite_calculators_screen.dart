import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../calculators/civil_calculator_screens.dart';
import '../design_system/iris_lite_ui.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';

/// Hub for the 6 deterministic Indian civil engineering calculators (zero AI).
class LiteCalculatorsScreen extends StatelessWidget {
  const LiteCalculatorsScreen({super.key, required this.persona});

  final LitePersona persona;

  @override
  Widget build(BuildContext context) {
    final items = <_CalcMenuSpec>[
      _CalcMenuSpec(
        title: 'Length & Diagonal Calculator',
        subtitle: 'Rectangle, square, cuboid space diagonal & triangle check',
        icon: Icons.square_foot_outlined,
        badge: 'Geometry',
        builder: () => LengthDiagonalCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Area Calculator',
        subtitle: '20 basic, combined & land plot shapes with diagrams',
        icon: Icons.crop_square_rounded,
        badge: '20 Shapes',
        builder: () => AreaCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Volume Calculator',
        subtitle: '15 3D shapes, excavation & concrete volumes in m³/cft',
        icon: Icons.view_in_ar_rounded,
        badge: '15 Shapes',
        builder: () => VolumeCalculatorScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Concrete & Construction Calculator',
        subtitle: 'Slab, beam, column, footing & IS 456 mix quantities',
        icon: Icons.layers_outlined,
        badge: 'IS 456',
        builder: () => ConcreteConstructionScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Weight & Material Calculator',
        subtitle: 'IS 1786 rebar steel weight, 12m bars & tile boxes',
        icon: Icons.linear_scale_rounded,
        badge: 'IS 1786',
        builder: () => WeightMaterialScreen(persona: persona),
      ),
      _CalcMenuSpec(
        title: 'Indian Civil Unit Converter',
        subtitle: 'Length, Area (cent/ground/acre), Volume (brass/cft) & Mass',
        icon: Icons.swap_horiz_rounded,
        badge: 'Indian Units',
        builder: () => IndianUnitConverterScreen(persona: persona),
      ),
    ];

    return LiteScaffold(
      persona: persona,
      title: 'Civil Calculators',
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.md),
        children: [
          const IrisPageHeader(
            eyebrow: 'Deterministic Pure Math · Zero AI',
            title: 'Civil Engineering Calculators',
            description:
                'Six specialized on-device construction calculators with diagrams, formulas, and Indian civil units.',
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _CalcTileCard(item: items[i]),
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
    required this.icon,
    required this.badge,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final Widget Function() builder;
}
