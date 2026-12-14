import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/json_values.dart';
import '../../core/providers/app_state.dart';
import '../../navigation/main_navigation_shell.dart';
import '../../shared/components/iris_brand_logo.dart';

/// Switches between the organizations the signed-in user actually belongs to
/// (`organization_members`).
class SelectOrganizationScreen extends StatelessWidget {
  final bool isStandalone;

  const SelectOrganizationScreen({
    super.key,
    this.isStandalone = true,
  });

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final memberships = appState.memberships;
    final activeId = appState.user?.organizationId;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: isStandalone && Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    size: 18, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const IrisBrandLogo(
          size: 32,
          isDarkBackground: false,
          showSubtitle: false,
          isVertical: false,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const Text(
              'Select Organization',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose an organization to continue',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            if (memberships.isEmpty)
              Text(
                appState.membershipError ??
                    'No organization access found for this account.',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
            for (final m in memberships)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: m.organizationId == activeId
                          ? AppColors.primary
                          : AppColors.border,
                      width: m.organizationId == activeId ? 1.6 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.business_rounded,
                        color: AppColors.primary),
                    title: Text(
                      m.organizationName.isEmpty
                          ? 'Organization ${m.organizationId.split('-').first}'
                          : m.organizationName,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(titleCaseStatus(m.roleId)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      final switched = await appState
                          .setActiveOrganization(m.organizationId);
                      if (!switched) return;
                      if (isStandalone && navigator.canPop()) {
                        navigator.pop();
                      } else {
                        navigator.pushReplacement(MaterialPageRoute(
                            builder: (_) => const MainNavigationShell()));
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
