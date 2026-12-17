import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/rbac_permissions.dart';
import '../../core/constants/app_colors.dart';
import '../../core/lite/lite_plan.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/app_state.dart';
import '../../shared/components/sign_out_dialog.dart';
import '../legal/legal_document_screen.dart';
import '../lite/guided_tour/guided_tour_scope.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          IrisHeaderStrings.t(state.languageCode, 'profile'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // User Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          user?.fullName
                                  .split(' ')
                                  .map((n) => n.isNotEmpty ? n[0] : '')
                                  .take(2)
                                  .join() ??
                              '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.fullName ?? 'Not signed in',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${state.currentRole.displayName} • ${state.organizationName}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user?.email ?? '',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Profile Options Menu
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Account Details',
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'Account Details',
                      rows: [
                        MapEntry(
                          'Full Name',
                          user?.fullName ?? 'Not signed in',
                        ),
                        MapEntry('Email', user?.email ?? ''),
                        MapEntry('Role', state.currentRole.displayName),
                        MapEntry('Organization', state.organizationName),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.business_outlined,
                    title: 'Company Information',
                    subtitle: state.organizationName,
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'Company Information',
                      rows: [
                        MapEntry('Organization', state.organizationName),
                        MapEntry(
                          'Database Status',
                          state.isDatabaseConnected
                              ? 'Connected (${state.databaseHealthStatus})'
                              : 'Offline',
                        ),
                        MapEntry(
                          'Zones',
                          state.display(
                            DataSource.projects,
                            state.totalProjectsCount,
                          ),
                        ),
                        MapEntry(
                          'Tracked Sites',
                          state.display(
                            DataSource.sites,
                            state.trackedSitesCount,
                          ),
                        ),
                        MapEntry(
                          'Team Members',
                          state.display(
                            DataSource.members,
                            state.teamMembersCount,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.security_rounded,
                    title: 'Role & Permissions',
                    subtitle: state.currentRole.displayName,
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'Role & Permissions',
                      rows: [
                        MapEntry(
                          'Assigned Role',
                          state.currentRole.displayName,
                        ),
                        MapEntry(
                          'Finance Access',
                          state.hasAnyPermission(const [
                                AppPermission.financeBudgetView,
                                AppPermission.financeInvoiceCreate,
                                AppPermission.financeInvoiceReview,
                                AppPermission.financeInvoiceApprove,
                              ])
                              ? 'Authorized'
                              : 'Restricted',
                        ),
                        const MapEntry(
                          'Data access',
                          'Enforced by the database',
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.language_rounded,
                    title: IrisHeaderStrings.t(state.languageCode, 'language'),
                    subtitle: IrisHeaderStrings.t(
                      state.languageCode,
                      'language_name',
                    ),
                    onTap: () => _showLanguageSelectorSheet(context, state),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notification Settings',
                    onTap: () => _showNotificationSettingsSheet(context),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    onTap: () => _showInfoSheet(
                      context,
                      title: 'Help & Support',
                      rows: const [
                        MapEntry('Support Email', 'info@infrys.com'),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.tour_outlined,
                    title: 'Replay Guided Tour',
                    subtitle: 'Interactive step-by-step app walkthrough',
                    onTap: () {
                      final tour = GuidedTourScope.maybeOf(context);
                      if (tour == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Guided tour is available in the IRIS Lite workspace.',
                            ),
                          ),
                        );
                        return;
                      }
                      tour.replayFullTour();
                    },
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: 'About IRIS AI',
                    subtitle: 'v1.0.0 (Production Stable)',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'IRIS AI',
                      applicationVersion: 'v1.0.0',
                      applicationLegalese: 'Construction & Site Intelligence',
                    ),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.description_outlined,
                    title: 'Terms & Conditions',
                    subtitle: 'Website terms',
                    onTap: () => _openLegalUrl(context, LitePlan.termsUrl),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy Policy',
                    subtitle: 'Website privacy policy',
                    onTap: () =>
                        _openLegalUrl(context, LitePlan.privacyPolicyUrl),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.person_off_outlined,
                    title: 'Delete Account',
                    subtitle: 'Opens the official delete-account page',
                    onTap: () =>
                        _openLegalUrl(context, LitePlan.deleteAccountUrl),
                  ),
                  const Divider(height: 1, indent: 50),
                  _buildMenuItem(
                    icon: Icons.article_outlined,
                    title: 'In-app legal copies',
                    subtitle: 'Offline readable terms & privacy',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const TermsConditionsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Logout Button
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () => confirmAndSignOut(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelectorSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                IrisHeaderStrings.t(state.languageCode, 'select_language'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.check_circle_outline_rounded),
                title: const Text(
                  'English (Default)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: state.languageCode == 'en'
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () async {
                  await state.setLanguage('en');
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: const Text(
                  'தமிழ் (Tamil)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: state.languageCode == 'ta'
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () async {
                  await state.setLanguage('ta');
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openLegalUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to open $url')));
    }
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              )
            : null,
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: AppColors.textSecondary,
        ),
        onTap: onTap,
      ),
    );
  }

  void _showInfoSheet(
    BuildContext context, {
    required String title,
    required List<MapEntry<String, String>> rows,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            ...rows.map(
              (entry) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        entry.value,
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationSettingsSheet(BuildContext context) {
    bool approvalAlerts = true;
    bool riskAlerts = true;
    bool dailyReportReminders = true;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Notification Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Approval Inbox Alerts',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                value: approvalAlerts,
                onChanged: (v) => setModalState(() => approvalAlerts = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Site Risk & Delay Alerts',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                value: riskAlerts,
                onChanged: (v) => setModalState(() => riskAlerts = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Daily Site Report Reminders',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                value: dailyReportReminders,
                onChanged: (v) => setModalState(() => dailyReportReminders = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Not saved: notification preferences are not stored by this app yet.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Save Preferences'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
