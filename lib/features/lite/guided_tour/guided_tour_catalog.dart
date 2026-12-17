import '../lite_modules.dart';
import '../lite_persona.dart';
import 'guided_tour_models.dart';

/// Role-aware guided tour definitions for IRIS Lite.
class GuidedTourCatalog {
  GuidedTourCatalog._();

  static const tourVersion = 1;
  static const fullTourId = 'iris_lite_full_v1';

  static GuidedTourDefinition fullTourFor(
    LitePersona persona, {
    required Set<LiteModule> allowed,
  }) {
    final steps = <GuidedTourStep>[
      ..._dashboardSteps(persona, allowed),
      if (allowed.contains(LiteModule.projects)) ..._projectsSteps(allowed),
      if (allowed.contains(LiteModule.sites)) ..._sitesSteps(allowed),
      if (allowed.contains(LiteModule.team)) ..._teamSteps(allowed),
      if (allowed.contains(LiteModule.dailyLogs) ||
          allowed.contains(LiteModule.dailySummary))
        ..._dailyOpsSteps(allowed),
      if (allowed.contains(LiteModule.drawings)) ..._drawingsSteps(allowed),
      if (allowed.contains(LiteModule.weeklyReports)) ..._reportsSteps(allowed),
      if (allowed.contains(LiteModule.purchaseManagement) ||
          allowed.contains(LiteModule.storageManagement))
        ..._purchaseStorageSteps(allowed),
      if (allowed.contains(LiteModule.tradeBills)) ..._tradeBillsSteps(allowed),
      if (allowed.contains(LiteModule.learning)) ..._learningSteps(allowed),
      if (allowed.contains(LiteModule.calculators)) ..._calculatorsSteps(allowed),
      if (allowed.contains(LiteModule.notifications))
        ..._notificationsSteps(allowed),
      if (allowed.contains(LiteModule.settings)) ..._profileSteps(allowed),
    ];

    return GuidedTourDefinition(
      id: fullTourId,
      title: 'IRIS Guided Tour',
      kind: GuidedTourKind.full,
      version: tourVersion,
      steps: steps,
    );
  }

  static GuidedTourDefinition? moduleTour(
    LiteModule module, {
    required Set<LiteModule> allowed,
  }) {
    if (!allowed.contains(module) &&
        !(module == LiteModule.dailySummary &&
            allowed.contains(LiteModule.dailyLogs)) &&
        !(module == LiteModule.dailyLogs &&
            allowed.contains(LiteModule.dailySummary))) {
      return null;
    }
    final steps = switch (module) {
      LiteModule.overview => _dashboardSteps(LitePersona.organizationAdmin, allowed),
      LiteModule.operations => _dailyOpsSteps(allowed),
      LiteModule.projects => _projectsSteps(allowed),
      LiteModule.sites => _sitesSteps(allowed),
      LiteModule.team => _teamSteps(allowed),
      LiteModule.dailyLogs ||
      LiteModule.dailySummary ||
      LiteModule.headcount ||
      LiteModule.cementRegister ||
      LiteModule.siteChecks =>
        _dailyOpsSteps(allowed),
      LiteModule.drawings => _drawingsSteps(allowed),
      LiteModule.weeklyReports => _reportsSteps(allowed),
      LiteModule.purchaseManagement ||
      LiteModule.storageManagement ||
      LiteModule.purchaseWeeklyReports ||
      LiteModule.purchaseMonthlyReports ||
      LiteModule.storageWeeklyReports ||
      LiteModule.storageMonthlyReports =>
        _purchaseStorageSteps(allowed),
      LiteModule.tradeBills => _tradeBillsSteps(allowed),
      LiteModule.learning => _learningSteps(allowed),
      LiteModule.calculators => _calculatorsSteps(allowed),
      LiteModule.notifications => _notificationsSteps(allowed),
      LiteModule.settings => _profileSteps(allowed),
    };
    if (steps.isEmpty) return null;
    return GuidedTourDefinition(
      id: 'module_${module.name}_v$tourVersion',
      title: '${module.label} Guide',
      kind: GuidedTourKind.module,
      version: tourVersion,
      steps: steps,
    );
  }

