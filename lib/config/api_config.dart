/// Centralized API & Cloud Backend Configuration
///
/// STRICT CONSTRAINT: Configured directly in Dart without any .env file
/// or flutter_dotenv dependency. Does not expose private service-role keys.
///
/// Production AI (`POST /api/v1/ai/query`) is fulfilled by the Next.js backend.
/// OpenAI credentials must live only on that server (Vercel env), never here:
/// - `OPENAI_API_KEY` (required, server-side only — no `NEXT_PUBLIC_` prefix)
/// - optional: `OPENAI_ORG_ID`, `OPENAI_project_ID`, `OPENAI_MODEL`
/// After changing Vercel env vars, redeploy the backend for them to apply.
class ApiConfig {
  /// Verified deployed Next.js web application and API gateway URL
  static const String baseUrl = 'https://hire-iris-ai.vercel.app';

  /// Verified Supabase PostgreSQL database Project URL
  static const String supabaseUrl = 'https://uhiadzpxxhbvqhhrukcw.supabase.co';

  /// Supabase Client Public Anon/Publishable Key (RLS-guarded, safe for client apps)
  static const String supabaseAnonKey =
      'sb_publishable_CrcVmPWvTaR5Izr4vCzvzA_9lNdEAjd';

  // ---------------------------------------------------------------------------
  // AUTHENTICATION ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String login = '$baseUrl/api/v1/auth/login';
  static const String me = '$baseUrl/api/v1/auth/me';
  static const String register = '$baseUrl/api/v1/auth/register';
  static const String forgotPassword = '$baseUrl/api/v1/auth/forgot-password';
  static const String resetPassword = '$baseUrl/api/v1/auth/reset-password';
  static const String resendConfirmation =
      '$baseUrl/api/v1/auth/resend-confirmation';
  static const String verifyInvitation = '$baseUrl/api/v1/invitations/verify';
  static const String registrationPaymentOrder =
      '$baseUrl/api/v1/auth/registration-payment/order';
  static const String registrationPaymentVerify =
      '$baseUrl/api/v1/auth/registration-payment/verify';
  static const String registrationPaymentStatus =
      '$baseUrl/api/v1/auth/registration-payment/status';
  static const String registrationPaymentCancel =
      '$baseUrl/api/v1/auth/registration-payment/cancel';

  // ---------------------------------------------------------------------------
  // DOMAIN & DATABASE ENDPOINTS (PostgreSQL / Next.js API Routes)
  // ---------------------------------------------------------------------------
  static const String projects = '$baseUrl/api/v1/projects';
  static const String sites = '$baseUrl/api/v1/sites';
  /// Verified existing on deployed backend (auth required for mutating methods).
  static const String organizations = '$baseUrl/api/v1/organizations';

  /// Legacy absolute path constants (diagnostics / docs). Runtime ERP reads use
  /// IrisApi org-/site-/project-scoped routes under `/api/v1/organizations|sites|Projects/…`
  /// via [ApiService] — do not call these flat paths for live module data.
  static const String users = '$baseUrl/api/v1/users';
  static const String invitations = '$baseUrl/api/v1/invitations';
  static const String clientInvoices = '$baseUrl/api/v1/finance/invoices';
  static const String purchaseOrders = '$baseUrl/api/v1/procurement/orders';
  static const String vendors = '$baseUrl/api/v1/procurement/vendors';
  static const String wagePayables = '$baseUrl/api/v1/workforce/payables';
  static const String claims = '$baseUrl/api/v1/claims';
  static const String auditLogs = '$baseUrl/api/v1/audit-logs';
  /// Not deployed as a mobile aggregate; dashboard fans out live resources instead.
  static const String overview = '$baseUrl/api/v1/dashboard/overview';

  /// Verified: returns structured `{ status, checks.database, checks.storage }`.
  static const String health = '$baseUrl/api/v1/health';

  // ---------------------------------------------------------------------------
  // HELPER HELPERS & TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration requestTimeout = Duration(seconds: 15);
  static const Duration connectionTimeout = Duration(seconds: 10);
}
