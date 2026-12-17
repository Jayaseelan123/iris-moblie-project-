import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/lite_api.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/lite/lite_plan.dart';
import '../../../core/providers/app_state.dart';
import '../../../shared/design_system/app_tokens.dart';
import '../design_system/iris_lite_ui.dart';
import '../guided_tour/guided_tour_scope.dart';
import '../lite_modules.dart';
import '../lite_persona.dart';
import '../lite_widgets.dart';
import '../../profile/profile_screen.dart';

class LitePlanBillingScreen extends StatefulWidget {
  const LitePlanBillingScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialOverview,
    @visibleForTesting this.api,
  });

  final LitePersona persona;
  final Map<String, dynamic>? initialOverview;
  final LiteApi? api;

  static const String billingPortalUrl =
      'https://hire-iris-ai.vercel.app/billing';
  static const double includedStorageGb = 10.0;
  static const double includedStorageMb = includedStorageGb * 1024.0;

  @override
  State<LitePlanBillingScreen> createState() => _LitePlanBillingScreenState();
}

class _LitePlanBillingScreenState extends State<LitePlanBillingScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _overview = const {};

  @override
  void initState() {
    super.initState();
    if (widget.initialOverview != null) {
      _overview = Map<String, dynamic>.from(widget.initialOverview!);
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = context.read<AppState>();
      final orgId = state.user?.organizationId;
      final data = await _api.overview(organizationId: orgId);
      if (!mounted) return;
      setState(() {
        _overview = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppFailure.fromAny(e).userMessage;
      });
    }
  }

  String? _str(List<String> keys) {
    for (final k in keys) {
      final v = _overview[k];
      if (v != null) {
        final s = '$v'.trim();
        if (s.isNotEmpty &&
            s.toLowerCase() != 'null' &&
            s.toLowerCase() != 'undefined' &&
            s.toLowerCase() != 'not set') {
          return s;
        }
      }
    }
    return null;
  }

  int? _intVal(List<String> keys) {
    for (final k in keys) {
      final v = _overview[k];
      if (v is num) return v.toInt();
      if (v != null) {
        final parsed = int.tryParse('$v'.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  num? _numVal(List<String> keys) {
    for (final k in keys) {
      final v = _overview[k];
      if (v is num) return v;
      if (v != null) {
        final parsed = num.tryParse('$v'.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  String _formatLimitLabel(dynamic rawLimit) {
    if (rawLimit == null) return 'Unlimited';
    final text = '$rawLimit'.trim().toLowerCase();
    if (text.isEmpty ||
        text == 'null' ||
        text == 'undefined' ||
        text == 'unlimited') {
      return 'Unlimited';
    }
    final numVal = num.tryParse(text);
    if (numVal == null || numVal <= 0) return 'Unlimited';
    return '$numVal';
  }

  Future<void> _openBillingPortal() async {
    final uri = Uri.parse(LitePlanBillingScreen.billingPortalUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open UPI Invoices & Renewal portal.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.persona != LitePersona.organizationAdmin) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'IRIS Lite Plan & Billing',
        activeModule: LiteModule.settings,
        body: const LiteStateView.error(
          'Access denied. Plan & Billing is restricted to Organization Admin.',
        ),
      );
    }

    final state = context.watch<AppState>();
    final orgId = state.user?.organizationId;
    final activeMembership = state.memberships
        .where((m) => m.organizationId == orgId)
        .firstOrNull;
    final orgName = state.organizationName.trim().isNotEmpty
        ? state.organizationName.trim()
        : (activeMembership?.organizationName.trim().isNotEmpty == true
              ? activeMembership!.organizationName.trim()
              : 'Organization');

    final planCode =
        _str(const ['planCode', 'plan_code']) ??
        (activeMembership?.planCode.trim().isNotEmpty == true
            ? activeMembership!.planCode.trim()
            : LitePlan.planId);
    final subStatus =
        _str(const [
          'subscriptionStatus',
          'subscription_status',
          'planStatus',
          'plan_status',
        ]) ??
        (activeMembership?.isUsable == true
            ? 'Active Non-AI Plan'
            : 'Status unavailable');
    final billingCycle =
        _str(const [
          'billingCycle',
          'billing_cycle',
          'billingPeriod',
          'billing_period',
        ]) ??
        'Monthly / Annual options';
    final paidThrough = _str(const [
      'paidThrough',
      'paid_through',
      'paidUntil',
      'paid_until',
      'nextRenewalDate',
      'next_renewal_date',
    ]);
    final paymentMethod = _str(const [
      'paymentMethod',
      'payment_method',
      'paymentProvider',
      'payment_provider',
    ]);

    final ProjectsUsed =
        _intVal(const [
          'projectsUsed',
          'projects_used',
          'ProjectsUsed',
          'Projects_used',
          'activeProjects',
          'active_projects',
          'projectCount',
          'ProjectCount',
        ]) ??
        state.projects.length;
    final sitesUsed =
        _intVal(const [
          'sitesUsed',
          'sites_used',
          'activeSites',
          'active_sites',
          'siteCount',
        ]) ??
        state.sites.length;
    final activeUsers =
        _intVal(const [
          'activeUsers',
          'active_users',
          'activeMembers',
          'active_members',
          'memberCount',
        ]) ??
        state.activeMembers.length;

    final ProjectsLimit = _formatLimitLabel(
      _overview['projectsLimit'] ??
          _overview['projects_limit'] ??
          _overview['ProjectsLimit'] ??
          _overview['Projects_limit'],
    );
    final sitesLimit = _formatLimitLabel(
      _overview['sitesLimit'] ?? _overview['sites_limit'],
    );
    final usersLimit = _formatLimitLabel(
      _overview['usersLimit'] ?? _overview['users_limit'],
    );

    final storageBytes = _numVal(const [
      'storageUsedBytes',
      'storage_used_bytes',
      'storageBytes',
      'storage_bytes',
    ]);
    final storageMbRaw = _numVal(const [
      'storageUsedMb',
      'storage_used_mb',
      'storageMb',
      'storage_mb',
    ]);
    final double? usedMb = storageMbRaw != null
        ? storageMbRaw.toDouble()
        : (storageBytes != null
              ? storageBytes.toDouble() / (1024 * 1024)
              : null);
    final double? storagePct = usedMb != null
        ? ((usedMb / LitePlanBillingScreen.includedStorageMb) * 100).clamp(
            0.0,
            100.0,
          )
        : null;

    final aiDisabled = LitePlan.isAiDisabledOnPlan(
      planCode: planCode,
      aiCreditsRemaining:
          _intVal(const ['aiCredits', 'ai_credits']) ?? LitePlan.aiCredits,
      aiFeaturesEnabled: _overview['aiFeaturesEnabled'] is bool
          ? _overview['aiFeaturesEnabled'] as bool
          : LitePlan.aiEnabled,
    );

    return LiteScaffold(
      persona: widget.persona,
      title: 'IRIS Lite Plan & Billing',
      activeModule: LiteModule.settings,
      onRefresh: _load,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null && _overview.isEmpty
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                IrisPageHeader(
                  eyebrow: 'Organization Admin · Non-AI Construction ERP',
                  title: 'IRIS Lite Plan & Billing',
                  description:
                      'Subscription, resource usage, storage allowance, and billing portal for $orgName.',
                ),
                const SizedBox(height: 12),
                IrisModuleCard(
                  onTap: () {
                    final tour = GuidedTourScope.maybeOf(context);
                    if (tour != null) {
                      tour.replayFullTour();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Guided tour is not available right now.',
                          ),
                        ),
                      );
                    }
                  },
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.tour_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      'Replay Guided Tour',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Interactive walkthrough of IRIS Lite modules',
                    ),
                    trailing: Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 8),
                IrisModuleCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProfileScreen(),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.person_outline,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      'Account Profile',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('Account, role, help & sign out'),
                    trailing: Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 16),

                // Subscription & Pricing Card
                IrisModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'IRIS Lite (Non-AI)',
                              style: AppTokens.h2,
                            ),
                          ),
                          IrisStatusBadge(
                            label: subStatus,
                            tone: IrisStatusBadge.toneForStatus(subStatus),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: const [
                          _PricePill(label: '${LitePlan.monthlyLabel}/month'),
                          _PricePill(label: '${LitePlan.annualLabel}/year'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _BillingLine(label: 'Plan Code', value: planCode),
                      _BillingLine(
                        label: 'Billing Period',
                        value: billingCycle,
                      ),
                      _BillingLine(
                        label: 'Payment Method',
                        value: paymentMethod ?? 'Payment method not recorded',
                      ),
                      _BillingLine(
                        label: 'Paid Through',
                        value: paidThrough ?? 'Renewal date unavailable',
                      ),
                      _BillingLine(
                        label: 'AI Credits',
                        value: aiDisabled
                            ? '${LitePlan.aiCredits} (AI Disabled on Lite)'
                            : '${LitePlan.aiCredits}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Usage Summary
                const IrisSectionHeader(title: 'Usage Summary'),
                const SizedBox(height: 8),
                IrisStatRow(
                  children: [
                    IrisStatCard(
                      label: 'Zones Used',
                      value: '$ProjectsUsed',
                      icon: Icons.business_center_outlined,
                      background: AppColors.kpiProgressBg,
                      foreground: AppColors.kpiProgress,
                    ),
                    IrisStatCard(
                      label: 'Sites Used',
                      value: '$sitesUsed',
                      icon: Icons.location_on_outlined,
                      background: AppColors.kpiActualBg,
                      foreground: AppColors.kpiActual,
                    ),
                    IrisStatCard(
                      label: 'Active Users',
                      value: '$activeUsers',
                      icon: Icons.groups_outlined,
                      background: AppColors.kpiWorkforceBg,
                      foreground: AppColors.kpiWorkforce,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Limits · Zones: $ProjectsLimit · Sites: $sitesLimit · Users: $usersLimit',
                  style: AppTokens.caption,
                ),
                const SizedBox(height: 14),

                // File Storage Usage
                IrisModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('File Storage', style: AppTokens.h2),
                      const SizedBox(height: 8),
                      if (usedMb == null || storagePct == null)
                        const Text(
                          'Storage usage unavailable from current API · 10 GB included',
                          style: AppTokens.caption,
                        )
                      else ...[
                        Text(
                          '${usedMb.toStringAsFixed(1)} MB used',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${storagePct.toStringAsFixed(0)}% of 10 GB included',
                          style: AppTokens.caption,
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: storagePct / 100.0,
                          backgroundColor: AppColors.surfaceElevated,
                          color: AppColors.primary,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Included Features
                const IrisModuleCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Included Features', style: AppTokens.h2),
                      SizedBox(height: 8),
                      _FeatureItem('Unlimited Zones & Sites'),
                      _FeatureItem('Drawing Revisions & Superseded Vault'),
                      _FeatureItem('Live-Camera Daily Logs'),
                      _FeatureItem('14-Trade Headcounts'),
                      _FeatureItem('Cement Register'),
                      _FeatureItem('Weekly Reports'),
                      _FeatureItem('Trade Bills'),
                      _FeatureItem('Civil Calculators'),
                      _FeatureItem('Learning Library'),
                      _FeatureItem('Unlimited Users'),
                      _FeatureItem('10 GB File Storage'),
                      _FeatureItem('Zero AI Credits (Non-AI Plan)'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // UPI Invoices & Renewal Action
                IrisPrimaryButton(
                  label: 'UPI Invoices & Renewal',
                  icon: Icons.open_in_new_rounded,
                  expanded: true,
                  onPressed: _openBillingPortal,
                ),
                const SizedBox(height: 10),
                IrisSecondaryButton(
                  label: 'Refresh Entitlements & Plan Status',
                  icon: Icons.refresh_rounded,
                  expanded: true,
                  onPressed: _loading
                      ? null
                      : () async {
                          await context.read<AppState>().fetchLiveData(
                            force: true,
                          );
                          if (mounted) await _load();
                        },
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _BillingLine extends StatelessWidget {
  const _BillingLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: AppTokens.caption)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 16,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
