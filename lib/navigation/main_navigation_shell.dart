import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/providers/app_state.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/operations/operations_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/sites/sites_screen.dart';
import '../shared/components/erp_module_access.dart';
import '../shared/components/main_app_drawer.dart';

/// Master Navigation Shell — bottom tabs for authorised core modules; drawer has all 11.
class MainNavigationShell extends StatefulWidget {
  final int initialIndex;

  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationShell> createState() => MainNavigationShellState();

  static MainNavigationShellState? of(BuildContext context) {
    return context.findAncestorStateOfType<MainNavigationShellState>();
  }
}

class MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  List<_ShellTab> _tabsFor(AppState state) {
    final tabs = <_ShellTab>[
      const _ShellTab(
        module: ErpModule.dashboard,
        label: 'Dashboard',
        icon: Icons.dashboard_rounded,
        screen: DashboardScreen(),
        drawerIndex: 1,
      ),
    ];
    if (ErpModuleAccess.canView(state, ErpModule.operations)) {
      tabs.add(const _ShellTab(
        module: ErpModule.operations,
        label: 'Operations',
        icon: Icons.run_circle_outlined,
        screen: OperationsScreen(),
        drawerIndex: 2,
      ));
    }
    if (ErpModuleAccess.canView(state, ErpModule.projects)) {
      tabs.add(const _ShellTab(
        module: ErpModule.projects,
        label: 'Project',
        icon: Icons.business_center_outlined,
        screen: ProjectsScreen(),
        drawerIndex: 3,
      ));
    }
    if (ErpModuleAccess.canView(state, ErpModule.sites)) {
      tabs.add(const _ShellTab(
        module: ErpModule.sites,
        label: 'Sites',
        icon: Icons.domain_rounded,
        screen: SitesScreen(),
        drawerIndex: 4,
      ));
    }
    if (ErpModuleAccess.canView(state, ErpModule.finance)) {
      tabs.add(const _ShellTab(
        module: ErpModule.finance,
        label: 'Finance',
        icon: Icons.account_balance_wallet_outlined,
        screen: FinanceScreen(),
        drawerIndex: 5,
      ));
    }
    return tabs;
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final tabs = _tabsFor(state);
    final inProgressOpsCount = state.inProgressActivitiesCount;
    if (tabs.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No authorised modules for this role.')),
      );
    }
    if (_currentIndex >= tabs.length) {
      _currentIndex = 0;
    }
    final activeDrawerIndex = tabs[_currentIndex].drawerIndex;

    return Scaffold(
      drawer: MainAppDrawer(
        activeModuleIndex: activeDrawerIndex,
        onTabSelected: (drawerIdx) {
          final i = tabs.indexWhere((t) => t.drawerIndex == drawerIdx);
          if (i >= 0) setState(() => _currentIndex = i);
        },
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          for (var i = 0; i < tabs.length; i++)
            i == _currentIndex
                ? tabs[i].screen
                : PrimaryScrollController.none(child: tabs[i].screen),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border, width: 0.8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < tabs.length; i++)
                  _buildNavItem(
                    i,
                    tabs[i].icon,
                    tabs[i].label,
                    badgeCount: tabs[i].module == ErpModule.operations
                        ? inProgressOpsCount
                        : 0,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    String label, {
    int badgeCount = 0,
  }) {
    final selected = _currentIndex == index;
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _currentIndex = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: color, size: 22),
                  if (badgeCount > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({
    required this.module,
    required this.label,
    required this.icon,
    required this.screen,
    required this.drawerIndex,
  });

  final ErpModule module;
  final String label;
  final IconData icon;
  final Widget screen;
  final int drawerIndex;
}
