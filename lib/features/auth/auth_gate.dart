import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import 'login_screen.dart';
import 'registration_payment_screen.dart';

/// Wraps a protected page. Logged-out users are sent to [LoginScreen] and
/// returned to [child] after a successful sign-in.
/// Unpaid registration accounts are redirected to the ₹500 payment screen.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _checked = false;
  bool _checking = false;
  bool _paymentRequired = false;
  String? _email;
  String? _paymentAccessToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPaymentGate());
  }

  Future<void> _checkPaymentGate() async {
    if (_checking || _checked) return;
    final appState = context.read<AppState>();
    final signedIn =
        appState.isAuthenticated || ApiService().isAuthenticated;
    if (!signedIn) {
      if (!mounted) return;
      setState(() => _checked = true);
      return;
    }

    final knownOrg = appState.hasOrganization;
    setState(() => _checking = true);
    final api = ApiService();
    final pendingToken = await api.readStoredRegistrationPaymentToken();
    final hasOrg = knownOrg ||
        api.activeOrganizationId != null ||
        api.memberships.isNotEmpty;

    // Already in an organization with no pending payment token → skip the
    // status call when production has not deployed the route (avoids HTML 404).
    if (hasOrg && (pendingToken == null || pendingToken.isEmpty)) {
      if (!mounted) return;
      setState(() {
        _paymentRequired = false;
        _checking = false;
        _checked = true;
      });
      return;
    }

    // Ask the backend (Bearer or access token). Never assume "paid"
    // just because the local payment token was cleared.
    final status = await api.getRegistrationPaymentStatus(
      paymentAccessToken: pendingToken,
    );
    if (!mounted) return;

    final statusValue = status['status']?.toString().toUpperCase();
    final endpointMissing = status['success'] == true &&
        (status['statusCode'] == 404 ||
            status['statusCode'] == 501 ||
            status['statusCode'] == 503);
    final blocked = !endpointMissing &&
        (status['registrationPaymentRequired'] == true ||
            (status['success'] == true &&
                statusValue != null &&
                statusValue.isNotEmpty &&
                statusValue != 'SUCCESS') ||
            status['code'] == 'REGISTRATION_PAYMENT_REQUIRED');

    // If unpaid and we have no local token, mint one via order create (session).
    String? token = pendingToken;
    if (blocked && (token == null || token.isEmpty)) {
      final order = await api.createRegistrationPaymentOrder();
      if (order['success'] == true) {
        token = order['paymentAccessToken']?.toString();
      }
    }

    setState(() {
      _paymentRequired = blocked;
      _paymentAccessToken = token;
      _email = status['email']?.toString() ??
          api.currentUser?.email ??
          context.read<AppState>().user?.email;
      _checking = false;
      _checked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final signedIn = state.isAuthenticated || ApiService().isAuthenticated;
    if (!signedIn) {
      return LoginScreen(returnTo: widget.child);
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
    return widget.child;
  }
}
