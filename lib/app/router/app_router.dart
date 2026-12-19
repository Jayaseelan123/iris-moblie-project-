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
import '../../features/lite/lite_modules.dart';
import '../../features/lite/lite_navigator.dart';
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
  static const String lite = '/lite';
  static const String liteSection = '/lite/:section';
  static const String registrationPayment = '/registration-payment';
  static const String registrationStatus = '/registration-status';

  /// Validates that an incoming `?from=` redirect stays within protected
  /// in-app routes, falling back to [dashboard].
  static String sanitizeRedirectTarget(String? rawFrom) {
    if (rawFrom != null && rawFrom.isNotEmpty) {
      final parsed = Uri.tryParse(rawFrom);
      if (parsed != null &&
          !parsed.hasScheme &&
          _isProtectedLocation(parsed.path)) {
        return rawFrom;
      }
    }
    return dashboard;
  }
}

bool _isProtectedLocation(String loc) {
  if (loc == AppRoutes.dashboard ||
      loc == AppRoutes.modules ||
      loc == AppRoutes.selectOrg ||
      loc == AppRoutes.lite ||
      loc.startsWith('${AppRoutes.lite}/')) {
    return true;
  }
  return false;
}

LiteModule? _liteModuleForSection(String? section) => switch (section) {
  'overview' => LiteModule.overview,
  'projects' || 'zones' => LiteModule.projects,
  'sites' => LiteModule.sites,
  'team' => LiteModule.team,
  'drawings' => LiteModule.drawings,
  'daily-logs' => LiteModule.dailyLogs,
  'weekly-reports' => LiteModule.weeklyReports,
  'bills' || 'trade-bills' => LiteModule.tradeBills,
  'headcount' => LiteModule.headcount,
  'cement' || 'cement-register' => LiteModule.cementRegister,
  'site-checks' => LiteModule.siteChecks,
  'tools' || 'calculators' => LiteModule.calculators,
  'learning' => LiteModule.learning,
  'notifications' => LiteModule.notifications,
  'plan' || 'settings' || 'billing' => LiteModule.settings,
  'purchase' || 'procurement' => LiteModule.purchaseManagement,
  'purchase-weekly-reports' => LiteModule.purchaseWeeklyReports,
  'purchase-monthly-reports' => LiteModule.purchaseMonthlyReports,
  'storage' || 'store' => LiteModule.storageManagement,
  'storage-weekly-reports' => LiteModule.storageWeeklyReports,
  'storage-monthly-reports' => LiteModule.storageMonthlyReports,
  _ => null,
};

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;
      final api = ApiService();
      final authed = api.isAuthenticated;
      if (_isProtectedLocation(loc) && !authed) {
        // Preserve intended destination for post-login return.
        final from = Uri.encodeComponent(state.uri.toString());
        return '${AppRoutes.login}?from=$from';
      }
      // Allow unpaid registrants / pending-approval users to stay on those
      // routes even if a Supabase session exists. AuthGate still blocks ERP.
      if (loc == AppRoutes.registrationPayment ||
          loc == AppRoutes.registrationStatus) {
        return null;
      }
      if (loc == AppRoutes.login && authed) {
        return AppRoutes.sanitizeRedirectTarget(
          state.uri.queryParameters['from'],
        );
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
      GoRoute(
        path: AppRoutes.lite,
        builder: (BuildContext context, GoRouterState state) =>
            const AuthGate(child: _RoleAwareHome()),
      ),
      GoRoute(
        path: AppRoutes.liteSection,
        builder: (BuildContext context, GoRouterState state) {
          final module = _liteModuleForSection(state.pathParameters['section']);
          final tab = state.uri.queryParameters['tab'];
          return AuthGate(
            child: _RoleAwareHome(initialLiteModule: module, initialTab: tab),
          );
        },
      ),
    ],
  );
});

/// Routes the five Lite personas to dedicated shells; all other roles keep ERP.
class _RoleAwareHome extends StatefulWidget {
  const _RoleAwareHome({this.initialLiteModule, this.initialTab});

  final LiteModule? initialLiteModule;
  final String? initialTab;

  @override
  State<_RoleAwareHome> createState() => _RoleAwareHomeState();
}

class _RoleAwareHomeState extends State<_RoleAwareHome> {
  bool _openedInitial = false;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final persona = LitePersonaResolver.resolve(appState);
    if (persona != null) {
      final target = widget.initialLiteModule;
      if (target != null && target != LiteModule.overview && !_openedInitial) {
        _openedInitial = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            LiteNavigator.open(
              context,
              persona: persona,
              module: target,
              initialTab: widget.initialTab,
              fromDeepLink: true,
            );
          }
        });
      }
      return LiteRoleHome(persona: persona);
    }
    return const MainNavigationShell();
  }
}