  static GuidedTourDefinition? contextual(
    String helpId, {
    required Set<LiteModule> allowed,
  }) {
    switch (helpId) {
      case 'how_create_project':
        if (!allowed.contains(LiteModule.projects)) return null;
        return GuidedTourDefinition(
          id: 'ctx_create_project',
          title: 'How to Create a Project / Zone',
          kind: GuidedTourKind.contextual,
          steps: [
            GuidedTourStep(
              id: 'ctx_p1',
              title: 'Open Zones',
              description:
                  'Open Zones (Projects) from the bottom navigation or the side menu.',
              targetId: allowed.contains(LiteModule.projects)
                  ? 'tab.projects'
                  : 'drawer.projects',
              module: LiteModule.projects,
              selectTabModule: LiteModule.projects,
              section: 'Projects',
            ),
            GuidedTourStep(
              id: 'ctx_p2',
              title: 'Zones overview',
              description:
                  'This screen lists your construction zones/projects. Use search and status filters when available.',
              targetId: 'header.projects',
              module: LiteModule.projects,
              openModule: LiteModule.projects,
              section: 'Projects',
            ),
            GuidedTourStep(
              id: 'ctx_p3',
              title: 'Create / manage',
              description:
                  'Use the create or add controls on this screen (when authorized) to enter zone details, then save and verify the new item appears in the list.',
              targetId: 'header.projects',
              module: LiteModule.projects,
              openModule: LiteModule.projects,
              section: 'Projects',
            ),
          ],
        );
      case 'how_add_site':
        if (!allowed.contains(LiteModule.sites) &&
            !allowed.contains(LiteModule.projects)) {
          return null;
        }
        return GuidedTourDefinition(
          id: 'ctx_add_site',
          title: 'How to Add a Site',
          kind: GuidedTourKind.contextual,
          steps: [
            GuidedTourStep(
              id: 'ctx_s1',
              title: 'Open Sites / Zones',
              description:
                  'Open Sites (or Zones) to manage locations under a project.',
              targetId: allowed.contains(LiteModule.sites)
                  ? (allowed.contains(LiteModule.projects)
                      ? 'tab.projects'
                      : 'drawer.sites')
                  : 'tab.projects',
              module: LiteModule.sites,
              selectTabModule: LiteModule.projects,
              openModule: LiteModule.sites,
              section: 'Sites',
            ),
            GuidedTourStep(
              id: 'ctx_s2',
              title: 'Add site',
              description:
                  'Select a project/zone, then use Add Site when authorized. Enter site details, submit, and confirm it appears in the list.',
              targetId: 'header.sites',
              module: LiteModule.sites,
              openModule: LiteModule.sites,
              section: 'Sites',
            ),
          ],
        );
      case 'how_daily_log':
        if (!allowed.contains(LiteModule.dailyLogs) &&
            !allowed.contains(LiteModule.dailySummary)) {
          return null;
        }
        return GuidedTourDefinition(
          id: 'ctx_daily_log',
          title: 'How to Submit a Daily Log',
          kind: GuidedTourKind.contextual,
          steps: _dailyOpsSteps(allowed),
        );
      case 'how_view_drawings':
        if (!allowed.contains(LiteModule.drawings)) return null;
        return GuidedTourDefinition(
          id: 'ctx_drawings',
          title: 'How to View Drawings',
          kind: GuidedTourKind.contextual,
          steps: _drawingsSteps(allowed),
        );
      default:
        return null;
    }
  }

