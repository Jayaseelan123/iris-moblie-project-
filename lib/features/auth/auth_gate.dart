import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/auth/membership_resolver.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import 'login_screen.dart';
import 'registration_payment_screen.dart';
import 'registration_status_screen.dart';

/// Wraps a protected page. Logged-out users are sent to [LoginScreen] and
/// returned to [child] after a successful sign-in.
///
/// Unpaid registration accounts → ₹500 payment screen.
/// Paid but pending Super Admin approval → pending-approval status screen.
/// Rejected organisations → rejected status screen (no dashboard).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checked = false;
  bool _checking = false;
  bool _wasSignedIn = false;
  bool _paymentRequired = false;
  bool _pendingApproval = false;
  bool _rejected = false;
  bool _webAccessBlocked = false;
  String? _email;
  String? _paymentAccessToken;
  String? _organizationName;
  String? _blockMessage;
  String? _paidAtIso;
  String? _paymentReference;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAccessGates());
  }

  Future<void> _checkAccessGates() async {
    if (_checking || _checked) return;
    final appState = context.read<AppState>();
    final signedIn =
        appState.isAuthenticated || ApiService().isAuthenticated;
    if (!signedIn) {
      if (!mounted) return;
      setState(() => _checked = true);
      return;
    }

    setState(() => _checking = true);
    final api = ApiService();

    // 1) Restore session & verify memberships first so active org users do not
    //    probe `/auth/registration-payment/status` unnecessarily.
    final pendingToken = await api.readStoredRegistrationPaymentToken();
    final hasPendingToken = pendingToken != null && pendingToken.isNotEmpty;

    if (!api.hasSupabaseSession) {
      await api.tryRestoreSession();
      if (!mounted) return;
    }

    MembershipLookup? lookup;
    if (!hasPendingToken) {
      lookup = await api.refreshMemberships();
      if (!mounted) return;
      if (lookup.memberships.isNotEmpty && lookup.isResolved) {
        setState(() {
          _paymentRequired = false;
          _pendingApproval = false;
          _rejected = false;
          _webAccessBlocked = false;
          _blockMessage = null;
          _checking = false;
          _checked = true;
        });
        return;
      }
    }

    var paymentRequired = false;
    String? token = pendingToken;
    String? email = api.currentUser?.email ?? appState.user?.email;
    String? paidAt;
    String? paymentRef;

    final shouldProbePayment =
        hasPendingToken ||
        (lookup != null &&
            (lookup.registrationPaymentRequired ||
                lookup.code == 'REGISTRATION_PAYMENT_REQUIRED' ||
                (lookup.isResolved &&
                    lookup.memberships.isEmpty &&
                    !lookup.blocked &&
                    !lookup.denied)));

    if (shouldProbePayment) {
      final status = await api.getRegistrationPaymentStatus(
        paymentAccessToken: pendingToken,
      );
      if (!mounted) return;

      final statusValue = status['status']?.toString().toUpperCase();
      final endpointMissing = status['success'] == true &&
          (status['statusCode'] == 404 ||
              status['statusCode'] == 501 ||
              status['statusCode'] == 503);
      paymentRequired = !endpointMissing &&
          (status['registrationPaymentRequired'] == true ||
              (status['success'] == true &&
                  statusValue != null &&
                  statusValue.isNotEmpty &&
                  statusValue != 'SUCCESS') ||
              status['code'] == 'REGISTRATION_PAYMENT_REQUIRED');

      if (statusValue == 'SUCCESS') {
        paidAt = status['paidAt']?.toString();
        paymentRef = status['paymentId']?.toString();
      }
      email = status['email']?.toString() ?? email;

      if (paymentRequired && (token == null || token.isEmpty)) {
        final order = await api.createRegistrationPaymentOrder();
        if (order['success'] == true) {
          token = order['paymentAccessToken']?.toString();
        }
      }
    }

    if (paymentRequired) {
      if (!mounted) return;
      setState(() {
        _paymentRequired = true;
        _pendingApproval = false;
        _rejected = false;
        _paymentAccessToken = token;
        _email = email;
        _checking = false;
        _checked = true;
      });
      return;
    }

    // 2) Super Admin approval gate — never trust local org cache alone.
    final resolvedLookup = lookup ?? await api.refreshMemberships();
    if (!mounted) return;

    final pending = resolvedLookup.code == 'ORGANIZATION_PENDING_APPROVAL' ||
        (resolvedLookup.blocked &&
            !resolvedLookup.registrationPaymentRequired &&
            (resolvedLookup.error ?? '')
                .toLowerCase()
                .contains('waiting for approval'));
    final rejected = resolvedLookup.code == 'ORGANIZATION_REJECTED' ||
        (resolvedLookup.blocked &&
            (resolvedLookup.error ?? '').toLowerCase().contains('not approved'));
    final webBlocked = resolvedLookup.code == 'WEB_ACCESS_BLOCKED';

    // Usable memberships → dashboard.
    if (resolvedLookup.memberships.isNotEmpty && resolvedLookup.isResolved) {
      setState(() {
        _paymentRequired = false;
        _pendingApproval = false;
        _rejected = false;
        _webAccessBlocked = false;
        _blockMessage = null;
        _checking = false;
        _checked = true;
      });
      return;
    }

    setState(() {
      _paymentRequired = false;
      // Only treat explicit signup-review codes as pending/rejected.
      // Network / transient me() failures must not open the ERP dashboard
      // when there is no usable membership — but also must not fake "pending".
      _pendingApproval = pending;
      _rejected = rejected;
      _webAccessBlocked = webBlocked;
      _email = email;
      _organizationName = null;
      _blockMessage = resolvedLookup.error;
      _paidAtIso = paidAt;
      _paymentReference = paymentRef;
      _checking = false;
      _checked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final signedIn = state.isAuthenticated || ApiService().isAuthenticated;
    if (!signedIn) {
      _wasSignedIn = false;
      return LoginScreen(returnTo: widget.child);
    }
    if (!_wasSignedIn) {
      _wasSignedIn = true;
      if (_checked && !_checking) {
        _checked = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _checkAccessGates();
        });
      }
    }
    if (!_checked || _checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_paymentRequired) {
      return RegistrationPaymentScreen(
        email: _email ?? state.user?.email ?? '',
        paymentAccessToken: _paymentAccessToken,
        resumeWithSession: true,
      );
    }
    if (_rejected) {
      return RegistrationStatusScreen(
        mode: RegistrationStatusMode.rejected,
        email: _email ?? state.user?.email,
        organizationName: _organizationName,
        rejectionReason: _blockMessage,
        paidAtIso: _paidAtIso,
        paymentReference: _paymentReference,
      );
    }
    if (_pendingApproval) {
      return RegistrationStatusScreen(
        mode: RegistrationStatusMode.pendingApproval,
        email: _email ?? state.user?.email,
        organizationName: _organizationName,
        paidAtIso: _paidAtIso,
        paymentReference: _paymentReference,
      );
    }
    if (_webAccessBlocked) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.phone_android_rounded,
                    size: 48,
                    color: Color(0xFF075B43),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Mobile app required',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _blockMessage ??
                        'Site Engineer access is available only through the IRIS mobile application. Please sign in using your registered mobile app account.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () async {
                      await context.read<AppState>().logout();
                    },
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    // No usable membership and not an explicit approval state: keep the user
    // off the dashboard (unauthorized access prevention).
    if (!state.hasOrganization && ApiService().memberships.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Organisation access unavailable',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _blockMessage ??
                        'Your organisation could not be loaded, or it is not active yet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _checked = false;
                        _checking = false;
                      });
                      _checkAccessGates();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075B43),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await context.read<AppState>().logout();
                    },
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return widget.child;
  }
}
