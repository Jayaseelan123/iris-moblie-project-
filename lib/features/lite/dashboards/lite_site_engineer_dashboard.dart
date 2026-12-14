import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/app_state.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_dashboard_base.dart';

class LiteSiteEngineerDashboard extends StatefulWidget {
  const LiteSiteEngineerDashboard({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<LiteSiteEngineerDashboard> createState() =>
      _LiteSiteEngineerDashboardState();
}

class _LiteSiteEngineerDashboardState
    extends LiteDashboardBaseState<LiteSiteEngineerDashboard> {
  @override
  LitePersona get persona => widget.persona;

  @override
  String get heroTitle => 'Site Operations';

  @override
  String get heroSubtitle =>
      'Headcount (14 trades), cement register, daily summary and drawings';

  @override
  List<Widget> buildRoleSections(BuildContext context, AppState state) {
    final siteName =
        state.sites.isNotEmpty ? state.sites.first.name : 'No site assigned';
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Active site: $siteName',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Financial modules and Trade Bills are blocked for Site Engineer.',
          style: TextStyle(
            color: AppColors.danger,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          LiteKpiChip(
            label: 'Trades',
            value: '${LiteHeadcountTrades.requiredCount}',
            color: AppColors.kpiWorkforce,
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Drawings',
            value: metric(const [
              'drawing_count',
              'documents_count',
            ], '${state.documents.length}'),
            color: AppColors.info,
          ),
        ],
      ),
    ];
  }
}
