/// Verified Mobile API Integration Register (Section 3.2 / Section 12).
///
/// Only endpoints directly inspected in the backend / Next.js client contract
/// are registered here. Domain endpoints are added in Phase 3-6 after verification.
class ApiEndpointSpec {
  const ApiEndpointSpec({
    required this.feature,
    required this.path,
    required this.method,
    required this.requiresAuth,
    required this.scope,
    required this.offlineSupported,
  });

  final String feature;
  final String path;
  final String method;
  final bool requiresAuth;
  final String scope;
  final bool offlineSupported;
}

class ApiRegister {
  ApiRegister._();

  static const String authLogin = '/api/v1/auth/login';
  static const String authRegister = '/api/v1/auth/register';
  static const String authForgotPassword = '/api/v1/auth/forgot-password';
  static const String authResetPassword = '/api/v1/auth/reset-password';
  static const String authResendConfirmation = '/api/v1/auth/resend-confirmation';
  static const String authMe = '/api/v1/auth/me';
  static const String mePermissions = '/api/v1/me/permissions';
  static const String registrationPaymentOrder =
      '/api/v1/auth/registration-payment/order';
  static const String registrationPaymentVerify =
      '/api/v1/auth/registration-payment/verify';
  static const String registrationPaymentStatus =
      '/api/v1/auth/registration-payment/status';
  static const String registrationPaymentCancel =
      '/api/v1/auth/registration-payment/cancel';
  static const String health = '/api/v1/health';
  static const String projects = '/api/v1/projects';
  static const String sites = '/api/v1/sites';
  static const String organizations = '/api/v1/organizations';
  /// Not present on current Vercel deployment (HTTP 404). Prefer Supabase aggregate.
  static const String overview = '/api/v1/dashboard/overview';
  static const String invitationsVerify = '/api/v1/invitations/verify';
  static const String invitationsAccept = '/api/v1/invitations/accept';

  static const List<ApiEndpointSpec> verifiedEndpoints = [
    ApiEndpointSpec(
      feature: 'Backend & Database Health',
      path: health,
      method: 'GET',
      requiresAuth: false,
      scope: 'Public',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Projects (Next.js → Supabase)',
      path: projects,
      method: 'GET',
      requiresAuth: true,
      scope: 'Organization / Project',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Sites (Next.js → Supabase)',
      path: sites,
      method: 'GET',
      requiresAuth: true,
      scope: 'Organization / Project',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Organizations',
      path: organizations,
      method: 'POST',
      requiresAuth: true,
      scope: 'Organization',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Email Login',
      path: authLogin,
      method: 'POST',
      requiresAuth: false,
      scope: 'Public',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'User Registration',
      path: authRegister,
      method: 'POST',
      requiresAuth: false,
      scope: 'Public / Invite Token',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Forgot Password',
      path: authForgotPassword,
      method: 'POST',
      requiresAuth: false,
      scope: 'Public',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Reset Password',
      path: authResetPassword,
      method: 'POST',
      requiresAuth: true,
      scope: 'User Session',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Resend Confirmation Email',
      path: authResendConfirmation,
      method: 'POST',
      requiresAuth: false,
      scope: 'Public',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Authorization & Session Context',
      path: authMe,
      method: 'GET',
      requiresAuth: true,
      scope: 'User / Organization / Project',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'User Permissions Resolution',
      path: mePermissions,
      method: 'GET',
      requiresAuth: true,
      scope: 'Organization / Project',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Verify Invitation Token',
      path: invitationsVerify,
      method: 'GET',
      requiresAuth: false,
      scope: 'Invitation',
      offlineSupported: false,
    ),
    ApiEndpointSpec(
      feature: 'Accept Invitation',
      path: invitationsAccept,
      method: 'POST',
      requiresAuth: true,
      scope: 'Organization / Project',
      offlineSupported: false,
    ),
  ];
}

