import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/app_state.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_dashboard_base.dart';

class LiteDesignDashboard extends StatefulWidget {
  const LiteDesignDashboard({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<LiteDesignDashboard> createState() => _LiteDesignDashboardState();
}

class _LiteDesignDashboardState
    extends LiteDashboardBaseState<LiteDesignDashboard> {
  @override
  LitePersona get persona => widget.persona;

  @override
  String get heroTitle => 'Design Workspace';

  @override
  String get heroSubtitle =>
      'Assigned zones, drawings and revision control — no financial data';

  @override
  List<Widget> buildRoleSections(BuildContext context, AppState state) {
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.infoBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Trade Bills and financial totals are hidden for Design Team.',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          LiteKpiChip(
            label: 'Zones',
            value: metric(const ['project_count', 'Projects_count'],
                '${state.projects.length}'),
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Drawings',
            value: metric(const [
              'drawing_count',
              'documents_count',
              'drawings',
            ], '${state.documents.length}'),
            color: AppColors.info,
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          LiteKpiChip(
            label: 'Sites',
            value: metric(
                const ['site_count', 'sites_count'], '${state.sites.length}'),
            color: AppColors.kpiActual,
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Revisions',
            value: metric(const ['revision_count', 'pending_revisions']),
            color: AppColors.warning,
          ),
        ],
      ),
    ];
  }
}
