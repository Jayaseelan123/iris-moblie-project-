import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/app_state.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_dashboard_base.dart';

class LiteProjectManagerDashboard extends StatefulWidget {
  const LiteProjectManagerDashboard({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<LiteProjectManagerDashboard> createState() =>
      _LiteProjectManagerDashboardState();
}

class _LiteProjectManagerDashboardState
    extends LiteDashboardBaseState<LiteProjectManagerDashboard> {
  @override
  LitePersona get persona => widget.persona;

  @override
  String get heroTitle => 'Zone Operations';

  @override
  String get heroSubtitle =>
      'zones, sites, team, daily logs, weekly reports and authorized bills';

  @override
  List<Widget> buildRoleSections(BuildContext context, AppState state) {
    return [
      Row(
        children: [
          LiteKpiChip(
            label: 'Zones',
            value: metric(const ['project_count', 'projects_count'],
                '${state.projects.length}'),
            color: AppColors.kpiProgress,
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Sites',
            value: metric(
                const ['site_count', 'sites_count'], '${state.sites.length}'),
            color: AppColors.kpiActual,
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          LiteKpiChip(
            label: 'Team',
            value: metric(const ['member_count', 'members_count'],
                '${state.employees.length}'),
            color: AppColors.kpiWorkforce,
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Weekly reports',
            value: metric(const [
              'weekly_reports_count',
              'reports_count',
            ]),
            color: AppColors.info,
          ),
        ],
      ),
    ];
  }
}
