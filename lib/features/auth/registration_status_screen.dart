import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/iris_brand_logo.dart';

/// Lifecycle stage after organisation registration / payment.
enum RegistrationStatusMode {
  /// Fee verified; org not yet provisioned until email verify + first sign-in.
  paymentVerified,

  /// Org exists as pending_approval; Super Admin must approve (24h target).
  pendingApproval,

  /// Org rejected by Super Admin.
  rejected,
}

/// Tracks registration → payment → admin approval → dashboard access.
class RegistrationStatusScreen extends StatefulWidget {
  const RegistrationStatusScreen({
    super.key,
    required this.mode,
    this.organizationName,
    this.email,
    this.paymentReference,
    this.transactionReference,
    this.paidAtIso,
    this.rejectionReason,
    this.registrationReference,
  });

  final RegistrationStatusMode mode;
  final String? organizationName;
  final String? email;
  final String? paymentReference;
  final String? transactionReference;
  final String? paidAtIso;
  final String? rejectionReason;
  final String? registrationReference;

  @override
  State<RegistrationStatusScreen> createState() =>
      _RegistrationStatusScreenState();
}

class _RegistrationStatusScreenState extends State<RegistrationStatusScreen> {
  bool _checking = false;
  String? _refreshMessage;

  DateTime? get _reviewStartedAt {
    final raw = widget.paidAtIso;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  Duration? get _remainingReview {
    final start = _reviewStartedAt;
    if (start == null) return null;
    final deadline = start.add(const Duration(hours: 24));
    return deadline.difference(DateTime.now().toUtc());
  }

  bool get _isOverdue {
    final rem = _remainingReview;
    return rem != null && rem.isNegative;
  }

  Future<void> _checkAgain() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _refreshMessage = null;
    });
    try {
      final api = ApiService();
      if (!api.isAuthenticated) {
        if (!mounted) return;
        context.go(AppRoutes.login);
        return;
      }
      final lookup = await api.refreshMemberships();
      if (!mounted) return;
      if (lookup.memberships.isNotEmpty && lookup.isResolved) {
        context.go(AppRoutes.dashboard);
        return;
      }
      if (lookup.code == 'ORGANIZATION_REJECTED') {
        setState(() {
          _refreshMessage = lookup.error ??
              'Your organisation registration was not approved.';
        });
        return;
      }
      setState(() {
        _refreshMessage = lookup.code == 'ORGANIZATION_PENDING_APPROVAL'
            ? 'Still waiting for IRIS Super Admin approval.'
            : (lookup.error ?? 'Approval status unchanged.');
      });
    } catch (_) {
      if (mounted) {
        setState(() => _refreshMessage = 'Could not refresh status. Try again.');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await context.read<AppState>().logout();
    } catch (_) {
      await ApiService().logout();
    }
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final rejected = widget.mode == RegistrationStatusMode.rejected;
    final paymentOnly =
        widget.mode == RegistrationStatusMode.paymentVerified;
    final orgName = (widget.organizationName ?? '').trim();
    final title = rejected
        ? 'Registration not approved'
        : paymentOnly
            ? 'Payment verified — next steps'
            : 'Waiting for Super Admin approval';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: IrisBrandLogo(size: 56, showSubtitle: false),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: rejected
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        rejected
                            ? 'Rejected'
                            : paymentOnly
                                ? 'Payment verified'
                                : (_isOverdue
                                    ? 'Review overdue — still pending'
                                    : 'Pending approval'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: rejected
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rejected
                              ? 'Your organisation registration was not approved by the IRIS team.'
                              : paymentOnly
                                  ? 'Your organisation registration and payment have been received successfully. Verify your email (if required), then sign in. After sign-in, your application waits for IRIS Super Admin approval within 24 hours.'
                                  : 'Your organisation registration and payment have been received successfully. Your application is now waiting for IRIS Super Admin approval. Our team will review your registration within 24 hours.',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: Color(0xFF334155),
                          ),
                        ),
                        if (rejected &&
                            (widget.rejectionReason ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Rejection reason',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.rejectionReason!.trim(),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFFB91C1C),
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (orgName.isNotEmpty)
                          _metaRow('Organisation', orgName),
                        if ((widget.email ?? '').isNotEmpty)
                          _metaRow('Admin email', widget.email!),
                        if ((widget.registrationReference ?? '').isNotEmpty)
                          _metaRow(
                            'Registration reference',
                            widget.registrationReference!,
                          ),
                        if ((widget.paymentReference ?? '').isNotEmpty)
                          _metaRow(
                            'Payment reference',
                            widget.paymentReference!,
                          ),
                        if ((widget.transactionReference ?? '').isNotEmpty)
                          _metaRow(
                            'Transaction',
                            widget.transactionReference!,
                          ),
                        _metaRow(
                          'Payment status',
                          rejected ||
                                  widget.mode ==
                                      RegistrationStatusMode.pendingApproval ||
                                  paymentOnly
                              ? 'Verified'
                              : '—',
                        ),
                        _metaRow(
                          'Approval status',
                          rejected
                              ? 'Rejected'
                              : paymentOnly
                                  ? 'Queued after first sign-in'
                                  : 'Pending',
                        ),
                        if (widget.paidAtIso != null &&
                            widget.paidAtIso!.isNotEmpty)
                          _metaRow(
                            'Submission / paid at',
                            _formatIso(widget.paidAtIso!),
                          ),
                        if (!rejected && !paymentOnly) ...[
                          _metaRow(
                            'Expected review',
                            'Within 24 hours',
                          ),
                          if (_remainingReview != null)
                            _metaRow(
                              _isOverdue
                                  ? 'Review deadline'
                                  : 'Time remaining',
                              _isOverdue
                                  ? 'Exceeded 24h — still pending (not auto-approved)'
                                  : _formatDuration(_remainingReview!),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _Timeline(
                    mode: widget.mode,
                    overdue: _isOverdue,
                  ),
                  if (_refreshMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _refreshMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (!rejected &&
                      widget.mode ==
                          RegistrationStatusMode.pendingApproval) ...[
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _checking ? null : _checkAgain,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _checking
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.2,
                                ),
                              )
                            : const Text(
                                'Check approval status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (paymentOnly) ...[
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => context.go(AppRoutes.login),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF075B43),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Continue to sign in',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _signOut,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F172A),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        paymentOnly ? 'Back to sign in' : 'Sign out',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Dashboard access is enabled only after Super Admin approval. Subscription entitlements activate on approval.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatIso(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final local = dt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  static String _formatDuration(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    if (hours <= 0) return '$mins min';
    return '${hours}h ${mins}m';
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.mode, required this.overdue});

  final RegistrationStatusMode mode;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final steps = <(String, String)>[
      ('Organisation details submitted', 'done'),
      ('Payment completed', 'done'),
      (
        'Payment verified',
        mode == RegistrationStatusMode.paymentVerified ? 'current' : 'done',
      ),
      (
        mode == RegistrationStatusMode.rejected
            ? 'Admin review — rejected'
            : overdue
                ? 'Admin review pending (overdue)'
                : 'Admin review pending',
        mode == RegistrationStatusMode.pendingApproval ||
                mode == RegistrationStatusMode.rejected
            ? (mode == RegistrationStatusMode.rejected ? 'rejected' : 'current')
            : 'pending',
      ),
      ('Organisation approved', 'pending'),
      ('Dashboard access enabled', 'pending'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Registration progress',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            _StepRow(
              index: i + 1,
              label: steps[i].$1,
              state: steps[i].$2,
              isLast: i == steps.length - 1,
            ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.label,
    required this.state,
    required this.isLast,
  });

  final int index;
  final String label;
  final String state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    switch (state) {
      case 'done':
        color = const Color(0xFF16A34A);
        icon = Icons.check_circle_rounded;
        break;
      case 'current':
        color = const Color(0xFFD97706);
        icon = Icons.timelapse_rounded;
        break;
      case 'rejected':
        color = const Color(0xFFDC2626);
        icon = Icons.cancel_rounded;
        break;
      default:
        color = const Color(0xFFCBD5E1);
        icon = Icons.radio_button_unchecked_rounded;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$index. $label',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight:
                    state == 'current' ? FontWeight.w700 : FontWeight.w500,
                color: state == 'pending'
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
