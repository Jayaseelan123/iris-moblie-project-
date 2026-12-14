import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/app_state.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import 'lite_dashboard_base.dart';

class LiteAccountsDashboard extends StatefulWidget {
  const LiteAccountsDashboard({super.key, required this.persona});
  final LitePersona persona;

  @override
  State<LiteAccountsDashboard> createState() => _LiteAccountsDashboardState();
}

class _LiteAccountsDashboardState
    extends LiteDashboardBaseState<LiteAccountsDashboard> {
  @override
  LitePersona get persona => widget.persona;

  @override
  String get heroTitle => 'Accounts Console';

  @override
  String get heroSubtitle =>
      'Authorized trade bills, weekly reports and Zone finance status';

  @override
  List<Widget> buildRoleSections(BuildContext context, AppState state) {
    return [
      Row(
        children: [
          LiteKpiChip(
            label: 'Pending bills',
            value: metric(const [
              'pending_trade_bills',
              'trade_bills_pending',
              'pending_bills',
            ]),
            color: AppColors.amberDark,
          ),
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Approved',
            value: metric(const [
              'approved_trade_bills',
              'trade_bills_approved',
            ]),
            color: AppColors.success,
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          LiteKpiChip(
            label: 'Zones',
            value: metric(const ['project_count', 'Projects_count'],
                '${state.projects.length}'),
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
