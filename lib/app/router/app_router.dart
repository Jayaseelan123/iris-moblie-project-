import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' hide Provider;
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../features/auth/auth_gate.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/registration_payment_screen.dart';
import '../../features/auth/registration_status_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/lite/lite_persona.dart';
import '../../features/lite/lite_role_shell.dart';
import '../../features/modules/modules_screen.dart';
import '../../features/organization/select_organization_screen.dart';
import '../../navigation/main_navigation_shell.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String forgotPassword = '/forgot-password';
  static const String selectOrg = '/select-org';
  static const String dashboard = '/dashboard';
  static const String modules = '/modules';
  static const String registrationPayment = '/registration-payment';
  static const String registrationStatus = '/registration-status';
}

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;
      final api = ApiService();
      final authed = api.isAuthenticated;
      const protected = {
        AppRoutes.dashboard,
        AppRoutes.modules,
        AppRoutes.selectOrg,
      };
      if (protected.contains(loc) && !authed) {
        // Preserve intended destination for post-login return.
        final from = Uri.encodeComponent(loc);
        return '${AppRoutes.login}?from=$from';
      }
      // Allow unpaid registrants / pending-approval users to stay on those
      // routes even if a Supabase session exists. AuthGate still blocks ERP.
      if (loc == AppRoutes.registrationPayment ||
          loc == AppRoutes.registrationStatus) {
        return null;
      }
      if (loc == AppRoutes.login && authed) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (BuildContext context, GoRouterState state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (BuildContext context, GoRouterState state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.registrationPayment,
        builder: (BuildContext context, GoRouterState state) {
          final q = state.uri.queryParameters;
          return RegistrationPaymentScreen(
            email: q['email'] ?? '',
            fullName: q['fullName'],
            organizationName: q['organizationName'],
            paymentAccessToken: q['token'],
          );
        },
      ),
      GoRoute(
        path: AppRoutes.registrationStatus,
        builder: (BuildContext context, GoRouterState state) {
          final q = state.uri.queryParameters;
          final status = (q['status'] ?? 'pending').toLowerCase();
          final mode = status == 'rejected'
              ? RegistrationStatusMode.rejected
              : status == 'payment'
                  ? RegistrationStatusMode.paymentVerified
                  : RegistrationStatusMode.pendingApproval;
          return RegistrationStatusScreen(
            mode: mode,
            email: q['email'],
            organizationName: q['organizationName'],
            paymentReference: q['paymentRef'],
            paidAtIso: q['paidAt'],
            rejectionReason: q['reason'],
          );
        },
      ),
      GoRoute(
        path: AppRoutes.selectOrg,
        builder: (BuildContext context, GoRouterState state) => const SelectOrganizationScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (BuildContext context, GoRouterState state) =>
            const AuthGate(child: _RoleAwareHome()),
      ),
      GoRoute(
        path: AppRoutes.modules,
        builder: (BuildContext context, GoRouterState state) =>
            const AuthGate(child: ModulesScreen()),
      ),
    ],
  );
});

/// Routes the five Lite personas to dedicated shells; all other roles keep ERP.
class _RoleAwareHome extends StatelessWidget {
  const _RoleAwareHome();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final persona = LitePersonaResolver.resolve(appState);
    if (persona != null) {
      return LiteRoleHome(persona: persona);
    }
    return const MainNavigationShell();
  }
}

