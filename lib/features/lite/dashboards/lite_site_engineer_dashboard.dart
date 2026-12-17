import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/messaging/iris_messages.dart';
import '../../../core/providers/app_state.dart';
import '../lite_modules.dart';
import '../lite_navigator.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../photos/site_photo_verification_screen.dart';
import '../screens/lite_manual_check_screen.dart';
import 'lite_dashboard_base.dart';

class LiteSiteEngineerDashboard extends StatefulWidget {
  const LiteSiteEngineerDashboard({
    super.key,
    required this.persona,
    @visibleForTesting this.initialOverview,
  });
  final LitePersona persona;
  final Map<String, dynamic>? initialOverview;

  @override
  State<LiteSiteEngineerDashboard> createState() =>
      _LiteSiteEngineerDashboardState();
}

class _LiteSiteEngineerDashboardState
    extends LiteDashboardBaseState<LiteSiteEngineerDashboard> {
  @override
  LitePersona get persona => widget.persona;

  @override
  Map<String, dynamic>? get initialOverview => widget.initialOverview;

  @override
  String get heroTitle => 'Site Operations';

  @override
  String get heroSubtitle =>
      'Mobile-only site checks, live GPS photos, 14-trade headcount, cement & drawings';

  @override
  List<Widget> buildRoleSections(BuildContext context, AppState state) {
    final activeSite = state.sites.isNotEmpty ? state.sites.first : null;
    final siteName = activeSite?.name ?? IrisMessages.noSites;
    final zoneName = activeSite != null && activeSite.projectName.isNotEmpty
        ? activeSite.projectName
        : (state.projects.isNotEmpty
              ? state.projects.first.name
              : IrisMessages.noProjects);
    final pendingActivities = state.activities
        .where((a) => a.status.toLowerCase() != 'completed')
        .length;

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              IrisMessages.roleReady(persona),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Assigned Zone: $zoneName',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            Text(
              'Active Site: $siteName',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ],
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
          const SizedBox(width: 10),
          LiteKpiChip(
            label: 'Pending',
            value: '$pendingActivities',
            color: AppColors.primary,
          ),
        ],
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => ManualCheckScreen(persona: persona),
              ),
            ),
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: const Text('Site Checks'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => SitePhotoVerificationScreen(
                  persona: persona,
                  initialProjectId: activeSite?.projectId,
                  initialSiteId: activeSite?.id,
                ),
              ),
            ),
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Live Site Photos'),
          ),
          OutlinedButton.icon(
            onPressed: () => LiteNavigator.open(
              context,
              persona: persona,
              module: LiteModule.headcount,
            ),
            icon: const Icon(Icons.groups_2_outlined, size: 18),
            label: const Text('Daily Headcount'),
          ),
          OutlinedButton.icon(
            onPressed: () => LiteNavigator.open(
              context,
              persona: persona,
              module: LiteModule.cementRegister,
            ),
            icon: const Icon(Icons.inventory_2_outlined, size: 18),
            label: const Text('Cement Register'),
          ),
        ],
      ),
    ];
  }
}
