import 'package:fudho_app/config/api_config.dart';

class ApiEndpoints {
  static const String appBaseUrl = ApiConfig.baseUrl;
  static const String supabaseUrl = ApiConfig.supabaseUrl;
  static const String supabasePublishableKey = ApiConfig.supabaseAnonKey;

  // Auth endpoints
  static const String login = ApiConfig.login;
  static const String me = ApiConfig.me;
  static const String register = ApiConfig.register;
  static const String forgotPassword = ApiConfig.forgotPassword;
  static const String resetPassword = ApiConfig.resetPassword;
  static const String resendConfirmation = ApiConfig.resendConfirmation;
  static const String verifyInvitation = ApiConfig.verifyInvitation;

  // Domain & Database endpoints (PostgreSQL / Next.js API)
  static const String projects = ApiConfig.projects;
  static const String sites = ApiConfig.sites;
  static const String users = ApiConfig.users;
  static const String invitations = ApiConfig.invitations;
  static const String organizations = ApiConfig.organizations;
  static const String clientInvoices = ApiConfig.clientInvoices;
  static const String purchaseOrders = ApiConfig.purchaseOrders;
  static const String vendors = ApiConfig.vendors;
  static const String wagePayables = ApiConfig.wagePayables;
  static const String claims = ApiConfig.claims;
  static const String auditLogs = ApiConfig.auditLogs;
  static const String overview = ApiConfig.overview;
  static const String health = ApiConfig.health;
}
