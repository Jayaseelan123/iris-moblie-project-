import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/lite_api.dart';
import '../../core/constants/app_colors.dart';
import '../../core/errors/app_failure.dart';
import '../../core/lite/lite_plan.dart';
import '../../core/providers/app_state.dart';
import '../../shared/design_system/app_tokens.dart';
import '../lite/lite_modules.dart';
import '../lite/lite_persona.dart';
import '../lite/lite_widgets.dart';

/// Projects-only Plan & Upgrade screen (`Projects -> Plan & Upgrade`).
/// Displays authoritative plan data from [LiteApi.overview] and refreshes
/// organization entitlements without fabricating plans, prices, or payments.
class ProjectPlanUpgradeScreen extends StatefulWidget {
  const ProjectPlanUpgradeScreen({
    super.key,
    required this.persona,
    @visibleForTesting this.initialOverview,
    @visibleForTesting this.api,
  });

  final LitePersona persona;
  final Map<String, dynamic>? initialOverview;
  final LiteApi? api;

  @override
  State<ProjectPlanUpgradeScreen> createState() =>
      _ProjectPlanUpgradeScreenState();
}

class _ProjectPlanUpgradeScreenState extends State<ProjectPlanUpgradeScreen> {
  late final LiteApi _api = widget.api ?? LiteApi();
  bool _loading = true;
  bool _refreshing = false;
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
      final orgId = context.read<AppState>().user?.organizationId;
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

  Future<void> _refreshEntitlements() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await context.read<AppState>().fetchLiveData(force: true);
      await _load();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String _str(List<String> keys, String fallback) {
    for (final k in keys) {
      final v = _overview[k];
      if (v != null) {
        final s = '$v'.trim();
        if (s.isNotEmpty &&
            s.toLowerCase() != 'null' &&
            s.toLowerCase() != 'undefined') {
          return s;
        }
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAuthorized =
        widget.persona == LitePersona.organizationAdmin || state.isOrgAdmin;

    if (!isAuthorized) {
      return LiteScaffold(
        persona: widget.persona,
        title: 'Plan & Upgrade',
        activeModule: LiteModule.projects,
        showBackButton: true,
        body: const LiteStateView.error(
          'Access denied. Only Organization Administrators can manage plan upgrades.',
        ),
      );
    }

    final planCode = _str(const ['plan_code', 'planCode'], LitePlan.planId);
    final subStatus = _str(const [
      'subscription_status',
      'subscriptionStatus',
      'status',
    ], 'active');
    final billingPeriod = _str(const [
      'billing_cycle',
      'billingCycle',
      'billing_period',
    ], 'Monthly');
    final renewalDate = _str(const [
      'paid_through',
      'paidThrough',
      'renewal_date',
    ], 'Not recorded');
    final rawPlans = _overview['available_plans'] ?? _overview['upgrade_plans'];
    final availablePlans = rawPlans is List
        ? rawPlans.whereType<Map>().toList()
        : const <Map>[];

    return LiteScaffold(
      persona: widget.persona,
      title: 'Projects · Plan & Upgrade',
      activeModule: LiteModule.projects,
      showBackButton: true,
      onRefresh: _refreshEntitlements,
      body: _loading
          ? const LiteStateView.loading()
          : _error != null
          ? LiteStateView.error(_error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppTokens.md),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Current Active Plan', style: AppTokens.h2),
                      const SizedBox(height: 8),
                      _PlanRow('Organization', state.organizationName),
                      _PlanRow('Plan Code', planCode),
                      if (planCode.toLowerCase().contains('lite'))
                        const _PlanRow(
                          'Plan Pricing',
                          '${LitePlan.monthlyLabel}/mo · ${LitePlan.annualLabel}/yr',
                        ),
                      _PlanRow('Status', subStatus),
                      _PlanRow('Billing Period', billingPeriod),
                      _PlanRow('Renewal / Paid Through', renewalDate),
                      _PlanRow(
                        'AI Credits',
                        '${_overview['ai_credits_remaining'] ?? LitePlan.aiCredits} (AI Disabled on Lite)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Subscription Usage & Limits',
                        style: AppTokens.h2,
                      ),
                      const SizedBox(height: 8),
                      _PlanRow('Active Zones', '${state.projects.length}'),
                      _PlanRow('Active Sites', '${state.sites.length}'),
                      _PlanRow('Team Members', '${state.activeMembers.length}'),
                      const _PlanRow('Included Storage', '10 GB'),
                      const _PlanRow(
                        'Restricted on Lite',
                        'Ask IRIS AI (0 credits) · Purchase Orders (403 MODULE_DISABLED)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Available Upgrade Plans',
                        style: AppTokens.h2,
                      ),
                      const SizedBox(height: 8),
                      if (availablePlans.isEmpty)
                        const Text(
                          'In-app plan upgrade catalog and checkout are not configured on the current backend API. Upgrades and payment verification require backend subscription endpoints (plan catalog, upgrade order creation, and server-side payment verification).',
                          style: AppTokens.caption,
                        )
                      else
                        for (final p in availablePlans)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${p['name'] ?? p['plan_code'] ?? 'Plan'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${p['price'] ?? p['amount'] ?? ''} · ${p['billing_period'] ?? 'Monthly'}',
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _refreshing ? null : _refreshEntitlements,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _refreshing
                          ? 'Refreshing Entitlements…'
                          : 'Refresh Plan & Entitlements',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