  static List<GuidedTourStep> _dashboardSteps(
    LitePersona persona,
    Set<LiteModule> allowed,
  ) {
    return [
      GuidedTourStep(
        id: 'dash_1',
        title: 'Home dashboard',
        description:
            'This is your IRIS home for ${persona.title}. It summarises work that matters for your role.',
        targetId: 'home.greeting',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
      GuidedTourStep(
        id: 'dash_2',
        title: 'Summary cards',
        description:
            'Summary cards show quick counts such as sites, activity, or pending items based on your permissions.',
        targetId: 'home.summary',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
      GuidedTourStep(
        id: 'dash_3',
        title: 'Sites & activity',
        description:
            'Recent sites and activity help you jump back into ongoing field work.',
        targetId: 'home.sites',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
      GuidedTourStep(
        id: 'dash_4',
        title: 'Quick actions',
        description:
            'Quick actions open the modules you use most — only authorized shortcuts are shown.',
        targetId: 'home.quickActions',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
      GuidedTourStep(
        id: 'dash_5',
        title: 'Navigation menu',
        description:
            'Open the menu to browse every module available to your role. Restricted modules stay hidden.',
        targetId: 'menu',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
      if (allowed.contains(LiteModule.notifications))
        GuidedTourStep(
          id: 'dash_6',
          title: 'Notifications',
          description:
              'Alerts and updates appear here. Open a notification to jump to related work when supported.',
          targetId: 'home.notifications',
          module: LiteModule.notifications,
          selectTabModule: LiteModule.overview,
          section: 'Dashboard',
        ),
      GuidedTourStep(
        id: 'dash_7',
        title: 'Bottom navigation',
        description:
            'Use the bottom bar to switch between your primary tabs without leaving the app shell.',
        targetId: 'tab.overview',
        module: LiteModule.overview,
        selectTabModule: LiteModule.overview,
        section: 'Dashboard',
      ),
    ];
  }

  static List<GuidedTourStep> _projectsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'proj_1',
          title: 'Open Zones / Projects',
          description:
              'Zones (Projects) is where you manage construction project containers and their status.',
          targetId: 'tab.projects',
          module: LiteModule.projects,
          selectTabModule: LiteModule.projects,
          section: 'Projects',
        ),
        GuidedTourStep(
          id: 'proj_2',
          title: 'Projects overview',
          description:
              'Browse project cards, search by name, and filter by status using the controls on this screen.',
          targetId: 'header.projects',
          module: LiteModule.projects,
          openModule: LiteModule.projects,
          section: 'Projects',
        ),
        GuidedTourStep(
          id: 'proj_3',
          title: 'Create & details',
          description:
              'When authorized, create a new zone, enter required details, open a project to view info, team, and linked sites. Project status reflects actual backend state — the tour never bypasses permissions.',
          targetId: 'header.projects',
          module: LiteModule.projects,
          openModule: LiteModule.projects,
          section: 'Projects',
        ),
      ];

  static List<GuidedTourStep> _sitesSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'site_1',
          title: 'Open Sites',
          description:
              'Sites are physical locations under a project. Open Sites to view and select them.',
          targetId: allowed.contains(LiteModule.projects)
              ? 'drawer.sites'
              : 'tab.overview',
          module: LiteModule.sites,
          openModule: LiteModule.sites,
          openDrawer: allowed.contains(LiteModule.projects),
          section: 'Sites',
        ),
        GuidedTourStep(
          id: 'site_2',
          title: 'Site details & activity',
          description:
              'Select a site to view details, activities, and daily records. Capture photos only when your role is authorized. Location/time metadata follows existing app rules.',
          targetId: 'header.sites',
          module: LiteModule.sites,
          openModule: LiteModule.sites,
          section: 'Sites',
        ),
      ];

  static List<GuidedTourStep> _teamSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'team_1',
          title: 'Open Team',
          description:
              'Team shows members and assigned roles. Invite or add members only when authorized.',
          targetId: 'drawer.team',
          module: LiteModule.team,
          openModule: LiteModule.team,
          openDrawer: true,
          section: 'Team',
        ),
        GuidedTourStep(
          id: 'team_2',
          title: 'Roles & permissions',
          description:
              'Each member’s role controls what they can see and do. Financial actions stay hidden from restricted roles.',
          targetId: 'header.team',
          module: LiteModule.team,
          openModule: LiteModule.team,
          section: 'Team',
        ),
      ];

  static List<GuidedTourStep> _dailyOpsSteps(Set<LiteModule> allowed) {
    final tab = allowed.contains(LiteModule.dailyLogs)
        ? LiteModule.dailyLogs
        : allowed.contains(LiteModule.dailySummary)
            ? LiteModule.dailySummary
            : LiteModule.headcount;
    return [
      GuidedTourStep(
        id: 'daily_1',
        title: 'Open Daily Operations',
        description:
            'Daily Logs / Daily Summary is where you record permitted field activity for a project and site.',
        targetId: 'tab.${tab.name}',
        module: tab,
        selectTabModule: tab,
        section: 'Daily Operations',
      ),
      GuidedTourStep(
        id: 'daily_2',
        title: 'Enter & save records',
        description:
            'Select project and site, enter allowed fields (progress, headcount, materials as permitted), review validations, then save. Only fields available to your role appear.',
        targetId: 'header.${tab.name}',
        module: tab,
        openModule: tab,
        section: 'Daily Operations',
      ),
    ];
  }

  static List<GuidedTourStep> _drawingsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'draw_1',
          title: 'Open Drawings',
          description:
              'Drawings lists project documents. Search and filter by category, then open a drawing to zoom, pan, and page through PDFs.',
          targetId: 'tab.drawings',
          module: LiteModule.drawings,
          selectTabModule: LiteModule.drawings,
          section: 'Drawings',
        ),
        GuidedTourStep(
          id: 'draw_2',
          title: 'Revisions & superseded drawings',
          description:
              'Always check revision status. Superseded drawings must not be used for execution. Upload/download only when authorized.',
          targetId: 'header.drawings',
          module: LiteModule.drawings,
          openModule: LiteModule.drawings,
          section: 'Drawings',
        ),
      ];

  static List<GuidedTourStep> _reportsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'rep_1',
          title: 'Open Weekly Reports',
          description:
              'Select project and reporting period, review sections, enter permitted information, then submit. Acknowledgement status comes from the backend.',
          targetId: 'tab.weeklyReports',
          module: LiteModule.weeklyReports,
          selectTabModule: LiteModule.weeklyReports,
          section: 'Weekly Reports',
        ),
        GuidedTourStep(
          id: 'rep_2',
          title: 'Previous reports',
          description:
              'Open prior reports to review history. Reporting periods follow the existing supported backend workflow.',
          targetId: 'header.weeklyReports',
          module: LiteModule.weeklyReports,
          openModule: LiteModule.weeklyReports,
          section: 'Weekly Reports',
        ),
      ];

  static List<GuidedTourStep> _purchaseStorageSteps(Set<LiteModule> allowed) {
    final steps = <GuidedTourStep>[];
    if (allowed.contains(LiteModule.purchaseManagement)) {
      steps.add(
        GuidedTourStep(
          id: 'pur_1',
          title: 'Purchase',
          description:
              'Purchase shows material purchase information for authorized roles. Lite plan and permission restrictions still apply.',
          targetId: 'drawer.purchaseManagement',
          module: LiteModule.purchaseManagement,
          openModule: LiteModule.purchaseManagement,
          openDrawer: true,
          section: 'Purchase & Storage',
        ),
      );
    }
    if (allowed.contains(LiteModule.storageManagement)) {
      steps.add(
        GuidedTourStep(
          id: 'sto_1',
          title: 'Storage',
          description:
              'Storage shows stock: opening, received, used, and closing quantities from existing records.',
          targetId: 'drawer.storageManagement',
          module: LiteModule.storageManagement,
          openModule: LiteModule.storageManagement,
          openDrawer: true,
          section: 'Purchase & Storage',
        ),
      );
    }
    return steps;
  }

  static List<GuidedTourStep> _tradeBillsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'tb_1',
          title: 'Trade Bills',
          description:
              'Authorized financial roles can view and create bills, attach evidence, submit for approval, and review receipts. Site Engineer and Design Team do not see this when restricted.',
          targetId: 'tab.tradeBills',
          module: LiteModule.tradeBills,
          selectTabModule: LiteModule.tradeBills,
          section: 'Trade Bills',
        ),
        GuidedTourStep(
          id: 'tb_2',
          title: 'Bill workflow',
          description:
              'Enter party/contractor details, bill information, attach evidence, review, and submit. Approval status is server-driven.',
          targetId: 'header.tradeBills',
          module: LiteModule.tradeBills,
          openModule: LiteModule.tradeBills,
          section: 'Trade Bills',
        ),
      ];

  static List<GuidedTourStep> _learningSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'learn_1',
          title: 'Open Learning',
          description:
              'Browse learning categories, including Civil Site Checks with five inspection learning contents.',
          targetId: 'tab.learning',
          module: LiteModule.learning,
          selectTabModule: LiteModule.learning,
          section: 'Learning',
        ),
        GuidedTourStep(
          id: 'learn_2',
          title: 'Civil Site Checks & progress',
          description:
              'Open a content, follow procedures and educational checklists, complete knowledge assessments, and track progress. Completion is educational — not site approval.',
          targetId: 'header.learning',
          module: LiteModule.learning,
          openModule: LiteModule.learning,
          section: 'Learning',
        ),
      ];

  static List<GuidedTourStep> _calculatorsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'calc_1',
          title: 'Civil Calculators',
          description:
              'Select a calculator, enter dimensions and quantities with supported units, calculate, then clear or recalculate using existing calculator logic.',
          targetId: 'drawer.calculators',
          module: LiteModule.calculators,
          openModule: LiteModule.calculators,
          openDrawer: true,
          section: 'Calculators',
        ),
      ];

  static List<GuidedTourStep> _notificationsSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'notif_1',
          title: 'Notifications',
          description:
              'Review notification types, open items, navigate to related screens when supported, and manage read/unread state.',
          targetId: 'tab.notifications',
          module: LiteModule.notifications,
          selectTabModule: LiteModule.notifications,
          section: 'Notifications',
        ),
      ];

  static List<GuidedTourStep> _profileSteps(Set<LiteModule> allowed) => [
        GuidedTourStep(
          id: 'prof_1',
          title: 'Profile & Settings',
          description:
              'View account and organization information, your assigned role, Help & Support, and Replay Guided Tour. Sign out when finished.',
          targetId: 'tab.settings',
          module: LiteModule.settings,
          selectTabModule: LiteModule.settings,
          section: 'Profile',
        ),
        GuidedTourStep(
          id: 'prof_2',
          title: 'Replay anytime',
          description:
              'You can restart this guided tour from Profile → Replay Guided Tour whenever you need a refresher.',
          targetId: 'header.settings',
          module: LiteModule.settings,
          openModule: LiteModule.settings,
          section: 'Profile',
        ),
      ];
}
