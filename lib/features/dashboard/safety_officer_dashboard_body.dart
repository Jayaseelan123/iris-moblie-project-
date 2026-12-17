import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/overview_records.dart';
import '../../core/providers/app_state.dart';
import '../ai_brain/risk_alerts_screen.dart';
import '../sites/sites_screen.dart';
import '../site_update/site_update_screen.dart';

/// Role-specific Safety Officer dashboard body using live issues / inspections APIs.
class SafetyOfficerDashboardBody extends StatelessWidget {
  const SafetyOfficerDashboardBody({
    super.key,
    required this.onOpenSites,
  });

  final VoidCallback onOpenSites;

  bool _isOpen(IssueRecord i) {
    final s = i.status.toLowerCase();
    return s == 'open' || s == 'in_progress' || s == 'blocked' || s == 'pending';
  }

  bool _isSafetyIssue(IssueRecord i) {
    // Backend mapIssueRow may return category "General"; Safety Officers use the
    // authorized site issue queue as their safety / corrective workflow.
    final cat = i.category.toLowerCase();
    if (cat.isEmpty || cat == 'general' || cat == 'quality') return true;
    final title = i.title.toLowerCase();
    final desc = i.description.toLowerCase();
    return cat.contains('safety') ||
        cat.contains('hazard') ||
        cat.contains('incident') ||
        cat.contains('ppe') ||
        cat.contains('near') ||
        cat.contains('injury') ||
        title.contains('safety') ||
        title.contains('hazard') ||
        title.contains('ppe') ||
        title.contains('incident') ||
        desc.contains('safety') ||
        desc.contains('hazard') ||
        desc.contains('ppe');
  }

  bool _isToday(DateTime? d) {
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final issues = state.issues.where(_isSafetyIssue).toList();
    final openSafety = issues.where(_isOpen).toList();
    final critical = openSafety
        .where((i) => i.severity.toLowerCase() == 'critical')
        .toList();
    final highRisk = openSafety
        .where((i) =>
            i.severity.toLowerCase() == 'critical' ||
            i.severity.toLowerCase() == 'high')
        .toList();
    final incidents = openSafety.where((i) {
      final c = i.category.toLowerCase();
      return c.contains('incident') ||
          c.contains('injury') ||
          c.contains('near') ||
          c.contains('property') ||
          c.contains('environmental') ||
          c.contains('equipment');
    }).toList();
    final todayInspections =
        state.inspections.where((i) => _isToday(i.inspectedAt ?? i.createdAt)).toList();
    final toolbox = state.inspections.where((i) {
      final c = i.category.toLowerCase();
      return c.contains('toolbox') || c.contains('safety talk');
    }).toList();
    final overdue = openSafety.where((i) {
      final sev = i.severity.toLowerCase();
      if (sev != 'critical' && sev != 'high') return false;
      final created = i.createdAt;
      if (created == null) return false;
      return DateTime.now().difference(created).inDays >= 7;
    }).toList();

    final orgName = state.organizationName;
    final projectName = state.selectedProject?.name ?? 'Assigned Zone';
    final activeSite = state.sites.isNotEmpty
        ? state.sites.firstWhere(
            (s) =>
                state.selectedProject == null ||
                s.projectId == state.selectedProject!.id,
            orElse: () => state.sites.first,
          )
        : null;
    final siteName = activeSite?.name ?? 'No site assigned';
    final officerName = state.user?.fullName ?? state.user?.email ?? 'Safety Officer';
    final today = DateTime.now();
    final dateLabel =
        '${today.day.toString().padLeft(2, '0')}/${today.month.toString().padLeft(2, '0')}/${today.year}';

    void openSiteConsole() {
      final site = activeSite;
      if (site == null) {
        onOpenSites();
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SiteUpdateScreen(site: site)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Context strip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Workspace: Safety Officer · Org: $orgName',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Zone: $projectName · Site: $siteName',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                'Officer: $officerName · $dateLabel',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // AI guidance
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFED7AA)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'IRIS Guided AI — Safety & Field Risk Intelligence',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF9A3412),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Capture field observations → AI drafts risk notes → Safety Officer reviews and confirms. AI never auto-approves, closes, or resolves incidents, and must not fabricate records.',
                style: TextStyle(fontSize: 11.5, height: 1.4, color: Color(0xFF9A3412)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Priorities
        _sectionCard(
          title: 'Safety Priorities — What Needs Attention Next',
          child: critical.isEmpty && incidents.isEmpty && overdue.isEmpty
              ? const Text(
                  'All urgent safety workflow queues are clear.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF047857),
                  ),
                )
              : Column(
                  children: [
                    ...critical.take(4).map(
                          (i) => _priorityRow(
                            'Critical',
                            i.title,
                            const Color(0xFF991B1B),
                            const Color(0xFFFEF2F2),
                          ),
                        ),
                    ...incidents
                        .where((i) => i.severity.toLowerCase() != 'critical')
                        .take(3)
                        .map(
                          (i) => _priorityRow(
                            'Incident',
                            i.title,
                            const Color(0xFFC2410C),
                            const Color(0xFFFFF7ED),
                          ),
                        ),
                    ...overdue.take(3).map(
                          (i) => _priorityRow(
                            'Overdue',
                            i.title,
                            const Color(0xFFB45309),
                            const Color(0xFFFFFBEB),
                          ),
                        ),
                  ],
                ),
        ),
        const SizedBox(height: 14),

        // Stats
        Row(
          children: [
            _kpi(
              'Today Inspections',
              state.display(DataSource.inspections, todayInspections.length),
              openSiteConsole,
            ),
            const SizedBox(width: 10),
            _kpi(
              'Open Safety Issues',
              state.display(DataSource.issues, openSafety.length),
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiskAlertsScreen()),
              ),
              alert: openSafety.isNotEmpty,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _kpi(
              'Critical Risks',
              state.display(DataSource.issues, critical.length),
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiskAlertsScreen()),
              ),
              alert: critical.isNotEmpty,
            ),
            const SizedBox(width: 10),
            _kpi(
              'Open Incidents',
              state.display(DataSource.issues, incidents.length),
              openSiteConsole,
              alert: incidents.isNotEmpty,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _kpi(
              'Corrective Pending',
              state.display(DataSource.issues, openSafety.length),
              openSiteConsole,
            ),
            const SizedBox(width: 10),
            _kpi(
              'Toolbox Talks',
              state.display(DataSource.inspections, toolbox.length),
              openSiteConsole,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick actions
        _sectionCard(
          title: 'Safety Officer Quick Actions',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionChip('Safety Console', Icons.health_and_safety_outlined, openSiteConsole),
              _actionChip('Report Hazard / Incident', Icons.report_gmailerrorred_outlined, openSiteConsole),
              _actionChip('Record Inspection', Icons.checklist_rtl_outlined, openSiteConsole),
              _actionChip('PPE Observation', Icons.visibility_outlined, openSiteConsole),
              _actionChip('Toolbox Talk', Icons.groups_outlined, openSiteConsole),
              _actionChip('My Sites', Icons.domain_rounded, onOpenSites),
              _actionChip(
                'Safety Alerts',
                Icons.warning_amber_rounded,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RiskAlertsScreen()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // High risk list
        _sectionCard(
          title: 'Open Critical Hazards & Incident Alerts',
          child: highRisk.isEmpty
              ? const Text(
                  'No open critical or high-severity safety records.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                )
              : Column(
                  children: highRisk
                      .take(6)
                      .map(
                        (i) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            i.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: i.severity.toLowerCase() == 'critical'
                                  ? const Color(0xFF991B1B)
                                  : const Color(0xFFC2410C),
                            ),
                          ),
                          subtitle: Text(
                            '${i.category.isEmpty ? 'Safety' : i.category} · ${i.severity} · ${i.status}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 14),

        // Today's inspections / recent activity
        _sectionCard(
          title: "Today's Safety Inspections",
          child: todayInspections.isEmpty
              ? const Text(
                  'No safety inspections recorded today.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                )
              : Column(
                  children: todayInspections
                      .take(6)
                      .map(
                        (i) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            i.category,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${i.result}${i.observations.isNotEmpty ? ' · ${i.observations}' : ''}',
                            style: const TextStyle(fontSize: 11),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 14),

        _sectionCard(
          title: 'Site Conditions',
          child: const Text(
            'Weather data unavailable — manual field assessment required.\n'
            'Assess work-at-height, excavation, equipment, electrical, fire, housekeeping, and access conditions on site before work proceeds.',
            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SitesScreen()),
          ),
          child: const Text(
            'Open assigned sites →',
            style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF075B43)),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _priorityRow(String tag, String title, Color fg, Color bg) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              tag,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpi(String label, String value, VoidCallback onTap, {bool alert = false}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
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
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: alert ? const Color(0xFFDC2626) : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionChip(String label, IconData icon, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: const Color(0xFF075B43)),
      label: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
      onPressed: onTap,
      backgroundColor: const Color(0xFFF8FAFC),
      side: const BorderSide(color: Color(0xFFCBD5E1)),
    );
  }
}
