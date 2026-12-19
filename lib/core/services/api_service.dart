import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart' as dio;
import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api/api_client.dart';
import '../api/backend_api.dart';
import '../../app/config/app_config.dart';
import '../api/iris_api.dart';
import '../auth/membership_resolver.dart';
import '../database/db_contract.dart';
import '../errors/app_failure.dart';
import '../models/models.dart';
import '../models/overview_records.dart';
import '../storage/secure_token_storage.dart';
import '../supabase/supabase_client_provider.dart';
import '../utilities/app_logger.dart';

/// Standard API Exception for handled HTTP status codes and network errors
class ApiException implements Exception {
  final int statusCode;
  final String message;
  final dynamic details;

  const ApiException(this.statusCode, this.message, [this.details]);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Centralized API & Supabase Service for Shared Database Architecture
/// Connects Flutter to the exact same Supabase PostgreSQL database as Next.js Web
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal() {
    // One shared client + token store so 401 refresh and session restore see
    // the same refresh-token backup (separate instances used to diverge on web).
    final sharedClient = ApiClient(
      config: AppConfig.fromEnvironment(),
      tokenStorage: _secureStorage,
    );
    backend = BackendApi(client: sharedClient);
    iris = IrisApi(client: sharedClient);
  }

  final SecureTokenStorage _secureStorage = SecureTokenStorage();

  String? _authToken;
  UserProfile? _currentUser;

  /// Set while [logout] runs so [tryRestoreSession] does not undo a deliberate sign-out.
  bool _logoutIntentional = false;

  bool get isSupabaseInitialized {
    try {
      return SupabaseClientProvider.instance.isInitialized;
    } catch (_) {
      return false;
    }
  }

  bool get hasSupabaseSession {
    try {
      return isSupabaseInitialized &&
          Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  SupabaseClient get supabase => Supabase.instance.client;

  String? lastMutationError;

  /// True when the last write got no reply, so its outcome was not confirmed.
  bool lastMutationUnconfirmed = false;

  /// Next.js backend (replaceable in tests).
  late BackendApi backend;

  /// Every business read and write.
  late IrisApi iris;

  String? get authToken => _authToken;

  UserProfile? get currentUser => _currentUser;

  Map<String, String> get authHeaders {
    final token =
        (hasSupabaseSession
            ? supabase.auth.currentSession?.accessToken
            : null) ??
        _authToken;
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      // Native mobile only — required for Site Engineer platform access.
      if (!kIsWeb) 'X-IRIS-Client': 'mobile',
    };
  }

  /// Evaluates authentication against live token or Supabase Auth session
  bool get isAuthenticated {
    return (_authToken != null && _authToken!.isNotEmpty) || hasSupabaseSession;
  }

  /// Generates a compliant RFC 4122 version 4 UUID
  String generateUuidV4() {
    final rnd = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Checks if a string is a valid UUID
  bool isValidUuid(String? val) {
    if (val == null || val.isEmpty) return false;
    final uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return uuidRegex.hasMatch(val);
  }

  dynamic handleHttpResponse(http.Response response) {
    final statusCode = response.statusCode;
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    if (statusCode >= 200 && statusCode < 300) {
      if (statusCode == 204 || decoded == null) {
        return {'success': true, 'statusCode': statusCode};
      }
      return decoded;
    }

    String errorMsg = 'HTTP $statusCode Error';
    if (decoded is Map) {
      final nestedError = decoded['error'];
      if (nestedError is Map) {
        errorMsg =
            nestedError['message']?.toString() ??
            nestedError['code']?.toString() ??
            errorMsg;
      } else {
        errorMsg =
            decoded['message']?.toString() ??
            nestedError?.toString() ??
            decoded['msg']?.toString() ??
            errorMsg;
      }
    }

    switch (statusCode) {
      case 400:
        throw ApiException(400, 'Bad Request: $errorMsg', decoded);
      case 401:
        throw ApiException(
          401,
          'Unauthorized: Session expired or invalid credentials',
          decoded,
        );
      case 403:
        throw ApiException(
          403,
          'Forbidden: Insufficient permissions for this resource',
          decoded,
        );
      case 404:
        throw ApiException(
          404,
          'Not Found: The requested resource does not exist',
          decoded,
        );
      case 409:
        throw ApiException(
          409,
          'Conflict: Resource already exists or conflict occurred',
          decoded,
        );
      case 422:
        throw ApiException(
          422,
          'Unprocessable Entity: Validation failed ($errorMsg)',
          decoded,
        );
      case 500:
        throw ApiException(500, 'Internal Server Error: $errorMsg', decoded);
      default:
        throw ApiException(statusCode, errorMsg, decoded);
    }
  }

  /// Restores a session. Only a real Supabase session counts as signed in.
  Future<void> init() async {
    if (isSupabaseInitialized) {
      final session = supabase.auth.currentSession;
      final supaUser = supabase.auth.currentUser;
      if (session != null && supaUser != null) {
        _logoutIntentional = false;
        _authToken = session.accessToken;
        _currentUser = _profileFromSupabaseUser(supaUser);
        // Do not hold up start-up on a slow network; sync retries it.
        await refreshMemberships().timeout(
          const Duration(seconds: 8),
          onTimeout: () => const MembershipLookup(),
        );
        await _persistSession(refreshToken: session.refreshToken);
        return;
      }
      // Supabase may have dropped the in-memory session (e.g. recoverSession
      // race) while our encrypted backup still has a refresh token.
      if (await tryRestoreSession()) return;
    }
    _clearIdentity();
    try {
      await _secureStorage.clearAll();
    } catch (_) {}
  }

  /// Rebuilds a Supabase session from the encrypted refresh-token backup.
  /// Used after an unexpected local sign-out so Stage 2 sync does not 401.
  Future<bool> tryRestoreSession() async {
    if (_logoutIntentional) return false;
    if (!isSupabaseInitialized) return false;
    if (hasSupabaseSession) {
      final session = supabase.auth.currentSession;
      if (session != null) {
        _authToken = session.accessToken;
        final user = supabase.auth.currentUser;
        if (user != null) {
          _currentUser ??= _profileFromSupabaseUser(user);
        }
        return true;
      }
    }
    final refresh = await _secureStorage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final access = await _secureStorage.readAccessToken();
      final res = await supabase.auth.setSession(
        refresh,
        accessToken: (access != null && access.isNotEmpty) ? access : null,
      );
      final session = res.session;
      final user = session?.user ?? res.user;
      if (session == null || user == null) return false;
      _logoutIntentional = false;
      _authToken = session.accessToken;
      _currentUser = _profileFromSupabaseUser(user);
      await _persistSession(refreshToken: session.refreshToken ?? refresh);
      await refreshMemberships().timeout(
        const Duration(seconds: 8),
        onTimeout: () => const MembershipLookup(),
      );
      AppLogger.info(
        'ApiService',
        'Restored Supabase session from secure backup',
      );
      return true;
    } catch (e) {
      AppLogger.warn('ApiService', 'Session restore failed: $e');
      return false;
    }
  }

  /// Drops cached identity after the session ends outside [logout].
  void forgetIdentity() => _clearIdentity();

  void _clearIdentity() {
    _authToken = null;
    _currentUser = null;
    _memberships = const [];
    _appUserId = null;
    _membershipError = null;
    _membershipRefresh = null;
    _projectLoad = null;
    _siteLoad = null;
    _auditCount = null;
    readErrors.clear();
    _disabledModulesByOrg.clear();
    lastMutationError = null;
    lastMutationUnconfirmed = false;
    _resetInvitationsState();
  }

  /// Identity only. Role and organization come from `organization_members`;
  /// user-editable auth metadata never grants access.
  UserProfile _profileFromSupabaseUser(User user) {
    final meta = user.userMetadata ?? {};
    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName:
          (meta['full_name'] ??
                  meta['fullName'] ??
                  (user.email ?? 'User').split('@').first)
              .toString(),
      role: UserRole.teamMember,
      organizationName: '',
      avatarUrl: (meta['avatar_url'] ?? meta['avatarUrl'])?.toString(),
    );
  }

  /// Signs in with Supabase Auth (primary). Does not call `POST /auth/login` on
  /// web — that path needs the localhost proxy and previously showed console 404s.
  Future<Map<String, dynamic>> login(
    String email,
    String password, {
    bool rememberMe = true,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return {
        'success': false,
        'statusCode': 400,
        'message': 'Email and password are required.',
      };
    }
    if (!cleanEmail.contains('@')) {
      return {
        'success': false,
        'statusCode': 400,
        'message': 'Please sign in with your work email address.',
      };
    }
    if (!isSupabaseInitialized) {
      return {
        'success': false,
        'message': 'Authentication service is unavailable. Check your connection and restart the app.',
      };
    }
    try {
      final res = await supabase.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      final session = res.session;
      final user = res.user;
      if (session == null || user == null) {
        return {
          'success': false,
          'statusCode': 401,
          'message': 'Invalid email or password',
        };
      }
      _logoutIntentional = false;
      _clearIdentity();
      _authToken = session.accessToken;
      _currentUser = _profileFromSupabaseUser(user);
      final lookup = await refreshMemberships();
      if (lookup.blocked) {
        final paymentRequired = lookup.registrationPaymentRequired;
        final pendingApproval =
            lookup.code == 'ORGANIZATION_PENDING_APPROVAL';
        final rejected = lookup.code == 'ORGANIZATION_REJECTED';
        // Keep session for payment resume and for pending/rejected status screens.
        // Never open the dashboard for these codes.
        if (!paymentRequired && !pendingApproval && !rejected) {
          await logout();
        } else {
          if (paymentRequired) {
            // Keep the Supabase session so unpaid users can resume payment via Bearer.
            final existing =
                await _secureStorage.readRegistrationPaymentToken();
            if (existing == null || existing.isEmpty) {
              final order = await createRegistrationPaymentOrder();
              if (order['success'] == true) {
                final token = order['paymentAccessToken']?.toString();
                if (token != null && token.isNotEmpty) {
                  await _secureStorage.saveRegistrationPaymentToken(
                    token: token,
                    email: cleanEmail,
                  );
                }
              }
            }
          }
          await _persistSession(refreshToken: session.refreshToken);
        }
        return {
          'success': false,
          'statusCode': 403,
          'code': lookup.code,
          'registrationPaymentRequired': paymentRequired,
          'organizationPendingApproval': pendingApproval,
          'organizationRejected': rejected,
          'paymentAccessToken': await _secureStorage
              .readRegistrationPaymentToken(),
          'message': lookup.error ??
              (pendingApproval
                  ? 'Your organisation is waiting for IRIS Super Admin approval.'
                  : rejected
                      ? 'Your organisation registration was not approved.'
                      : 'Account disabled'),
        };
      }
      // Always keep a refresh-token backup so an unexpected local sign-out
      // (Supabase recoverSession / tab race) can be repaired without 401 storms.
      await _persistSession(refreshToken: session.refreshToken);
      if (!rememberMe) {
        // Still remember tokens for this browser session; "remember me" off
        // only skips long-lived profile cache preferences elsewhere.
        _authToken = session.accessToken;
      }
      // Paid / invited users only — never clear while fee is still owed.
      await _secureStorage.clearRegistrationPayment();
      AppLogger.info('ApiService', 'Login successful');
      return {'success': true, 'user': _currentUser, 'statusCode': 200};
    } on AuthException catch (e) {
      AppLogger.warn(
        'ApiService',
        'Login rejected by auth provider (${e.statusCode ?? 'auth'})',
      );
      final lower = e.message.toLowerCase();
      if (lower.contains('email not confirmed') ||
          lower.contains('confirm') ||
          lower.contains('verif')) {
        return {
          'success': false,
          'statusCode': 403,
          'code': 'EMAIL_NOT_CONFIRMED',
          'message':
              'Please confirm your email address before signing in. Check your inbox or resend the confirmation email.',
        };
      }
      if (lower.contains('disabled') ||
          lower.contains('banned') ||
          lower.contains('inactive')) {
        return {
          'success': false,
          'statusCode': 403,
          'message': 'Account disabled',
        };
      }
      if (lower.contains('rate') || lower.contains('too many')) {
        return {
          'success': false,
          'statusCode': 429,
          'message': 'Too many attempts, try again later',
        };
      }
      return {
        'success': false,
        'statusCode': 401,
        'message': 'Invalid email or password',
      };
    } catch (_) {
      return {'success': false, 'message': 'Network error'};
    }
  }

  /// Registration goes only through the backend, which also creates the
  /// application profile and organization. There is no direct-signup fallback,
  /// which would leave an account without them.
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String organizationName,
    required bool termsAccepted,
    String? phone,
    String? website,
    String? taxId,
    String? country,
    String? address,
    String? postalCode,
  }) async {
    final result = await backend.register(
      fullName: fullName,
      email: email,
      password: password,
      organizationName: organizationName,
      termsAccepted: termsAccepted,
      phone: phone,
      website: website,
      taxId: taxId,
      country: country,
      address: address,
      postalCode: postalCode,
      clientPlatform: 'mobile',
    );
    final verificationPending = result.data['verificationPending'] != false;
    final paymentAccessToken = result.data['paymentAccessToken']?.toString();
    final paymentStatus = result.data['paymentStatus']
        ?.toString()
        .toUpperCase();
    final paymentRequired =
        result.data['paymentRequired'] == true ||
        result.data['registrationPaymentRequired'] == true ||
        (paymentAccessToken != null &&
            paymentAccessToken.isNotEmpty &&
            paymentStatus != 'SUCCESS');
    if (result.ok &&
        paymentRequired &&
        paymentAccessToken != null &&
        paymentAccessToken.isNotEmpty) {
      await _secureStorage.saveRegistrationPaymentToken(
        token: paymentAccessToken,
        email: email.trim().toLowerCase(),
      );
    }
    return {
      'success': result.ok,
      'verificationPending': verificationPending,
      'paymentRequired': paymentRequired,
      'paymentAccessToken': paymentAccessToken,
      'paymentId': result.data['paymentId'],
      'paymentStatus': result.data['paymentStatus'],
      'amountInr': result.data['amountInr'] ?? 500,
      'amountPaise': result.data['amountPaise'] ?? 50000,
      'email': email.trim().toLowerCase(),
      'fullName': fullName.trim(),
      'organizationName': organizationName.trim(),
      'message': result.ok
          ? (paymentRequired
                ? 'Registration successful. Complete the ₹500 registration payment to continue.'
                : verificationPending
                ? 'Registration received. Confirm your email, then sign in.'
                : 'Your account has been registered.')
          : result.message,
    };
  }

  Future<Map<String, dynamic>> createRegistrationPaymentOrder({
    String? paymentAccessToken,
  }) async {
    final token =
        paymentAccessToken ??
        await _secureStorage.readRegistrationPaymentToken();
    final result = await backend.createRegistrationPaymentOrder(
      paymentAccessToken: token,
    );
    if (result.ok) {
      final refreshed = result.data['paymentAccessToken']?.toString();
      if (refreshed != null && refreshed.isNotEmpty) {
        final email =
            result.data['email']?.toString() ??
            await _secureStorage.readRegistrationPaymentEmail() ??
            '';
        await _secureStorage.saveRegistrationPaymentToken(
          token: refreshed,
          email: email,
        );
      }
    }
    return {
      'success': result.ok,
      'message': result.message,
      'code': result.code,
      'statusCode': result.statusCode,
      ...result.data,
    };
  }

  Future<Map<String, dynamic>> verifyRegistrationPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    String? paymentAccessToken,
  }) async {
    final token =
        paymentAccessToken ??
        await _secureStorage.readRegistrationPaymentToken();
    if (token == null || token.isEmpty) {
      return {
        'success': false,
        'message':
            'Missing payment session. Please restart registration payment.',
      };
    }
    final result = await backend.verifyRegistrationPayment(
      paymentAccessToken: token,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );
    if (result.ok && result.data['status'] == 'SUCCESS') {
      // Keep token until email verification completes so status can be restored.
    }
    return {
      'success': result.ok,
      'message': result.message,
      'code': result.code,
      'statusCode': result.statusCode,
      ...result.data,
    };
  }

  Future<Map<String, dynamic>> getRegistrationPaymentStatus({
    String? paymentAccessToken,
  }) async {
    final token =
        paymentAccessToken ??
        await _secureStorage.readRegistrationPaymentToken();
    final result = await backend.registrationPaymentStatus(
      paymentAccessToken: token,
    );
    // Production may not have deployed `/registration-payment/status` yet (HTML 404).
    // Soft-fail only when we are not holding a pending payment token:
    // - signed-out / no session → not required
    // - signed-in with org membership already → already past registration fee
    // Authenticated unpaid users with a paymentAccessToken must not be treated as paid.
    final hasPendingToken = token != null && token.isNotEmpty;
    final endpointMissing =
        !result.ok &&
        (result.statusCode == 404 ||
            result.statusCode == 501 ||
            result.statusCode == 503);
    if (endpointMissing && !hasPendingToken) {
      final hasOrg = activeOrganizationId != null || memberships.isNotEmpty;
      return {
        'success': true,
        'registrationPaymentRequired': false,
        'status': hasOrg ? 'SUCCESS' : null,
        'statusCode': result.statusCode,
        'message': 'Registration payment endpoint unavailable; treating as not required.',
      };
    }
    final data = Map<String, dynamic>.from(result.data);
    if (result.ok && data['registrationPaymentRequired'] == null) {
      final st = data['status']?.toString().toUpperCase();
      data['registrationPaymentRequired'] =
          st != null && st.isNotEmpty && st != 'SUCCESS';
    }
    return {
      'success': result.ok,
      'message': result.message,
      'code': result.code,
      'statusCode': result.statusCode,
      ...data,
    };
  }

  Future<Map<String, dynamic>> cancelRegistrationPayment({
    String outcome = 'CANCELLED',
    String? reason,
    String? paymentAccessToken,
  }) async {
    final token =
        paymentAccessToken ??
        await _secureStorage.readRegistrationPaymentToken();
    if (token == null || token.isEmpty) {
      return {'success': false, 'message': 'Missing payment session.'};
    }
    final result = await backend.cancelRegistrationPayment(
      paymentAccessToken: token,
      outcome: outcome,
      reason: reason,
    );
    return {
      'success': result.ok,
      'message': result.message,
      'code': result.code,
      'statusCode': result.statusCode,
      ...result.data,
    };
  }

  Future<String?> readStoredRegistrationPaymentToken() =>
      _secureStorage.readRegistrationPaymentToken();

  Future<void> clearStoredRegistrationPayment() =>
      _secureStorage.clearRegistrationPayment();

  /// A browser may not call the backend from another origin (it sends no CORS
  /// headers), so the web build asks Supabase Auth directly for these emails.
  Future<Map<String, dynamic>> _authEmail(
    Future<void> Function() send,
    String success,
  ) async {
    if (!isSupabaseInitialized) {
      return {
        'success': false,
        'message': 'Authentication service is currently unavailable.',
      };
    }
    try {
      await send();
      return {'success': true, 'message': success};
    } on AuthException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (_) {
      return {
        'success': false,
        'message': 'The email could not be requested. Please try again.',
      };
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    if (kIsWeb) {
      return _authEmail(
        () => supabase.auth.resetPasswordForEmail(email.trim()),
        'If an account exists, a password reset email is on its way.',
      );
    }
    final result = await backend.forgotPassword(email);
    return {'success': result.ok, 'message': result.message};
  }

  /// Completes a password reset using the recovery token (deep link / email).
  Future<Map<String, dynamic>> resetPasswordWithToken({
    required String token,
    required String newPassword,
  }) async {
    final clean = token.trim();
    if (clean.isEmpty || newPassword.isEmpty) {
      return {
        'success': false,
        'message': 'Reset token and new password are required.',
      };
    }
    if (isSupabaseInitialized) {
      try {
        await supabase.auth.verifyOTP(token: clean, type: OtpType.recovery);
        await supabase.auth.updateUser(UserAttributes(password: newPassword));
        return {
          'success': true,
          'message': 'Password updated. You can sign in now.',
        };
      } on AuthException catch (e) {
        return {'success': false, 'message': e.message};
      } catch (_) {
        // Fall through to backend when Supabase recovery is unavailable.
      }
    }
    final result = await backend.resetPassword(
      token: clean,
      newPassword: newPassword,
    );
    return {'success': result.ok, 'message': result.message};
  }

  /// Changes password for the currently signed-in user.
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty || newPassword.isEmpty) {
      return {
        'success': false,
        'message': 'Current and new password are required.',
      };
    }
    if (isSupabaseInitialized) {
      final email = _currentUser?.email ?? supabase.auth.currentUser?.email;
      if (email == null || email.isEmpty) {
        return {'success': false, 'message': 'No signed-in user found.'};
      }
      try {
        await supabase.auth.signInWithPassword(
          email: email,
          password: currentPassword,
        );
        await supabase.auth.updateUser(UserAttributes(password: newPassword));
        return {'success': true, 'message': 'Password updated.'};
      } on AuthException catch (e) {
        final lower = e.message.toLowerCase();
        if (lower.contains('invalid') || lower.contains('credentials')) {
          return {
            'success': false,
            'message': 'Current password is incorrect.',
          };
        }
        return {'success': false, 'message': e.message};
      } catch (_) {
        return {
          'success': false,
          'message': 'Could not change password. Please try again.',
        };
      }
    }
    final result = await backend.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    return {'success': result.ok, 'message': result.message};
  }

  /// Resends the signup confirmation email.
  Future<Map<String, dynamic>> resendConfirmationEmail(String email) async {
    if (kIsWeb) {
      return _authEmail(
        () => supabase.auth.resend(type: OtpType.signup, email: email.trim()),
        'Confirmation email resent. Please check your inbox.',
      );
    }
    final result = await backend.resendConfirmation(email);
    return {'success': result.ok, 'message': result.message};
  }

  Future<void> logout() async {
    _logoutIntentional = true;
    // Keep unpaid registration payment session so the user can resume ₹500 pay.
    final pendingPayToken = await _secureStorage.readRegistrationPaymentToken();
    final pendingPayEmail = await _secureStorage.readRegistrationPaymentEmail();
    // Clear the encrypted backup first so signedOut listeners cannot restore it.
    try {
      await _secureStorage.clearAll();
    } catch (_) {}
    if (pendingPayToken != null &&
        pendingPayToken.isNotEmpty &&
        pendingPayEmail != null &&
        pendingPayEmail.isNotEmpty) {
      await _secureStorage.saveRegistrationPaymentToken(
        token: pendingPayToken,
        email: pendingPayEmail,
      );
    }
    if (isSupabaseInitialized) {
      try {
        AppLogger.info('ApiService', 'Logout requested — signing out locally');
        await supabase.auth.signOut();
      } catch (_) {}
    }
    _clearIdentity();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_profile');
    } catch (_) {}
  }

  /// Asks the backend for its own health check (`GET /api/v1/health`).
  /// Also reports whether the Supabase client is initialized (same Postgres Project).
  Future<Map<String, dynamic>> checkDatabaseHealth() async {
    final supabaseReady = isSupabaseInitialized;
    try {
      final database = await iris.databaseHealth();
      final ok = database == 'healthy';
      return {
        'connected': ok,
        'database': database,
        'postgresQuerySuccessful': ok,
        'backendReachable': true,
        'supabaseReady': supabaseReady,
      };
    } catch (_) {
      // API proxy/backend unreachable — still surface Supabase client status.
      return {
        'connected': false,
        'database': supabaseReady ? 'api_unreachable' : 'unreachable',
        'postgresQuerySuccessful': false,
        'backendReachable': false,
        'supabaseReady': supabaseReady,
      };
    }
  }

  // =========================================================================
  // ORGANIZATION MEMBERSHIP (authoritative source of role and scope)
  // =========================================================================

  List<OrgMembership> _memberships = const [];
  List<OrgMembership> get memberships => _memberships;

  static UserRole roleFromId(String roleId) {
    switch (roleId.toLowerCase()) {
      case 'platform_super_admin':
      case 'organization_owner':
      case 'organization_admin':
      case 'org_owner':
      case 'org_admin':
        return UserRole.organizationAdmin;
      case 'project_manager':
        return UserRole.projectManager;
      case 'civil_site_engineer':
      case 'site_supervisor':
        return UserRole.siteManager;
      case 'finance_manager':
        return UserRole.financeManager;
      case 'procurement_manager':
        return UserRole.storeManager;
      default:
        return UserRole.teamMember;
    }
  }

  /// `public.users.id` of the signed-in person. This is not the Auth id: use
  /// it for `organization_members.user_id`, `created_by` and the like.
  String? _appUserId;
  String? get appUserId => _appUserId;

  /// Why the last membership lookup failed, or null when it succeeded.
  String? _membershipError;
  String? get membershipError => _membershipError;

  Future<MembershipLookup>? _membershipRefresh;

  /// The active organization from the last lookup, without a new request.
  String? get activeOrganizationId {
    final id = _currentUser?.organizationId;
    return _memberships.any((m) => m.organizationId == id) ? id : null;
  }

  /// Looks up the signed-in user's memberships and applies the active one.
  /// Concurrent calls share one lookup.
  Future<MembershipLookup> refreshMemberships() {
    final uid = hasSupabaseSession ? supabase.auth.currentUser?.id : null;
    if (uid == null) return Future.value(const MembershipLookup());
    final running = _membershipRefresh;
    if (running != null) return running;
    late final Future<MembershipLookup> future;
    future = MembershipResolver(backend: backend)
        .resolve(uid)
        .then((lookup) async {
          // Ignore a reply that arrives after sign-out or an account switch.
          if (supabase.auth.currentUser?.id == uid) {
            applyLookup(lookup);
            final activeOrg = activeOrganizationId;
            if (activeOrg != null && activeOrg.isNotEmpty) {
              await refreshPermissionsForOrg(activeOrg);
            }
          }
          return lookup;
        })
        .whenComplete(() {
          if (identical(_membershipRefresh, future)) _membershipRefresh = null;
        });
    return _membershipRefresh = future;
  }

  /// Fetches live permissions for [organizationId] from `GET /api/v1/me/permissions`
  /// and updates the active membership & role context. Safe non-fatal no-op on failure.
  Future<void> refreshPermissionsForOrg(
    String organizationId, {
    String? projectId,
  }) async {
    if (!hasSupabaseSession || organizationId.isEmpty) return;
    try {
      final result = await backend.mePermissions(
        organizationId: organizationId,
        projectId: projectId,
      );
      if (!result.ok || result.data.isEmpty) return;
      final updated = <OrgMembership>[];
      OrgMembership? activeUpdated;
      for (final m in _memberships) {
        if (m.organizationId == organizationId) {
          final merged = MembershipResolver.mergePermissions(m, result.data);
          updated.add(merged);
          activeUpdated = merged;
        } else {
          updated.add(m);
        }
      }
      if (activeUpdated != null) {
        _memberships = updated;
        _applyMembership(activeUpdated);
      }
    } catch (_) {
      // Preserve auth/me membership if /me/permissions is temporarily unreachable.
    }
  }

  /// Stores a lookup result. A temporary failure keeps what this user already
  /// had; a refusal removes it.
  void applyLookup(MembershipLookup lookup) {
    _membershipError = lookup.error;
    if (!lookup.isResolved && !lookup.denied) return;
    _appUserId = lookup.appUserId;
    _memberships = lookup.memberships;
    if (_memberships.isEmpty) {
      _applyMembership(null);
      return;
    }
    final current = _currentUser?.organizationId;
    _applyMembership(
      _memberships.firstWhere(
        (m) => m.organizationId == current,
        orElse: () => _memberships.first,
      ),
    );
  }

  void _applyMembership(OrgMembership? m) {
    final user = _currentUser;
    if (user == null) return;
    _currentUser = UserProfile(
      id: user.id,
      email: user.email,
      fullName: user.fullName,
      role: m == null ? UserRole.teamMember : roleFromId(m.roleId),
      organizationName: m?.organizationName ?? '',
      organizationId: m?.organizationId,
      avatarUrl: user.avatarUrl,
    );
  }

  /// Switches the active organization; only to one the user belongs to.
  Future<bool> setActiveOrganization(String organizationId) async {
    for (final m in _memberships) {
      if (m.organizationId == organizationId) {
        // Drop prior org's in-flight / cached scope loads before applying.
        invalidateOrgScopedCaches();
        _applyMembership(m);
        await refreshPermissionsForOrg(organizationId);
        await _persistSession();
        return true;
      }
    }
    return false;
  }

  /// Clears org/site/project fan-out caches so the next sync cannot reuse
  /// another tenant's incomplete futures or error map entries.
  void invalidateOrgScopedCaches() {
    _projectLoad = null;
    _siteLoad = null;
    _auditCount = null;
    readErrors.clear();
  }

  /// Lets tests run reads and writes without a signed-in session.
  @visibleForTesting
  String? debugOrganizationId;

  /// The organization every overview query is scoped to, or null when the
  /// user is signed out or has no membership. There is no fallback tenant.
  Future<String?> resolveOrganizationId() async {
    if (debugOrganizationId != null) return debugOrganizationId;
    if (!hasSupabaseSession) return null;
    final current = activeOrganizationId;
    if (current != null) return current;
    await refreshMemberships();
    return activeOrganizationId;
  }

  // =========================================================================
  // READS — through the Next.js API. `null` means the read failed, or the data
  // cannot be read without side effects; [readErrors] says why.
  // =========================================================================

  /// Sites (or Projects) summarised per refresh. Each costs several requests
  /// and the backend allows 120 a minute.
  static const maxScopes = 8;
  static const auditLogWindow = 200; // the backend's largest page

  final Map<String, String> readErrors = {};
  final Map<String, Set<String>> _disabledModulesByOrg = {};

  bool isModuleDisabled(String label) {
    final orgId = activeOrganizationId;
    if (orgId != null &&
        _disabledModulesByOrg[orgId]?.contains(label) == true) {
      return true;
    }
    if (orgId != null) {
      final membership = _memberships
          .where((m) => m.organizationId == orgId)
          .firstOrNull;
      if (membership != null && !membership.isModuleEntitled(label)) {
        return true;
      }
    }
    return false;
  }

  Future<List<Map<String, dynamic>>?>? _projectLoad;
  Future<List<Map<String, dynamic>>?>? _siteLoad;
  int? _auditCount;

  Future<List<T>?> _read<T>(
    String label,
    Future<List<T>> Function(String orgId) read,
  ) async {
    String? orgId;
    try {
      orgId = await resolveOrganizationId();
      if (orgId == null) return null;
      if (_disabledModulesByOrg[orgId]?.contains(label) == true) {
        readErrors.remove(label);
        return <T>[];
      }
      final result = await read(orgId);
      readErrors.remove(label);
      return result;
    } on AppFailure catch (f) {
      if (f.statusCode == 403 && f.code == 'MODULE_DISABLED') {
        if (orgId != null) {
          _disabledModulesByOrg.putIfAbsent(orgId, () => <String>{}).add(label);
        }
        readErrors.remove(label);
        return <T>[];
      }
      // Role lacks this module — treat as empty, not a sync failure.
      // Cache the deny so the next sync does not re-hit the same 403 in console.
      if (f is ForbiddenFailure ||
          (f.statusCode == 403 && (f.code == null || f.code == 'FORBIDDEN'))) {
        if (orgId != null) {
          _disabledModulesByOrg.putIfAbsent(orgId, () => <String>{}).add(label);
        }
        readErrors.remove(label);
        return <T>[];
      }
      final detail = (f.statusCode != null || f.code != null)
          ? '${f.statusCode} ${f.code}'
          : f.message;
      AppLogger.warn('ApiService', '$label read failed ($detail)');
      readErrors[label] = f.message;
    } catch (e) {
      AppLogger.warn('ApiService', '$label read failed: $e');
      readErrors[label] = 'The data could not be read.';
    }
    return null;
  }

  Future<List<T>?> _unavailable<T>(String label, String reason) async {
    readErrors[label] = reason;
    return null;
  }

  Future<Map<String, String>> _names(
    Future<List<Map<String, dynamic>>?>? load,
  ) async {
    final rows = await load ?? const [];
    return {for (final r in rows) '${r['id']}': '${r['name'] ?? ''}'};
  }

  /// Adds the related names the models display.
  static Map<String, dynamic> _named(
    Map<String, dynamic> row,
    Map<String, String> projects,
    Map<String, String> sites,
  ) {
    final project = row['project_name'] ?? projects['${row['project_id']}'];
    final site = row['site_name'] ?? sites['${row['site_id']}'];
    final vendor = row['vendor'] is Map
        ? row['vendor']
        : (row['vendor_name'] == null ? null : {'name': row['vendor_name']});
    return {
      ...row,
      if (project != null) ...{
        'project_name': project,
        'projects': {'name': project},
      },
      if (site != null) ...{
        'site_name': site,
        'sites': {'name': site},
      },
      'vendors': ?vendor,
    }..remove('vendor');
  }

  /// A list held by the organization.
  Future<List<T>?> _orgList<T>(
    String label,
    String resource,
    String key,
    T Function(Map<String, dynamic>) parse, {
    bool paged = false,
  }) {
    return _read(label, (orgId) async {
      final path = '/organizations/$orgId/$resource';
      final rows = paged
          ? await iris.pagedList(path, key)
          : await iris.list(path, key);
      final projects = await _names(_projectLoad);
      final sites = await _names(_siteLoad);
      return [for (final r in rows) parse(_named(r, projects, sites))];
    });
  }

  /// Max concurrent site/project fan-out calls. One-at-a-time avoids stampeding
  /// the backend ~60–120 req/min budget across many sites × many resources.
  static const perScopeConcurrency = 1;

  /// Extra pause between fan-out scopes (IrisApi already spaces HTTP starts).
  static const perScopeGap = Duration(milliseconds: 200);

  /// One request per site or Project. Places the signed-in user may not read
  /// are left out; any other failure fails the whole list, so totals are never
  /// silently partial. On 429, wait once for Retry-After then resume; a second
  /// rate limit aborts the fan-out so totals stay honest.
  Future<List<Map<String, dynamic>>> _perScope(
    String kind,
    List<Map<String, dynamic>> scopes,
    Future<List<Map<String, dynamic>>> Function(Map<String, dynamic>) read,
  ) async {
    if (scopes.length > maxScopes) {
      throw UnknownFailure(
        'Not totalled for more than $maxScopes $kind; use the web console.',
      );
    }
    AppFailure? refused;
    var answered = 0;
    var rateLimitRetried = false;
    final results = <List<Map<String, dynamic>>>[];

    for (var i = 0; i < scopes.length; i += perScopeConcurrency) {
      if (iris.isRateLimited) {
        final wait = iris.rateLimitRetryAfterSeconds ?? 15;
        if (!rateLimitRetried) {
          rateLimitRetried = true;
          await Future<void>.delayed(Duration(seconds: wait));
          i -= perScopeConcurrency; // retry this batch
          continue;
        }
        throw RateLimitFailure(
          'Too many attempts. Please wait ${wait}s and try again.',
          code: 'RATE_LIMIT_EXCEEDED',
          retryAfterSeconds: wait,
        );
      }
      final batch = scopes.sublist(
        i,
        i + perScopeConcurrency > scopes.length
            ? scopes.length
            : i + perScopeConcurrency,
      );
      try {
        final batchResults = await Future.wait(
          batch.map((scope) async {
            try {
              final rows = await read(scope);
              answered++;
              return rows;
            } on AppFailure catch (f) {
              if (f.statusCode == 429 || f is RateLimitFailure) rethrow;
              if (f.statusCode != 403 && f.statusCode != 404) rethrow;
              refused = f;
              return const <Map<String, dynamic>>[];
            }
          }),
        );
        results.addAll(batchResults);
      } on AppFailure catch (f) {
        if ((f.statusCode == 429 || f is RateLimitFailure) &&
            !rateLimitRetried) {
          rateLimitRetried = true;
          final wait =
              f.retryAfterSeconds ?? iris.rateLimitRetryAfterSeconds ?? 15;
          await Future<void>.delayed(Duration(seconds: wait.clamp(1, 60)));
          i -= perScopeConcurrency; // retry this batch
          continue;
        }
        rethrow;
      }
      final next = i + perScopeConcurrency;
      if (next < scopes.length && perScopeGap > Duration.zero) {
        await Future<void>.delayed(perScopeGap);
      }
    }

    if (answered == 0 && refused != null) throw refused!;
    return results.expand((r) => r).toList();
  }

  Future<List<T>?> _perSite<T>(
    String label,
    String resource,
    String? key,
    T Function(Map<String, dynamic>) parse, [
    Map<String, String> query = const {},
  ]) {
    return _read(label, (_) async {
      final sites = await (_siteLoad ?? fetchLiveSites());
      if (sites == null)
        throw const UnknownFailure('Sites could not be loaded.');
      final projects = await _names(_projectLoad);
      final rows = await _perScope('sites', sites, (site) async {
        final found = await iris.list(
          '/sites/${site['id']}/$resource',
          key,
          query,
        );
        return [
          for (final r in found)
            _named(
              {
                ...r,
                'site_id': site['id'],
                'project_id': r['project_id'] ?? site['project_id'],
              },
              projects,
              {'${site['id']}': '${site['name'] ?? ''}'},
            ),
        ];
      });
      return rows.map(parse).toList();
    });
  }

  Future<List<T>?> _perProject<T>(
    String label,
    String resource,
    String key,
    T Function(Map<String, dynamic>) parse, [
    List<String>? projectIds,
  ]) {
    return _read(label, (_) async {
      final projects = await (_projectLoad ?? _loadProjects());
      if (projects == null || projects.isEmpty) {
        return <T>[];
      }
      final wanted = projectIds == null
          ? projects
          : projects.where((p) => projectIds.contains(p['id'])).toList();
      final capped = wanted.length > maxScopes
          ? wanted.sublist(0, maxScopes)
          : wanted;
      final rows = await _perScope('Projects', capped, (project) async {
        try {
          final found = await iris.list(
            '/projects/${project['id']}/$resource',
            key,
          );
          return [
            for (final r in found) {...r, 'project_id': project['id']},
          ];
        } on AppFailure catch (f) {
          // Missing/forbidden Project resources are skipped; rate limits and
          // other failures must propagate so we stop the request storm.
          if (f.statusCode == 403 || f.statusCode == 404) {
            return const <Map<String, dynamic>>[];
          }
          rethrow;
        }
      });
      return rows.map(parse).toList();
    });
  }

  Future<List<Map<String, dynamic>>?> _loadProjects() =>
      _projectLoad = _read('Projects', (orgId) async {
        try {
          return await iris.list('/projects', 'Projects', {
            'organizationId': orgId,
          });
        } catch (_) {
          // Direct Supabase fallback if Next.js API is rate-limited (429)
          try {
            final supabase = SupabaseClientProvider.instance.client;
            final res = await supabase
                .from('projects')
                .select('*')
                .eq('organization_id', orgId);
            return List<Map<String, dynamic>>.from(res as List);
          } catch (_) {
            rethrow;
          }
        }
      });

  /// Projects the signed-in user is a member of, as the web console lists them.
  Future<List<Project>?> fetchLiveProjects() async =>
      (await _loadProjects())?.map(Project.fromJson).toList();

  Future<List<Map<String, dynamic>>?> fetchLiveSites() =>
      _siteLoad = _read('Sites', (orgId) async {
        final rows = await iris.list('/sites', 'sites', {
          'organizationId': orgId,
        });
        final projects = await _names(_projectLoad);
        return [for (final r in rows) _named(r, projects, const {})];
      });

  Future<List<Employee>?> fetchLiveMembers() =>
      _orgList('Team members', 'members', 'members', (r) {
        return Employee.fromJson({...r, 'users': r['user'] ?? r['users']});
      });

  Future<List<ClientInvoice>?> fetchLiveClientInvoices() =>
      _read('Client invoices', (orgId) async {
        final data = await iris.read(
          '/organizations/$orgId/client-invoices',
          const {'limit': '500'},
        );
        final map = data is Map ? data : const {};
        final rows = map['clientInvoices'];
        if (rows is! List) {
          throw const UnknownFailure('The server sent an unexpected reply.');
        }
        final total = map['total'];
        if (total is num && total > rows.length) {
          throw const UnknownFailure('Too many invoices to total in the app.');
        }
        final projects = await _names(_projectLoad);
        return [
          for (final r in rows)
            if (r is Map)
              ClientInvoice.fromJson(
                _named(IrisApi.toColumns(r), projects, const {}),
              ),
        ];
      });

  Future<List<ProcurementItem>?> fetchLivePurchaseOrders() => _orgList(
    'Purchase orders',
    'purchase-orders',
    'purchaseOrders',
    ProcurementItem.fromJson,
    paged: true,
  );

  Future<List<VendorItem>?> fetchLiveVendors() async {
    final vendors = await _orgList(
      'Vendors',
      'vendors',
      'vendors',
      VendorItem.fromJson,
    );
    return vendors
      ?..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<List<WagePayable>?> fetchLiveWagePayables() => _orgList(
    'Wage payables',
    'wage-payables',
    'wagePayables',
    WagePayable.fromJson,
    paged: true,
  );

  Future<List<ClaimItem>?> fetchLiveClaims() => _orgList(
    'Subcontractor claims',
    'subcontractor-claims',
    'claims',
    ClaimItem.fromJson,
    paged: true,
  );

  Future<List<SubcontractorInvoice>?> fetchLiveSubcontractorInvoices() =>
      _orgList(
        'Subcontractor invoices',
        'subcontractor-invoices',
        'invoices',
        SubcontractorInvoice.fromJson,
        paged: true,
      );

  Future<List<SupplierBill>?> fetchLiveSupplierBills() =>
      _read('Supplier bills', (orgId) async {
        final data = await iris.read('/organizations/$orgId/supplier-bills');
        final rawRows = data is List
            ? data
            : (data is Map
                  ? (data['supplierBills'] ??
                        data['bills'] ??
                        data['items'] ??
                        data['data'])
                  : null);
        if (rawRows is! List) {
          throw const UnknownFailure('The server sent an unexpected reply.');
        }
        final projects = await _names(_projectLoad);
        return [
          for (final r in rawRows)
            if (r is Map)
              SupplierBill.fromJson(
                _named(IrisApi.toColumns(r), projects, const {}),
              ),
        ];
      });

  Future<List<PettyCashEntry>?> fetchLivePettyCash() =>
      _read('Petty cash & float', (orgId) async {
        final data = await iris.read('/organizations/$orgId/petty-cash');
        final rawRows = data is List
            ? data
            : (data is Map
                  ? (data['entries'] ??
                        data['pettyCash'] ??
                        data['pettyCashEntries'] ??
                        data['items'] ??
                        data['data'])
                  : null);
        if (rawRows is! List) {
          throw const UnknownFailure('The server sent an unexpected reply.');
        }
        final projects = await _names(_projectLoad);
        final sites = await _names(_siteLoad);
        return [
          for (final r in rawRows)
            if (r is Map)
              PettyCashEntry.fromJson(
                _named(IrisApi.toColumns(r), projects, sites),
              ),
        ];
      });

  Future<List<PaymentRecord>?> fetchLivePayments() =>
      _read('Payments & settlements', (orgId) async {
        final data = await iris.read('/organizations/$orgId/payments');
        final rawRows = data is List
            ? data
            : (data is Map
                  ? (data['payments'] ??
                        data['settlements'] ??
                        data['items'] ??
                        data['data'])
                  : null);
        if (rawRows is! List) {
          throw const UnknownFailure('The server sent an unexpected reply.');
        }
        return [
          for (final r in rawRows)
            if (r is Map) PaymentRecord.fromJson(IrisApi.toColumns(r)),
        ];
      });

  /// Labour workers, needed to raise a wage payable. Loaded on demand.
  Future<List<WorkerOption>?> fetchWorkers() =>
      _orgList('Workers', 'workers', 'workers', WorkerOption.fromJson);

  Future<WorkerOption?> registerWorker({
    required String fullName,
    required String craftTrade,
    required String category,
    required String paymentBasis,
    required double wageRate,
    String? projectId,
    String? siteId,
    String phone = '',
    String emergencyContactName = '',
    String emergencyContactPhone = '',
  }) async {
    final cleanName = fullName.trim();
    final cleanTrade = craftTrade.trim();
    final cleanPhone = phone.trim();
    WorkerOption? created;

    final ok = await singleFlight(
      'register-worker|$cleanName|$cleanTrade|$cleanPhone',
      () => _write('register worker', (orgId) async {
        final data = await iris.send('POST', '/organizations/$orgId/workers', {
          'name': cleanName,
          'trade': cleanTrade,
          'category': category.trim(),
          'paymentBasis': paymentBasis.trim(),
          'wageRate': wageRate,
          if (paymentBasis.trim() == 'daily') 'dailyRate': wageRate,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
          if (cleanPhone.isNotEmpty) 'phone': cleanPhone,
          if (emergencyContactName.trim().isNotEmpty)
            'emergencyContactName': emergencyContactName.trim(),
          if (emergencyContactPhone.trim().isNotEmpty)
            'emergencyContactPhone': emergencyContactPhone.trim(),
        });
        if (data is Map) {
          final raw = data['worker'] is Map ? data['worker'] as Map : data;
          created = WorkerOption.fromJson(IrisApi.toColumns(raw));
        }
      }),
    );
    return ok ? created : null;
  }

  /// Updates an existing labour worker via `PATCH /organizations/{orgId}/workers/{workerId}`.
  Future<WorkerOption?> updateWorker({
    required String workerId,
    required String fullName,
    required String craftTrade,
    required String category,
    required String paymentBasis,
    required double wageRate,
    String? status,
    String? projectId,
    String? siteId,
    String phone = '',
    String emergencyContactName = '',
    String emergencyContactPhone = '',
  }) async {
    final cleanName = fullName.trim();
    final cleanTrade = craftTrade.trim();
    final cleanPhone = phone.trim();
    WorkerOption? updated;

    final ok = await singleFlight(
      'update-worker|$workerId',
      () => _write('update worker', (orgId) async {
        final payload = <String, dynamic>{
          'name': cleanName,
          'trade': cleanTrade,
          'category': category.trim(),
          'paymentBasis': paymentBasis.trim(),
          'wageRate': wageRate,
          if (paymentBasis.trim() == 'daily') 'dailyRate': wageRate,
          if (status != null && status.trim().isNotEmpty)
            'status': status.trim(),
          'projectId': (projectId != null && projectId.isNotEmpty)
              ? projectId
              : null,
          'siteId': (siteId != null && siteId.isNotEmpty) ? siteId : null,
          'phone': cleanPhone.isNotEmpty ? cleanPhone : null,
          'emergencyContactName': emergencyContactName.trim().isNotEmpty
              ? emergencyContactName.trim()
              : null,
          'emergencyContactPhone': emergencyContactPhone.trim().isNotEmpty
              ? emergencyContactPhone.trim()
              : null,
        };
        final data = await iris.send(
          'PATCH',
          '/organizations/$orgId/workers/$workerId',
          payload,
        );
        if (data is Map) {
          final raw = data['worker'] is Map ? data['worker'] as Map : data;
          updated = WorkerOption.fromJson(IrisApi.toColumns(raw));
        }
      }),
    );
    return ok ? updated : null;
  }

  Future<List<SiteExpense>?> fetchLiveSiteExpenses() =>
      _perSite('Site expenses', 'expenses', null, SiteExpense.fromJson);

  /// Today's attendance; the backend returns one day at a time.
  Future<List<AttendanceRecord>?> fetchLiveAttendance() => _perSite(
    'Attendance',
    'attendance',
    'attendance',
    AttendanceRecord.fromJson,
    {'date': DateTime.now().toIso8601String().split('T').first},
  );

  Future<List<ActivityRecord>?> fetchLiveActivities() =>
      _perSite('Activities', 'progress', 'activities', ActivityRecord.fromJson);

  Future<List<ProgressUpdate>?> fetchLiveProgressUpdates() => _perSite(
    'Progress updates',
    'progress',
    'progressUpdates',
    ProgressUpdate.fromJson,
  );

  Future<List<IssueRecord>?> fetchLiveIssues() =>
      _perSite('Issues', 'issues', 'issues', IssueRecord.fromJson);

  Future<List<InspectionRecord>?> fetchLiveInspections() => _perSite(
    'Field inspections',
    'inspections',
    'inspections',
    InspectionRecord.fromJson,
  );

  Future<List<RfiRecord>?> fetchLiveRfis() =>
      _perSite('RFIs', 'rfis', 'rfis', RfiRecord.fromJson);

  Future<List<ProjectArtifact>?> fetchLiveSitePhotos() =>
      _perSite('Site photos', 'photos', 'photos', ProjectArtifact.fromJson);

  Future<List<MaterialItem>?> fetchLiveMaterials() async {
    final rows = await _perSite<Map<String, dynamic>>(
      'Materials',
      'materials/catalog',
      'materials',
      (r) => r,
    );
    return rows
        ?.map(
          (r) => MaterialItem.fromJson({...r, 'quantity': r['current_stock']}),
        )
        .toList();
  }

  Future<List<DailyReportRecord>?> fetchLiveDailyReports() =>
      _read('Daily reports', (_) async {
        final sites = await (_siteLoad ?? fetchLiveSites());
        if (sites == null) {
          throw const UnknownFailure('Sites could not be loaded.');
        }
        final projects = await _names(_projectLoad);
        final rows = await _perScope('sites', sites, (site) async {
          final data = await iris.read('/sites/${site['id']}/daily-reports');
          // Backend GET returns `{ dailyReport: obj|null }` (singular for the
          // requested date). Older/list shapes may still send an array.
          List<dynamic> rawRows;
          if (data is List) {
            rawRows = data;
          } else if (data is Map) {
            final singular = data['dailyReport'] ?? data['daily_report'];
            if (singular == null &&
                !data.containsKey('dailyReport') &&
                !data.containsKey('daily_report')) {
              final listed =
                  data['reports'] ??
                  data['dailyReports'] ??
                  data['items'] ??
                  data['data'];
              if (listed is! List) {
                throw const UnknownFailure(
                  'The server sent an unexpected reply.',
                );
              }
              rawRows = listed;
            } else if (singular is Map) {
              rawRows = [singular];
            } else {
              rawRows = const [];
            }
          } else {
            throw const UnknownFailure('The server sent an unexpected reply.');
          }
          return [
            for (final r in rawRows)
              if (r is Map)
                _named(
                  {
                    ...IrisApi.toColumns(r),
                    'site_id': site['id'],
                    'project_id':
                        r['projectId'] ?? r['project_id'] ?? site['project_id'],
                  },
                  projects,
                  {'${site['id']}': '${site['name'] ?? ''}'},
                ),
          ];
        });
        return rows.map(DailyReportRecord.fromJson).toList();
      });

  Future<List<BudgetRecord>?> fetchLiveBudgets() => _unavailable(
    'Budgets',
    'Not loaded: requesting a budget from the backend can generate one.',
  );

  Future<List<ProjectArtifact>?> fetchLiveEstimates() => _perProject(
    'Estimates',
    'estimates',
    'estimates',
    ProjectArtifact.fromJson,
  );

  Future<List<ProjectArtifact>?> fetchLiveTakeoffs() =>
      _perProject('Takeoffs', 'takeoffs', 'takeoffs', ProjectArtifact.fromJson);

  Future<List<ProjectArtifact>?> fetchLiveDocuments() => _perProject(
    'Documents',
    'documents',
    'documents',
    ProjectArtifact.fromJson,
  );

  static const int maxDrawingFileBytes = 25 * 1024 * 1024;

  /// Detects real type from magic bytes (not the filename extension).
  ///
  /// Returns [detectedExt] / [mimeType] for the upload MIME + safe filename.
  /// A file named `.pdf` that is actually a JPEG is accepted as JPEG.
  static ({
    bool valid,
    String? error,
    String formatLabel,
    String detectedExt,
    String mimeType,
  })
  validateDrawingFileBytes(String fileName, List<int> bytes) {
    if (bytes.isEmpty) {
      return (
        valid: false,
        error: 'Selected file is empty. Please pick another file.',
        formatLabel: '',
        detectedExt: '',
        mimeType: '',
      );
    }
    if (bytes.length > maxDrawingFileBytes) {
      return (
        valid: false,
        error:
            'File is too large (${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). Maximum is 25 MB.',
        formatLabel: '',
        detectedExt: '',
        mimeType: '',
      );
    }

    final isPdf =
        bytes.length >= 5 &&
        bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46 && // F
        bytes[4] == 0x2D; // -
    if (isPdf) {
      return (
        valid: true,
        error: null,
        formatLabel: 'PDF',
        detectedExt: 'pdf',
        mimeType: 'application/pdf',
      );
    }

    final isPng =
        bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
    if (isPng) {
      return (
        valid: true,
        error: null,
        formatLabel: 'PNG',
        detectedExt: 'png',
        mimeType: 'image/png',
      );
    }

    final isJpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
    if (isJpeg) {
      return (
        valid: true,
        error: null,
        formatLabel: 'JPEG',
        detectedExt: 'jpeg',
        mimeType: 'image/jpeg',
      );
    }

    // WEBP: RIFF....WEBP
    final isWebp =
        bytes.length >= 12 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x45 && // E
        bytes[10] == 0x42 && // B
        bytes[11] == 0x50; // P
    if (isWebp) {
      return (
        valid: true,
        error: null,
        formatLabel: 'WEBP',
        detectedExt: 'webp',
        mimeType: 'image/webp',
      );
    }

    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    return (
      valid: false,
      error: ext.isEmpty
          ? 'Unsupported or corrupted file. Use PDF, PNG, JPG, JPEG, or WEBP.'
          : 'File content does not match a supported type (.$ext). '
                'Use a real PDF, PNG, JPG, JPEG, or WEBP file.',
      formatLabel: '',
      detectedExt: '',
      mimeType: '',
    );
  }

  static dio.DioMediaType _mediaTypeForFileName(String fileName) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    return switch (ext) {
      'pdf' => dio.DioMediaType('application', 'pdf'),
      'png' => dio.DioMediaType('image', 'png'),
      'jpg' || 'jpeg' => dio.DioMediaType('image', 'jpeg'),
      'webp' => dio.DioMediaType('image', 'webp'),
      'dwg' => dio.DioMediaType('application', 'acad'),
      'dxf' => dio.DioMediaType('application', 'dxf'),
      _ => dio.DioMediaType('application', 'octet-stream'),
    };
  }

  /// ASCII-safe multipart filename from the **detected** content type.
  static String safeMultipartFileName(String detectedExt) {
    final safeExt = switch (detectedExt.toLowerCase()) {
      'pdf' || 'png' || 'jpg' || 'jpeg' || 'webp' => detectedExt.toLowerCase(),
      _ => 'bin',
    };
    return 'drawing_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
  }

  /// Produces a lowercase hex SHA-256 digest of [bytes].
  /// Never returns mock/placeholder values such as `sha256-mock-hash`.
  static String computeDrawingFileChecksum(List<int> bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError('Cannot checksum an empty file.');
    }
    final digest = sha256.convert(bytes).toString();
    if (digest == 'sha256-mock-hash' ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
      throw StateError(
        'SHA-256 checksum generation produced an invalid digest.',
      );
    }
    return digest;
  }

  /// Maps storage/API failures to clear user-facing copy (no mock identifiers).
  static String mapDocumentUploadError(
    String? raw, {
    int? statusCode,
    String? code,
  }) {
    if (statusCode == 401) {
      return 'Your session has expired. Please sign in again and retry the upload.';
    }
    if (statusCode == 403) {
      return 'You do not have permission to upload drawings for this project.';
    }
    if (raw == null || raw.trim().isEmpty) {
      return 'Upload failed. Please check your connection and try again.';
    }
    final msg = raw.trim();
    final lower = msg.toLowerCase();
    final codeLower = (code ?? '').toLowerCase();

    // Server never received a real hash (or still saw sha256-mock-hash).
    if (lower.contains('sha256-mock-hash') || lower.contains('mock checksum')) {
      return 'Server rejected the upload: file checksum was missing or invalid. '
          'Remove the file, select it again, and retry.';
    }
    // Bytes on the server hashed differently than the client SHA-256.
    if (lower.contains('checksum mismatch') ||
        lower.contains('checksum does not match') ||
        codeLower.contains('checksum_mismatch')) {
      return 'Server rejected the upload: checksum mismatch between client and server. '
          'Reselect the file and retry.';
    }
    if (lower.contains('integrity check failed') ||
        (lower.contains('checksum') &&
            (lower.contains('fail') ||
                lower.contains('invalid') ||
                lower.contains('mismatch'))) ||
        codeLower.contains('checksum')) {
      return 'Server rejected the upload (file integrity / checksum). '
          'Reselect the file and retry.';
    }
    if (lower.contains('duplicate') ||
        lower.contains('already exists') ||
        lower.contains('already uploaded') ||
        statusCode == 409) {
      return 'This drawing file was already uploaded. Choose a different file or revision.';
    }
    if (lower.contains('too large') ||
        lower.contains('payload') ||
        lower.contains('file size') ||
        statusCode == 413) {
      return 'File is too large for the server. Use a file under 25 MB.';
    }
    if (lower.contains('unsupported') ||
        lower.contains('mime') ||
        lower.contains('content-type') ||
        lower.contains('file type')) {
      return 'Unsupported file type. Use PDF, PNG, JPG, JPEG, or WEBP.';
    }
    if (lower.contains('storage') ||
        lower.contains('bucket') ||
        lower.contains('object upload')) {
      return 'Could not store the drawing file. Please try again in a moment.';
    }
    if (lower.contains('permission') ||
        lower.contains('forbidden') ||
        lower.contains('not allowed')) {
      return 'You do not have permission to upload drawings for this project.';
    }
    if (lower.contains('unauthorized') || lower.contains('session')) {
      return 'Your session has expired. Please sign in again and retry the upload.';
    }
    if (lower.contains('network') ||
        lower.contains('timeout') ||
        lower.contains('connection') ||
        lower.contains('refused')) {
      return 'Network problem during upload. Check your connection and retry.';
    }
    if (lower.contains('could not be completed') ||
        lower.contains('unexpected reply')) {
      return 'Upload request failed. Remove the file, select it again, and retry.';
    }
    return msg;
  }

  /// Uploads a drawing/document with a real SHA-256 of [bytes].
  ///
  /// Contract with `POST /api/v1/projects/{id}/documents`:
  /// - Algorithm: SHA-256 over the **raw file bytes** (same buffer uploaded).
  /// - Encoding: lowercase hex (64 chars).
  /// - Field name: multipart `checksum` (also query + `X-File-SHA256` / `X-Checksum`).
  /// - File field name: `file`.
  /// - Production backend must recompute SHA-256 of received bytes, reject
  ///   mismatches / `sha256-mock-hash`, then persist storage + DB only on match.
  Future<ProjectArtifact?> uploadProjectDocument(
    String projectId, {
    required String title,
    required String documentNumber,
    required String category,
    required String revision,
    required String fileName,
    required List<int> bytes,
    String? siteId,
    String description = '',
    String? parentDocumentId,
    void Function(double progress)? onProgress,
  }) async {
    lastMutationError = null;
    final validation = validateDrawingFileBytes(fileName, bytes);
    if (!validation.valid) {
      lastMutationError = validation.error;
      return null;
    }

    // Same byte buffer is hashed and uploaded — no second read / substitution.
    final payload = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);

    late final String checksum;
    try {
      checksum = computeDrawingFileChecksum(payload);
    } catch (e, st) {
      debugPrint('[IRIS][upload] checksum failed: $e\n$st');
      lastMutationError = 'Could not compute a valid file checksum. Please reselect the file and try again.';
      return null;
    }

    try {
      // Safe name from detected content type (not the user/WhatsApp filename).
      final uploadName = safeMultipartFileName(validation.detectedExt);
      AppLogger.info(
        'ApiService',
        'Uploading "$fileName" as "$uploadName" (${payload.length} bytes, '
            'mime=${validation.mimeType}, sha256=${checksum.substring(0, 8)}...)',
      );

      // Multipart fields: real SHA-256 first (aliases for backends that use
      // different field names). Never send sha256-mock-hash.
      final metaFields = <String, String>{
        'checksum': checksum,
        'sha256': checksum,
        'fileChecksum': checksum,
        'file_sha256': checksum,
        'fileSize': '${payload.length}',
        'title': title.trim(),
        // Flutter + Next.js field aliases (backend accepts both).
        'documentNumber': documentNumber.trim(),
        'drawingNumber': documentNumber.trim(),
        'category': category.trim(),
        'discipline': category.trim(),
        'documentType': category.trim(),
        'revision': revision.trim(),
        'versionNo': revision.trim(),
        'sensitivity': 'standard',
        if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
        if (description.trim().isNotEmpty) 'description': description.trim(),
        if (parentDocumentId != null && parentDocumentId.isNotEmpty)
          'parentDocumentId': parentDocumentId,
      };

      if (metaFields['checksum'] != checksum ||
          metaFields['checksum'] == 'sha256-mock-hash' ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(metaFields['checksum']!)) {
        lastMutationError = 'Could not prepare a valid file checksum. Please reselect the file and try again.';
        return null;
      }

      AppLogger.info(
        'ApiService',
        'Upload prepared name=$uploadName mime=${validation.mimeType} '
            'byteLength=${payload.length} sha256=${checksum.substring(0, 8)}…',
      );

      // Production/web: hand-built multipart body (proxy-safe). Test fakes keep Dio.
      final Object? data;
      if (kIsWeb || iris.runtimeType == IrisApi) {
        data = await _uploadProjectDocumentHttp(
          projectId: projectId,
          checksum: checksum,
          uploadName: uploadName,
          mimeType: validation.mimeType,
          payload: payload,
          fields: metaFields,
          onProgress: onProgress,
        );
      } else {
        final formData = dio.FormData();
        for (final e in metaFields.entries) {
          formData.fields.add(MapEntry(e.key, e.value));
        }
        formData.files.add(
          MapEntry(
            'file',
            dio.MultipartFile.fromBytes(
              payload,
              filename: uploadName,
              contentType: _mediaTypeForFileName(uploadName),
            ),
          ),
        );
        data = await iris.uploadMultipart(
          '/projects/${Uri.encodeComponent(projectId)}/documents',
          formData,
          queryParameters: {'checksum': checksum},
          extraHeaders: {
            'X-File-SHA256': checksum,
            'X-Checksum': checksum,
            'X-Content-SHA256': checksum,
          },
          onSendProgress: (sent, total) {
            if (total > 0 && onProgress != null) {
              onProgress((sent / total).clamp(0.0, 1.0));
            }
          },
        );
      }

      if (data is Map) {
        final doc = data['document'] is Map ? data['document'] as Map : data;
        // Success only when the API returns a persisted document record.
        final parsed = ProjectArtifact.fromJson(IrisApi.toColumns(doc));
        if (parsed.id.isEmpty) {
          lastMutationError =
              'Upload did not return a confirmed document record.';
          return null;
        }
        return parsed;
      }
      lastMutationError = 'Upload did not return a confirmed document record.';
      return null;
    } on AppFailure catch (f) {
      AppLogger.error(
        'ApiService',
        'Document upload failed: ${f.statusCode} ${f.code ?? ''} ${f.message}',
      );
      lastMutationError = mapDocumentUploadError(
        f.message,
        statusCode: f.statusCode,
        code: f.code,
      );
      return null;
    } catch (e, st) {
      AppLogger.error('ApiService', 'Document upload crashed: $e\n$st');
      lastMutationError = mapDocumentUploadError('Document upload failed: $e');
      return null;
    }
  }

  /// Builds a raw `multipart/form-data` body so checksum text parts survive
  /// localhost Flutter proxies (browser FormData / Dio can drop fields).
  static Uint8List buildDrawingMultipartBody({
    required String boundary,
    required Map<String, String> fields,
    required String fileFieldName,
    required String fileName,
    required String mimeType,
    required Uint8List fileBytes,
  }) {
    final out = BytesBuilder(copy: false);
    void writeAscii(String s) => out.add(utf8.encode(s));

    for (final e in fields.entries) {
      writeAscii('--$boundary\r\n');
      writeAscii('Content-Disposition: form-data; name="${e.key}"\r\n\r\n');
      writeAscii('${e.value}\r\n');
    }

    writeAscii('--$boundary\r\n');
    writeAscii(
      'Content-Disposition: form-data; name="$fileFieldName"; '
      'filename="$fileName"\r\n',
    );
    writeAscii('Content-Type: $mimeType\r\n\r\n');
    out.add(fileBytes);
    writeAscii('\r\n--$boundary--\r\n');
    return out.toBytes();
  }

  /// Multipart upload with a hand-built body + checksum query/headers.
  Future<Object?> _uploadProjectDocumentHttp({
    required String projectId,
    required String checksum,
    required String uploadName,
    required String mimeType,
    required Uint8List payload,
    required Map<String, String> fields,
    void Function(double progress)? onProgress,
  }) async {
    final base = AppConfig.fromEnvironment().effectiveApiBaseUrl.replaceAll(
      RegExp(r'/+$'),
      '',
    );
    final uri = Uri.parse(
      '$base/api/v1/projects/${Uri.encodeComponent(projectId)}/documents',
    ).replace(queryParameters: {'checksum': checksum, 'sha256': checksum});

    final token =
        (hasSupabaseSession
            ? supabase.auth.currentSession?.accessToken
            : null) ??
        _authToken ??
        await _secureStorage.readAccessToken();

    final boundary =
        'iris-${DateTime.now().millisecondsSinceEpoch}-${math.Random().nextInt(0x7fffffff)}';
    final body = buildDrawingMultipartBody(
      boundary: boundary,
      fields: fields,
      fileFieldName: 'file',
      fileName: uploadName,
      mimeType: mimeType,
      fileBytes: payload,
    );

    // Prove checksum is literally in the wire body before sending.
    final bodyAsciiPrefix = utf8.decode(
      body.sublist(0, math.min(body.length, 2048)),
      allowMalformed: true,
    );
    if (!bodyAsciiPrefix.contains(checksum) ||
        !bodyAsciiPrefix.contains('name="checksum"')) {
      throw const UnknownFailure(
        'Could not embed file checksum in the upload body. Reselect the file and retry.',
        code: 'CHECKSUM_EMBED_FAILED',
      );
    }

    final request = http.Request('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json';
    request.headers['Content-Type'] = 'multipart/form-data; boundary=$boundary';
    request.headers['Content-Length'] = '${body.length}';
    if (!kIsWeb) {
      request.headers['X-IRIS-Client'] = 'mobile';
    }
    // Integrity backups if any hop drops multipart text fields.
    request.headers['X-File-SHA256'] = checksum;
    request.headers['X-Checksum'] = checksum;
    request.headers['X-Content-SHA256'] = checksum;
    request.bodyBytes = body;

    debugPrint(
      '[IRIS][upload] POST $uri fileBytes=${payload.length} bodyBytes=${body.length} '
      'checksum=${checksum.substring(0, 8)}... fields=${fields.keys.join(",")}',
    );
    AppLogger.info(
      'ApiService',
      'HTTP multipart upload → $uri '
          '(checksum=${checksum.substring(0, 8)}..., fields=${fields.keys.join(",")})',
    );

    final streamed = await request.send().timeout(const Duration(minutes: 2));
    onProgress?.call(1.0);
    final bodyText = await streamed.stream.bytesToString();
    final status = streamed.statusCode;

    Object? decoded;
    try {
      decoded = bodyText.isEmpty ? null : jsonDecode(bodyText);
    } catch (_) {
      decoded = null;
    }

    if (status < 200 || status >= 300) {
      String? serverMsg;
      String? serverCode;
      if (decoded is Map) {
        final err = decoded['error'];
        if (err is Map) {
          serverMsg = err['message']?.toString();
          serverCode = err['code']?.toString();
        }
        serverMsg ??= decoded['message']?.toString();
        serverCode ??= decoded['code']?.toString();
      }
      debugPrint(
        '[IRIS][upload] FAIL status=$status code=${serverCode ?? "-"} '
        'msg=${serverMsg ?? bodyText}',
      );
      AppLogger.error(
        'ApiService',
        'Upload HTTP $status code=${serverCode ?? "-"} msg=${serverMsg ?? bodyText}',
      );
      throw AppFailure.fromStatusCode(
        status,
        message: serverMsg ?? 'Upload failed ($status)',
        code: serverCode,
      );
    }

    if (decoded is Map && decoded.containsKey('data')) {
      return decoded['data'];
    }
    if (decoded is Map) {
      return decoded;
    }
    throw const UnknownFailure(
      'The server sent an unexpected reply.',
      code: 'UNEXPECTED_RESPONSE',
    );
  }

  /// Asks live `/api/v1/ai/query` to extract drawing metadata after upload.
  ///
  /// Never fabricates extraction results. On AI failure returns
  /// [DrawingAiVerification.failed] so the UI can require manual review.
  Future<DrawingAiVerification> verifyDrawingDocumentWithAi({
    required ProjectArtifact document,
    required String projectId,
    String? siteId,
  }) async {
    final prompt =
        '''
You are verifying an uploaded construction drawing sheet. Return ONLY compact JSON
(no markdown) with keys:
documentType, title, documentNumber, revision, discipline, ProjectHints, siteHints,
missingFields (array), possibleDuplicate (boolean), consistencyNotes, validationStatus
(one of: extracted, needs_manual_review, failed), confidence (0-1 number).
Use null for unknown values. Do not invent sheet numbers or titles.

Known upload metadata (may be incomplete):
title=${document.title}
documentNumber=${document.documentNumber}
revision=${document.revision}
discipline=${document.category}
fileName=${document.fileName}
status=${document.status}
''';
    final result = await queryIrisAi(
      message: prompt,
      projectId: projectId,
      siteId: siteId,
      module: 'documents',
    );
    if (result.error != null || result.answer.trim().isEmpty) {
      return DrawingAiVerification.failed(
        result.error ?? 'IRIS AI returned no extraction result.',
      );
    }
    return DrawingAiVerification.parse(result.answer);
  }

  /// Resolves the authenticated download/preview URL for a [ProjectArtifact],
  /// falling back to `GET /api/v1/projects/{projectId}/documents/{id}/download`.
  String documentDownloadUrl(ProjectArtifact doc) {
    final raw = doc.fileUrl.trim();
    final base = AppConfig.fromEnvironment().effectiveApiBaseUrl.replaceAll(
      RegExp(r'/+$'),
      '',
    );
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    if (raw.startsWith('/')) {
      return '$base$raw';
    }
    if (doc.projectId.isNotEmpty && doc.id.isNotEmpty) {
      return '$base/api/v1/projects/${Uri.encodeComponent(doc.projectId)}/documents/${Uri.encodeComponent(doc.id)}/download';
    }
    return '';
  }

  /// Fetches a single Project document's latest metadata from
  /// `GET /api/v1/projects/{projectId}/documents/{documentId}`.
  Future<ProjectArtifact?> fetchProjectDocumentDetail(
    String projectId,
    String documentId,
  ) async {
    lastMutationError = null;
    try {
      final data = await iris.read(
        '/projects/${Uri.encodeComponent(projectId)}/documents/${Uri.encodeComponent(documentId)}',
      );
      if (data is Map) {
        final doc = data['document'] is Map ? data['document'] as Map : data;
        return ProjectArtifact.fromJson(IrisApi.toColumns(doc));
      }
      return null;
    } on AppFailure catch (f) {
      lastMutationError = f.message;
      return null;
    } catch (e) {
      lastMutationError = 'Failed to fetch document details: $e';
      return null;
    }
  }

  /// Deletes a Project document via
  /// `DELETE /api/v1/projects/{projectId}/documents/{documentId}`.
  Future<bool> deleteProjectDocument(
    String projectId,
    String documentId,
  ) async {
    lastMutationError = null;
    try {
      await iris.send(
        'DELETE',
        '/projects/${Uri.encodeComponent(projectId)}/documents/${Uri.encodeComponent(documentId)}',
      );
      return true;
    } on AppFailure catch (f) {
      lastMutationError = f.message;
      return false;
    } catch (e) {
      lastMutationError = 'Failed to delete document: $e';
      return false;
    }
  }

  Future<List<BoqItemRecord>?> fetchLiveBoqItems(List<String> projectIds) =>
      _perProject(
        'BOQ items',
        'boq',
        'boqItems',
        BoqItemRecord.fromJson,
        projectIds,
      );

  /// The newest [auditLogWindow] entries.
  Future<List<AuditLogItem>?> fetchLiveAuditLogs() {
    _auditCount = null;
    return _read('Audit logs', (orgId) async {
      final rows = await iris.list(
        '/organizations/$orgId/audit-logs',
        'entries',
        const {'limit': '$auditLogWindow'},
      );
      // Only a short page tells how many entries there are in all.
      if (rows.length < auditLogWindow) _auditCount = rows.length;
      return [
        for (final r in rows)
          AuditLogItem.fromJson({
            ...r,
            'details': r['after'] ?? r['after_json'],
          }),
      ];
    });
  }

  /// Exact number of audit entries, or null when the API cannot tell.
  Future<int?> fetchAuditLogCount() async => _auditCount;

  // Invitations API cache, deduplication & 429 rate-limit backoff state
  static const Duration _invitationsCacheTtl = Duration(seconds: 60);
  static const String _prefInvitationsCooldownKey =
      'iris_invitations_rate_limit_until';
  Future<List<TeamInvitation>?>? _inFlightInvitations;
  List<TeamInvitation>? _cachedInvitations;
  String? _invitationsCachedOrgId;
  DateTime? _invitationsLastFetchedAt;
  DateTime? _invitationsRateLimitedUntil;
  bool _invitationsCooldownLoaded = false;
  int _invitationsBackoffAttempt = 0;

  void _invalidateInvitationsCache() {
    _invitationsLastFetchedAt = null;
  }

  Future<void> _ensureInvitationsCooldownLoaded() async {
    if (_invitationsCooldownLoaded) return;
    _invitationsCooldownLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_prefInvitationsCooldownKey);
      if (ms != null) {
        final dt = DateTime.fromMillisecondsSinceEpoch(ms);
        if (dt.isAfter(DateTime.now())) {
          _invitationsRateLimitedUntil = dt;
        } else {
          await prefs.remove(_prefInvitationsCooldownKey);
        }
      }
    } catch (_) {}
  }

  void _recordInvitationsRateLimit(RateLimitFailure f) {
    final expSeconds = math.min(
      300,
      15 * math.pow(2, _invitationsBackoffAttempt).toInt(),
    );
    final waitSeconds = f.retryAfterSeconds != null && f.retryAfterSeconds! > 0
        ? math.min(f.retryAfterSeconds!, 3600)
        : expSeconds;
    final until = DateTime.now().add(Duration(seconds: waitSeconds));
    _invitationsRateLimitedUntil = until;
    _invitationsBackoffAttempt = math.min(_invitationsBackoffAttempt + 1, 6);
    SharedPreferences.getInstance()
        .then((prefs) {
          prefs.setInt(
            _prefInvitationsCooldownKey,
            until.millisecondsSinceEpoch,
          );
        })
        .catchError((_) {});
  }

  String _formatInvitationsCooldown() {
    final until = _invitationsRateLimitedUntil;
    if (until == null) {
      return 'Server rate limit active. Please wait a moment and try again.';
    }
    final remaining = until.difference(DateTime.now()).inSeconds;
    if (remaining <= 0) {
      return 'Server rate limit active. Please wait a moment and try again.';
    }
    if (remaining >= 60) {
      final mins = (remaining / 60).ceil();
      return 'Server rate limit active. Please wait $mins minute${mins == 1 ? '' : 's'} before trying again.';
    }
    return 'Server rate limit active. Please wait $remaining seconds before trying again.';
  }

  void _resetInvitationsState() {
    _inFlightInvitations = null;
    _cachedInvitations = null;
    _invitationsCachedOrgId = null;
    _invitationsLastFetchedAt = null;
    _invitationsRateLimitedUntil = null;
    _invitationsBackoffAttempt = 0;
  }

  Future<List<TeamInvitation>?> fetchLiveInvitations({bool force = false}) {
    final running = _inFlightInvitations;
    if (running != null) return running;

    final future = _fetchInvitationsWithBackoff(force: force);
    _inFlightInvitations = future;
    return future.whenComplete(() {
      if (identical(_inFlightInvitations, future)) {
        _inFlightInvitations = null;
      }
    });
  }

  Future<List<TeamInvitation>?> _fetchInvitationsWithBackoff({
    bool force = false,
  }) async {
    final orgId = await resolveOrganizationId();
    if (orgId == null) return null;

    if (_invitationsCachedOrgId != orgId) {
      _cachedInvitations = null;
      _invitationsCachedOrgId = orgId;
      _invitationsLastFetchedAt = null;
      _invitationsRateLimitedUntil = null;
      _invitationsBackoffAttempt = 0;
    }

    final now = DateTime.now();
    await _ensureInvitationsCooldownLoaded();

    // Respect active HTTP 429 Retry-After / exponential backoff cooldown
    if (_invitationsRateLimitedUntil != null &&
        now.isBefore(_invitationsRateLimitedUntil!)) {
      readErrors.remove('Invitations');
      return _cachedInvitations ?? <TeamInvitation>[];
    }

    // Return cached invitations if within TTL and not forced
    if (!force &&
        _cachedInvitations != null &&
        _invitationsLastFetchedAt != null &&
        now.difference(_invitationsLastFetchedAt!) < _invitationsCacheTtl) {
      readErrors.remove('Invitations');
      return _cachedInvitations;
    }

    try {
      final rows = await iris.list(
        '/organizations/$orgId/invitations',
        'invitations',
      );
      final list = [
        for (final r in rows)
          TeamInvitation.fromJson({
            ...r,
            'target_role': r['role'] ?? r['target_role'],
            'delivery': r['delivery_status'] ?? r['delivery'],
          }),
      ];
      _cachedInvitations = list;
      _invitationsCachedOrgId = orgId;
      _invitationsLastFetchedAt = DateTime.now();
      _invitationsRateLimitedUntil = null;
      _invitationsBackoffAttempt = 0;
      readErrors.remove('Invitations');
      return list;
    } on RateLimitFailure catch (f) {
      _recordInvitationsRateLimit(f);
      AppLogger.warn(
        'ApiService',
        'Invitations rate-limited (429). Cooldown until $_invitationsRateLimitedUntil.',
      );
      readErrors.remove('Invitations');
      return _cachedInvitations ?? <TeamInvitation>[];
    } on AppFailure catch (f) {
      AppLogger.warn(
        'ApiService',
        'Invitations read failed (${f.statusCode} ${f.code})',
      );
      if (_cachedInvitations != null) {
        readErrors.remove('Invitations');
        return _cachedInvitations;
      }
      readErrors['Invitations'] = f.message;
      return null;
    } catch (e) {
      AppLogger.warn('ApiService', 'Invitations read failed: $e');
      if (_cachedInvitations != null) {
        readErrors.remove('Invitations');
        return _cachedInvitations;
      }
      readErrors['Invitations'] = 'The data could not be read.';
      return null;
    }
  }

  // =========================================================================
  // MUTATIONS — through the Next.js API. `true` only when it confirms.
  // =========================================================================

  final Map<String, Future<bool>> _pendingWrites = {};

  /// Runs [write] once for [key]; a repeat while it is running (a double tap
  /// or an overlapping retry) shares the same outcome.
  Future<bool> singleFlight(String key, Future<bool> Function() write) {
    final running = _pendingWrites[key];
    if (running != null) return running;
    final future = write();
    _pendingWrites[key] = future;
    return future.whenComplete(() {
      _pendingWrites.remove(key);
    });
  }

  Future<bool> _write(
    String label,
    Future<void> Function(String orgId) run,
  ) async {
    lastMutationError = null;
    lastMutationUnconfirmed = false;
    try {
      final orgId = await resolveOrganizationId();
      if (orgId == null) {
        lastMutationError =
            'Sign in with an organization account to save changes.';
        return false;
      }
      await run(orgId);
      return true;
    } on InvalidWrite catch (e) {
      lastMutationError = e.message;
    } on RateLimitFailure catch (f) {
      AppLogger.warn(
        'ApiService',
        '$label rate-limited (${f.statusCode} ${f.code})',
      );
      _recordInvitationsRateLimit(f);
      lastMutationError = _formatInvitationsCooldown();
    } on AppFailure catch (f) {
      AppLogger.warn('ApiService', '$label failed (${f.statusCode} ${f.code})');
      if (f is NetworkFailure ||
          f is ServerFailure ||
          f.code == 'UNEXPECTED_RESPONSE') {
        // The change may have been made before the reply was lost.
        lastMutationUnconfirmed = true;
        lastMutationError = 'No confirmation from the server. Check your connection and refresh before trying again.';
      } else {
        lastMutationError = f.message;
      }
    }
    return false;
  }

  /// For actions the backend has no route for.
  Future<bool> _unsupported(String message) async {
    lastMutationUnconfirmed = false;
    lastMutationError = message;
    return false;
  }

  Future<bool> _post(
    String key,
    String label,
    String Function(String orgId) path,
    Map<String, dynamic> Function(String orgId) body,
  ) => singleFlight(
    key,
    () => _write(label, (orgId) async {
      await iris.send('POST', path(orgId), body(orgId));
    }),
  );

  Future<bool> createLiveProject(Project project) => _post(
    'Project|${project.name}|${project.location}|${project.contractValue}',
    'create Project',
    (_) => '/projects',
    (orgId) => ApiBodies.project(project, organizationId: orgId),
  );

  Future<bool> updateLiveProject(Project project) =>
      _write('update Project', (_) async {
        await iris.send(
          'PATCH',
          '/projects/${Uri.encodeComponent(project.id)}',
          ApiBodies.projectUpdate(project),
        );
      });

  /// The backend archives the Project.
  Future<bool> deleteLiveProject(String id) =>
      _write('archive Project', (_) async {
        await iris.send('DELETE', '/projects/${Uri.encodeComponent(id)}');
      });

  Future<bool> createLiveSite(SiteItem site) => _post(
    'site|${site.projectId}|${site.name}|${site.location}',
    'create site',
    (_) => '/projects/${Uri.encodeComponent(site.projectId)}/sites',
    (_) => ApiBodies.site(site),
  );

  Future<bool> updateLiveSite(String id, Map<String, dynamic> updates) =>
      _write('update site', (_) async {
        await iris.send(
          'PATCH',
          '/sites/${Uri.encodeComponent(id)}',
          ApiBodies.siteUpdate(updates),
        );
      });

  Future<bool> deleteLiveSite(String id) =>
      _unsupported('Sites cannot be deleted. Mark the site inactive instead.');

  Future<bool> createLiveClientInvoice(ClientInvoice invoice) => _post(
    'invoice|${invoice.projectId}|${invoice.clientName}|${invoice.amount}',
    'create client invoice',
    (orgId) => '/organizations/$orgId/client-invoices',
    (_) => ApiBodies.clientInvoice(invoice),
  );

  Future<bool> updateLiveClientInvoiceStatus(
    String id,
    String status, {
    double? paidAmount,
  }) => _unsupported('Record invoice payments in the web console.');

  Future<bool> createLiveSupplierBill(SupplierBill bill) => _post(
    'supplier-bill|${bill.vendorId}|${bill.billNumber}|${bill.totalAmount}',
    'record supplier bill',
    (orgId) => '/organizations/$orgId/supplier-bills',
    (_) => ApiBodies.supplierBill(bill),
  );

  Future<bool> createLivePettyCashEntry(PettyCashEntry entry) => _post(
    'petty-cash|${entry.projectId}|${entry.siteId}|${entry.normalizedType}|${entry.title}|${entry.amount}',
    'record float entry',
    (orgId) => '/organizations/$orgId/petty-cash',
    (_) => ApiBodies.pettyCashEntry(entry),
  );

  Future<bool> createLivePayment(PaymentRecord payment) => _post(
    'payment|${payment.targetType}|${payment.targetId}|${payment.amount}',
    'record payment',
    (orgId) => '/organizations/$orgId/payments',
    (_) => ApiBodies.paymentRecord(payment),
  );

  Future<bool> createLivePurchaseOrder(ProcurementItem item) => _post(
    'po|${item.projectId}|${item.vendorId}|${item.title}|${item.amount}',
    'create purchase order',
    (orgId) => '/organizations/$orgId/purchase-orders',
    (_) => ApiBodies.purchaseOrder(item),
  );

  /// Only the steps the backend exposes: submit a draft, or close an order.
  Future<bool> updateLivePurchaseOrderStatus(String id, String status) {
    final action = switch (DbStatus.value(status, DbStatus.purchaseOrders)) {
      'submitted' => 'submit',
      'closed' => 'close',
      _ => null,
    };
    if (action == null) {
      return _unsupported(
        'Approve or reject purchase orders in the web console.',
      );
    }
    return _write('$action purchase order', (orgId) async {
      await iris.send(
        'POST',
        '/organizations/$orgId/purchase-orders/${Uri.encodeComponent(id)}/$action',
        {},
      );
    });
  }

  Future<bool> createLiveVendor(VendorItem vendor) => _post(
    'vendor|${vendor.name}|${vendor.gstin}',
    'create vendor',
    (orgId) => '/organizations/$orgId/vendors',
    (_) => ApiBodies.vendor(vendor),
  );

  Future<bool> deleteLiveVendor(String id) => _unsupported(
    'Vendors cannot be deleted. Set the vendor inactive in the web console.',
  );

  Future<bool> createLiveWagePayable(WagePayable payable) => _post(
    'wage|${payable.workerId}|${payable.periodStart}|${payable.periodEnd}',
    'create wage payable',
    (orgId) => '/organizations/$orgId/wage-payables',
    (_) => ApiBodies.wagePayable(payable),
  );

  Future<bool> createLiveClaim(ClaimItem claim) => _post(
    'claim|${claim.projectId}|${claim.vendorId}|${claim.title}|${claim.amount}',
    'create claim',
    (orgId) => '/organizations/$orgId/subcontractor-claims',
    (_) => ApiBodies.claim(claim),
  );

  /// Maps UI/legacy attendance status labels onto the API enum.
  static String mapAttendanceStatus(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'absent':
        return 'absent';
      case 'half':
      case 'half_day':
      case 'half-day':
        return 'half_day';
      case 'leave':
      case 'on leave':
        return 'leave';
      case 'overtime':
      case 'ot':
      case 'present':
      default:
        return 'present';
    }
  }

  Future<bool> recordSiteHeadcount(
    String siteId, {
    required String trade,
    required int workerCount,
    required double hours,
    required String date,
    String projectId = '',
    String workerName = '',
    String contractor = '',
    String shift = '',
    String remarks = '',
    String status = 'present',
  }) => _post(
    'attendance|$siteId|$date|$trade|${contractor.trim()}|$workerCount|$hours',
    'record headcount',
    (_) => '/sites/${Uri.encodeComponent(siteId)}/attendance',
    (orgId) => {
      'organizationId': orgId,
      if (projectId.isNotEmpty) 'projectId': projectId,
      'trade': trade.trim(),
      // Backend reads `count` (web QuickCapture). `workerCount` alone was ignored → always 1.
      'count': workerCount,
      'hours': hours,
      'date': date,
      'status': mapAttendanceStatus(status),
      if (workerName.trim().isNotEmpty) 'workerName': workerName.trim(),
      if (contractor.trim().isNotEmpty) 'contractor': contractor.trim(),
      if (shift.trim().isNotEmpty) 'shift': shift.trim(),
      if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
    },
  );

  Future<bool> updateSiteHeadcount(
    String siteId,
    String recordId, {
    required String trade,
    required int workerCount,
    required double hours,
    required String date,
    String contractor = '',
    String shift = '',
    String remarks = '',
    String workerName = '',
    String status = 'present',
  }) => _write('update headcount', (_) async {
    await iris.send(
      'PATCH',
      '/sites/${Uri.encodeComponent(siteId)}/attendance/${Uri.encodeComponent(recordId)}',
      {
        'trade': trade.trim(),
        'count': workerCount,
        'hours': hours,
        'date': date,
        'status': mapAttendanceStatus(status),
        if (workerName.trim().isNotEmpty) 'workerName': workerName.trim(),
        if (contractor.trim().isNotEmpty) 'contractor': contractor.trim(),
        if (shift.trim().isNotEmpty) 'shift': shift.trim(),
        if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
      },
    );
  });

  Future<bool> deleteSiteHeadcount(
    String siteId,
    String recordId,
  ) => _write('delete headcount', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/attendance/${Uri.encodeComponent(recordId)}',
      const {},
    );
  });

  Future<bool> recordSiteProgress(
    String siteId, {
    required String activityId,
    required String activityName,
    required double quantity,
    double? progressPercent,
    required String unit,
    String remarks = '',
    String? projectId,
  }) => _post(
    'progress|$siteId|$activityId|$quantity|${progressPercent ?? ''}',
    'record progress update',
    (_) => '/sites/${Uri.encodeComponent(siteId)}/progress',
    (orgId) => {
      'organizationId': orgId,
      if (activityId.isNotEmpty) 'activityId': activityId,
      if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
      'activityName': activityName.trim(),
      'quantity': quantity,
      // Backend field is `percentComplete` (web QuickCapture).
      'percentComplete': ?progressPercent,
      if (unit.trim().isNotEmpty) 'unit': unit.trim(),
      // Backend field is `note`.
      if (remarks.trim().isNotEmpty) 'note': remarks.trim(),
    },
  );

  /// Uploads a delivery photo or note to the authorized site photos endpoint
  /// and returns the confirmed server reference (`id` and/or `url`).
  Future<({String id, String url})?> uploadSiteMaterialAttachment(
    String siteId, {
    required String fileName,
    required List<int> bytes,
    String? projectId,
    String category = 'delivery',
    String? title,
    String? caption,
    double? latitude,
    double? longitude,
    double? gpsAccuracyMeters,
    double? distanceMeters,
    String? sha256Hex,
    String? verificationStatus,
    bool? isMockLocation,
    DateTime? capturedAt,
    String? clientEventId,
    void Function(double progress)? onProgress,
  }) async {
    lastMutationError = null;
    final validation = validateDrawingFileBytes(fileName, bytes);
    if (!validation.valid) {
      lastMutationError = validation.error;
      return null;
    }
    try {
      final allowedCategories = const {
        'general',
        'delivery',
        'defect',
        'safety',
        'work_progress',
      };
      final safeCategory = allowedCategories.contains(category)
          ? category
          : 'general';
      final stamp = (capturedAt ?? DateTime.now().toUtc()).toIso8601String();
      final eventId = (clientEventId == null || clientEventId.isEmpty)
          ? generateUuidV4()
          : clientEventId;
      final formData = dio.FormData.fromMap({
        'file': dio.MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: _mediaTypeForFileName(fileName),
        ),
        'category': safeCategory,
        'title': (title == null || title.trim().isEmpty)
            ? 'Site Photo'
            : title.trim(),
        if (caption != null && caption.trim().isNotEmpty)
          'caption': caption.trim(),
        'capturedAt': stamp,
        'captured_at': stamp,
        'clientEventId': eventId,
        'client_event_id': eventId,
        'latitude': ?latitude,
        'longitude': ?longitude,
        'gpsAccuracyMeters': ?gpsAccuracyMeters,
        'distanceMeters': ?distanceMeters,
        if (sha256Hex != null && sha256Hex.isNotEmpty) 'sha256': sha256Hex,
        if (verificationStatus != null && verificationStatus.isNotEmpty)
          'verificationStatus': verificationStatus,
        'isMockLocation': ?isMockLocation,
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        if ((_currentUser?.organizationId ?? '').isNotEmpty)
          'organizationId': _currentUser!.organizationId,
      });
      final data = await iris.uploadMultipart(
        '/sites/${Uri.encodeComponent(siteId)}/photos',
        formData,
        extraHeaders: {
          'x-client-event-id': eventId,
          'Idempotency-Key': eventId,
        },
        onSendProgress: (sent, total) {
          if (total > 0 && onProgress != null) {
            onProgress((sent / total).clamp(0.0, 1.0));
          }
        },
      );
      if (data is Map) {
        final photo = data['photo'] is Map ? data['photo'] as Map : data;
        final id =
            (photo['id'] ?? photo['photoId'] ?? photo['documentId'] ?? '')
                .toString()
                .trim();
        final url =
            (photo['url'] ??
                    photo['publicUrl'] ??
                    photo['fileUrl'] ??
                    photo['storagePath'] ??
                    '')
                .toString()
                .trim();
        if (id.isNotEmpty || url.isNotEmpty) {
          return (id: id, url: url);
        }
      }
      lastMutationError =
          'Upload did not return a confirmed document reference.';
      return null;
    } on AppFailure catch (f) {
      lastMutationError = f.message;
      return null;
    } catch (e) {
      lastMutationError = 'Attachment upload failed: $e';
      return null;
    }
  }

  /// API enum: receive | consume | adjust | return.
  static String mapMaterialTransactionType(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'received':
      case 'receive':
      case 'in':
        return 'receive';
      case 'issued':
      case 'issue':
      case 'consume':
      case 'consumed':
      case 'out':
        return 'consume';
      case 'returned':
      case 'return':
        return 'return';
      case 'wasted':
      case 'waste':
      case 'adjust':
      case 'adjustment':
        return 'adjust';
      default:
        return raw.trim().toLowerCase();
    }
  }

  /// API enum: materials | transport | tools | fuel | miscellaneous.
  static String mapExpenseCategory(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'materials':
      case 'material':
      case 'labour':
      case 'labor':
        return 'materials';
      case 'transport':
      case 'freight':
      case 'haulage':
        return 'transport';
      case 'tools':
      case 'equipment':
        return 'tools';
      case 'fuel':
      case 'diesel':
        return 'fuel';
      case 'food':
      case 'misc':
      case 'miscellaneous':
      case 'other':
      default:
        return 'miscellaneous';
    }
  }

  Future<bool> recordSiteMaterialTransaction(
    String siteId, {
    required String materialId,
    required String materialName,
    required double quantity,
    required String unit,
    required String transactionType,
    String remarks = '',
    String reference = '',
    String reason = '',
    String attachmentId = '',
    String attachmentUrl = '',
    String? projectId,
  }) {
    final mappedType = mapMaterialTransactionType(transactionType);
    final adjustReason = reason.trim().isNotEmpty
        ? reason.trim()
        : (mappedType == 'adjust' && remarks.trim().isNotEmpty
              ? remarks.trim()
              : '');
    return _post(
      'material-tx|$siteId|$materialId|$mappedType|$quantity|${reference.trim()}',
      'record material transaction',
      (_) => '/sites/${Uri.encodeComponent(siteId)}/materials',
      (orgId) => {
        'organizationId': orgId,
        if (materialId.isNotEmpty) 'materialId': materialId,
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        'materialName': materialName.trim(),
        'quantity': quantity,
        'unit': unit.trim(),
        'transactionType': mappedType,
        if (reference.trim().isNotEmpty) 'reference': reference.trim(),
        if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
        if (adjustReason.isNotEmpty) 'reason': adjustReason,
        if (attachmentId.isNotEmpty) ...{
          'attachmentId': attachmentId,
          'photoId': attachmentId,
        },
        if (attachmentUrl.isNotEmpty) 'attachmentUrl': attachmentUrl,
      },
    );
  }

  Future<bool> recordSiteExpense(
    String siteId, {
    required String category,
    required double amount,
    required String expenseDate,
    required String description,
    String? projectId,
    String paymentMode = '',
    String paidTo = '',
    String receiptId = '',
    String receiptUrl = '',
  }) {
    final mappedCategory = mapExpenseCategory(category);
    return _post(
      'site-expense|$siteId|$mappedCategory|$amount|$expenseDate|${description.trim()}',
      'record field expense',
      (_) => '/sites/${Uri.encodeComponent(siteId)}/expenses',
      (orgId) => {
        'organizationId': orgId,
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        'category': mappedCategory,
        'amount': amount,
        'currency': 'INR',
        'expenseDate': expenseDate,
        'description': description.trim(),
        if (paymentMode.trim().isNotEmpty) 'paymentMode': paymentMode.trim(),
        if (paidTo.trim().isNotEmpty) 'paidTo': paidTo.trim(),
        if (receiptId.isNotEmpty) 'receiptId': receiptId,
        if (receiptUrl.isNotEmpty) 'receiptUrl': receiptUrl,
      },
    );
  }

  Future<bool> updateSiteExpense(
    String siteId,
    String expenseId, {
    required String category,
    required double amount,
    required String expenseDate,
    required String description,
    String paymentMode = '',
    String paidTo = '',
  }) => _write('update field expense', (_) async {
    await iris.send(
      'PATCH',
      '/sites/${Uri.encodeComponent(siteId)}/expenses/${Uri.encodeComponent(expenseId)}',
      {
        'category': mapExpenseCategory(category),
        'amount': amount,
        'expenseDate': expenseDate,
        'description': description.trim(),
        if (paymentMode.trim().isNotEmpty) 'paymentMode': paymentMode.trim(),
        if (paidTo.trim().isNotEmpty) 'paidTo': paidTo.trim(),
      },
    );
  });

  Future<bool> approveSiteExpense(
    String siteId,
    String expenseId, {
    required bool approve,
    String notes = '',
  }) => _write(approve ? 'approve field expense' : 'reject field expense', (
    _,
  ) async {
    await iris.send(
      'POST',
      '/sites/${Uri.encodeComponent(siteId)}/expenses/${Uri.encodeComponent(expenseId)}/approve',
      {
        'status': approve ? 'approved' : 'rejected',
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  });

  Future<bool> settleSiteExpense(
    String siteId,
    String expenseId,
  ) => _write('settle field expense', (_) async {
    await iris.send(
      'POST',
      '/sites/${Uri.encodeComponent(siteId)}/expenses/${Uri.encodeComponent(expenseId)}/settle',
      const {},
    );
  });

  Future<bool> deleteSiteExpense(
    String siteId,
    String expenseId,
  ) => _write('delete field expense', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/expenses/${Uri.encodeComponent(expenseId)}',
      const {},
    );
  });

  Future<bool> recordSiteIssue(
    String siteId, {
    required String category,
    required String title,
    required String description,
    required String severity,
    String status = 'open',
    String location = '',
    String peopleInvolved = '',
    String actionTaken = '',
    String? occurredAt,
  }) => _post(
    'site-issue|$siteId|$category|$title|$severity',
    'report safety issue',
    (_) => '/sites/${Uri.encodeComponent(siteId)}/issues',
    (orgId) => {
      'organizationId': orgId,
      'category': category.trim(),
      'title': title.trim(),
      'description': description.trim(),
      'severity': severity.toLowerCase(),
      'status': status.trim().toLowerCase(),
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (peopleInvolved.trim().isNotEmpty)
        'peopleInvolved': peopleInvolved.trim(),
      if (actionTaken.trim().isNotEmpty) 'actionTaken': actionTaken.trim(),
      if (occurredAt != null && occurredAt.isNotEmpty) 'occurredAt': occurredAt,
    },
  );

  Future<bool> updateSiteIssueStatus(
    String siteId,
    String issueId, {
    required String status,
    String actionTaken = '',
  }) => _write('update issue status', (_) async {
    await iris.send(
      'PATCH',
      '/sites/${Uri.encodeComponent(siteId)}/issues/${Uri.encodeComponent(issueId)}',
      {
        'status': status.trim().toLowerCase(),
        if (actionTaken.trim().isNotEmpty) 'actionTaken': actionTaken.trim(),
      },
    );
  });

  Future<bool> deleteSiteIssue(
    String siteId,
    String issueId,
  ) => _write('delete safety issue', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/issues/${Uri.encodeComponent(issueId)}',
      const {},
    );
  });

  /// Maps UI result labels onto API: passed | failed | conditional.
  static String mapInspectionResult(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'pass':
      case 'passed':
      case 'ok':
        return 'passed';
      case 'fail':
      case 'failed':
      case 'failing':
        return 'failed';
      case 'na':
      case 'n/a':
      case 'conditional':
      case 'partial':
        return 'conditional';
      default:
        return raw.trim().toLowerCase();
    }
  }

  Future<bool> recordSiteInspection(
    String siteId, {
    required String category,
    required String result,
    required String observations,
    String correctiveAction = '',
    String? projectId,
    String area = '',
    String inspector = '',
    List<Map<String, String>> checklist = const [],
  }) => _post(
    'site-inspection|$siteId|$category|$result|${observations.trim()}',
    'record field inspection',
    (_) => '/sites/${Uri.encodeComponent(siteId)}/inspections',
    (orgId) => {
      'organizationId': orgId,
      if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
      // Backend requires `inspectionType` (web QuickCapture).
      'inspectionType': category.trim(),
      'category': category.trim(),
      'result': mapInspectionResult(result),
      // Backend field is `notes`.
      'notes': observations.trim(),
      if (observations.trim().isNotEmpty) 'observations': observations.trim(),
      if (correctiveAction.trim().isNotEmpty)
        'correctiveAction': correctiveAction.trim(),
      if (area.trim().isNotEmpty) 'area': area.trim(),
      if (inspector.trim().isNotEmpty) 'inspector': inspector.trim(),
      if (checklist.isNotEmpty) 'checklist': checklist,
    },
  );

  Future<bool> updateSiteInspection(
    String siteId,
    String inspectionId, {
    required String category,
    required String result,
    required String observations,
    String correctiveAction = '',
    String area = '',
  }) => _write('update field inspection', (_) async {
    await iris.send(
      'PATCH',
      '/sites/${Uri.encodeComponent(siteId)}/inspections/${Uri.encodeComponent(inspectionId)}',
      {
        'inspectionType': category.trim(),
        'category': category.trim(),
        'result': mapInspectionResult(result),
        'notes': observations.trim(),
        if (correctiveAction.trim().isNotEmpty)
          'correctiveAction': correctiveAction.trim(),
        if (area.trim().isNotEmpty) 'area': area.trim(),
      },
    );
  });

  Future<bool> deleteSiteInspection(
    String siteId,
    String inspectionId,
  ) => _write('delete field inspection', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/inspections/${Uri.encodeComponent(inspectionId)}',
      const {},
    );
  });

  Future<bool> updateSiteProgress(
    String siteId,
    String updateId, {
    required String activityId,
    required String activityName,
    required double quantity,
    double? progressPercent,
    required String unit,
    String remarks = '',
  }) => _write('update progress', (_) async {
    await iris.send(
      'PATCH',
      '/sites/${Uri.encodeComponent(siteId)}/progress/${Uri.encodeComponent(updateId)}',
      {
        if (activityId.isNotEmpty) 'activityId': activityId,
        'activityName': activityName.trim(),
        'quantity': quantity,
        'percentComplete': ?progressPercent,
        if (unit.trim().isNotEmpty) 'unit': unit.trim(),
        if (remarks.trim().isNotEmpty) 'note': remarks.trim(),
      },
    );
  });

  Future<bool> deleteSiteProgress(
    String siteId,
    String updateId,
  ) => _write('delete progress', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/progress/${Uri.encodeComponent(updateId)}',
      const {},
    );
  });

  Future<bool> deleteSiteMaterialTransaction(
    String siteId,
    String txId,
  ) => _write('delete material transaction', (_) async {
    await iris.send(
      'DELETE',
      '/sites/${Uri.encodeComponent(siteId)}/materials/${Uri.encodeComponent(txId)}',
      const {},
    );
  });

  Future<bool> commitDailyDiary(
    String siteId, {
    required String reportDate,
    required int workforcePresent,
    required int completedTasks,
    required int totalTasks,
    required int activeIssues,
    required int materialStockAlerts,
    String? projectId,
    Map<String, List<String>>? sourceReferences,
    String content = '',
  }) => _post(
    'daily-diary-commit|$siteId|$reportDate',
    'commit daily site diary',
    (_) => '/sites/${Uri.encodeComponent(siteId)}/daily-reports/confirm',
    (orgId) => {
      'organizationId': orgId,
      if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
      // Backend confirm reads `date` (web QuickCapture).
      'date': reportDate,
      'reportDate': reportDate,
      if (content.trim().isNotEmpty) 'content': content.trim(),
      'workforcePresent': workforcePresent,
      'completedTasks': completedTasks,
      'totalTasks': totalTasks,
      'activeIssues': activeIssues,
      'materialStockAlerts': materialStockAlerts,
      'committedAt': DateTime.now().toUtc().toIso8601String(),
      if (_currentUser != null && _currentUser!.id.isNotEmpty)
        'committedBy': _currentUser!.id,
      if (sourceReferences != null && sourceReferences.isNotEmpty)
        'sourceReferences': sourceReferences,
    },
  );

  /// Maps AI backend failures to safe user-facing copy (never secrets).
  static String mapAiQueryError(AppFailure failure) {
    if (AppFailure.isUpstreamAiAuthFailure(failure) ||
        failure.statusCode == 401) {
      return 'IRIS AI is temporarily unavailable because the AI service '
          'could not authenticate. Please try again later or contact your administrator.';
    }
    if (failure.statusCode == 429 || failure is RateLimitFailure) {
      final wait = failure.retryAfterSeconds;
      return wait != null
          ? 'Too many AI requests. Please wait ${wait}s and try again.'
          : 'Too many AI requests. Please wait a moment and try again.';
    }
    if (failure is AiDisabledOnPlanFailure ||
        failure.code == 'AI_DISABLED_ON_PLAN') {
      return 'AI features are disabled on the IRIS Lite plan (₹500 / ₹5,000, 0 AI credits).';
    }
    if (failure.statusCode == 403) {
      return 'You do not have permission to use IRIS AI for this organization.';
    }
    if (failure is NetworkFailure) {
      return 'Network problem while contacting IRIS AI. Check your connection and retry.';
    }
    final msg = failure.message.trim();
    if (msg.isEmpty) {
      return 'IRIS AI could not complete that request. Please try again.';
    }
    // Never surface raw provider payloads that might echo key fragments.
    if (msg.toLowerCase().contains('sk-') ||
        msg.toLowerCase().contains('api key')) {
      return 'IRIS AI is temporarily unavailable. Please try again later.';
    }
    return msg;
  }

  Future<({String answer, String source, String? error})> queryIrisAi({
    required String message,
    String? projectId,
    String? siteId,
    String? module,
  }) async {
    final cleanMsg = message.trim();
    if (cleanMsg.isEmpty) {
      return (answer: '', source: '', error: 'Enter a question for IRIS AI.');
    }
    if ((projectId == null || projectId.isEmpty) &&
        (siteId == null || siteId.isEmpty)) {
      return (
        answer: '',
        source: '',
        error: 'No Project or site context is available for backend AI query.',
      );
    }
    final normalizedModule = module?.trim().toLowerCase().replaceAll(' ', '_');
    try {
      final data = await _sendAiQuery(
        message: cleanMsg,
        projectId: projectId,
        siteId: siteId,
        module: normalizedModule,
      );
      return _parseAiQueryResponse(data);
    } on AppFailure catch (f) {
      // If the backend rejects optional siteId/module with 400 Bad Request while
      // a projectId is available, retry once with just message + projectId —
      // never retry upstream AI auth/key failures.
      if (f.statusCode == 400 &&
          !AppFailure.isUpstreamAiAuthFailure(f) &&
          projectId != null &&
          projectId.isNotEmpty &&
          ((siteId != null && siteId.isNotEmpty) ||
              (normalizedModule != null && normalizedModule.isNotEmpty))) {
        try {
          final retryData = await _sendAiQuery(
            message: cleanMsg,
            projectId: projectId,
          );
          return _parseAiQueryResponse(retryData);
        } on AppFailure catch (retryFailure) {
          AppLogger.warn(
            'ApiService',
            'AI query retry failed (${retryFailure.statusCode} ${retryFailure.code})',
          );
          return (answer: '', source: '', error: mapAiQueryError(retryFailure));
        } catch (e) {
          AppLogger.warn('ApiService', 'AI query retry failed: $e');
          return (answer: '', source: '', error: mapAiQueryError(f));
        }
      }
      AppLogger.warn(
        'ApiService',
        'AI query failed (${f.statusCode} ${f.code})',
      );
      return (answer: '', source: '', error: mapAiQueryError(f));
    } catch (e) {
      AppLogger.warn('ApiService', 'AI query failed: $e');
      return (
        answer: '',
        source: '',
        error: 'Unable to reach IRIS AI right now. Please try again.',
      );
    }
  }

  Future<dynamic> _sendAiQuery({
    required String message,
    String? projectId,
    String? siteId,
    String? module,
  }) => iris.send('POST', '/ai/query', {
    'message': message,
    if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
    if (siteId != null && siteId.isNotEmpty) 'siteId': siteId,
    if (module != null && module.isNotEmpty) 'module': module,
  });

  ({String answer, String source, String? error}) _parseAiQueryResponse(
    dynamic data,
  ) {
    if (data is Map) {
      // Backend may wrap provider failures as a 200 with error fields — never
      // treat those as a successful AI answer.
      final nestedError = (data['error'] ?? data['errorMessage'] ?? '')
          .toString()
          .trim();
      if (nestedError.isNotEmpty) {
        final synthetic = UnknownFailure(
          nestedError,
          statusCode: 502,
          code: (data['code'] ?? data['errorCode'] ?? 'AI_PROVIDER_ERROR')
              .toString(),
        );
        return (answer: '', source: '', error: mapAiQueryError(synthetic));
      }
      final answer =
          (data['answer'] ??
                  data['reply'] ??
                  data['response'] ??
                  data['message'] ??
                  data['summary'] ??
                  '')
              .toString()
              .trim();
      if (answer.isNotEmpty) {
        return (
          answer: answer,
          source: 'IRIS AI Backend (/api/v1/ai/query)',
          error: null,
        );
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return (
        answer: data.trim(),
        source: 'IRIS AI Backend (/api/v1/ai/query)',
        error: null,
      );
    }
    return (
      answer: '',
      source: '',
      error: 'IRIS AI returned an empty response.',
    );
  }

  static const _materialsOnWeb =
      'Manage the material catalogue in the web console.';
  Future<bool> createLiveMaterial(MaterialItem item) =>
      _unsupported(_materialsOnWeb);
  Future<bool> updateLiveMaterial(MaterialItem item) =>
      _unsupported(_materialsOnWeb);
  Future<bool> deleteLiveMaterial(String id) => _unsupported(_materialsOnWeb);

  /// The backend records its own audit entries for every API change.
  Future<bool> createLiveAuditLog(
    AuditLogItem item, {
    String? projectId,
    String? siteId,
  }) async => false;

  Future<bool> updateLiveMemberStatus(String empId, String newStatus) =>
      _unsupported('Change account access in the web console.');

  /// The backend creates the link and sends the email via the IRIS Web API.
  /// Strict Security Rule: All mutations route strictly through the Next.js API gateway
  /// with the authenticated session Bearer token. No direct client DB writes.
  Future<Map<String, dynamic>> createLiveInvitation({
    required String email,
    required String targetRole,
    String? projectId,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    var emailFailed = false;
    await _ensureInvitationsCooldownLoaded();

    if (_invitationsRateLimitedUntil != null &&
        DateTime.now().isBefore(_invitationsRateLimitedUntil!)) {
      return {'success': false, 'message': _formatInvitationsCooldown()};
    }

    final ok = await singleFlight(
      'invite|$cleanEmail|$targetRole',
      () => _write('send invitation', (orgId) async {
        final data = await iris.send(
          'POST',
          '/organizations/$orgId/invitations',
          {'email': cleanEmail, 'role': targetRole, 'projectId': ?projectId},
        );
        final invitation = data is Map ? data['invitation'] : null;
        emailFailed =
            invitation is Map && invitation['deliveryStatus'] == 'failed';
      }),
    );

    if (ok) {
      _invalidateInvitationsCache();
      _invitationsRateLimitedUntil = null;
    }

    return {
      'success': ok,
      'message': !ok
          ? (lastMutationError ??
                'Unable to send invitation. The server did not confirm.')
          : emailFailed
          ? 'Invitation created, but the email could not be sent. Resend it.'
          : 'Invitation sent to $cleanEmail.',
    };
  }

  Future<Map<String, dynamic>> resendLiveInvitation(String id) async {
    await _ensureInvitationsCooldownLoaded();
    if (_invitationsRateLimitedUntil != null &&
        DateTime.now().isBefore(_invitationsRateLimitedUntil!)) {
      return {'success': false, 'message': _formatInvitationsCooldown()};
    }
    final ok = await _write('resend invitation', (orgId) async {
      await iris.send(
        'POST',
        '/organizations/$orgId/invitations/${Uri.encodeComponent(id)}/resend',
        {},
      );
    });
    if (ok) {
      _invalidateInvitationsCache();
    }
    return {
      'success': ok,
      'message': ok
          ? 'Invitation sent again.'
          : (lastMutationError ?? 'Unable to resend invitation.'),
    };
  }

  Future<bool> revokeLiveInvitation(String id) async {
    final ok = await _write('cancel invitation', (orgId) async {
      await iris.send(
        'DELETE',
        '/organizations/$orgId/invitations/${Uri.encodeComponent(id)}',
      );
    });
    if (ok) {
      _invalidateInvitationsCache();
    }
    return ok;
  }

  Future<Map<String, dynamic>?> fetchProjectSpecifications(
    String projectId,
  ) async {
    try {
      final data = await iris.read(
        '/projects/${Uri.encodeComponent(projectId)}/specifications',
      );
      if (data is Map<String, dynamic>) {
        final spec = data['specifications'] ?? data['specification'] ?? data;
        if (spec is Map) return Map<String, dynamic>.from(spec);
      }
      return null;
    } on AppFailure catch (f) {
      AppLogger.warn(
        'ApiService',
        'Specifications read failed (${f.statusCode} ${f.code})',
      );
      return null;
    } catch (e) {
      AppLogger.warn('ApiService', 'Specifications read failed: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> saveProjectSpecifications(
    String projectId,
    Map<String, dynamic> payload, {
    bool approve = false,
  }) async {
    final body = {
      ...payload,
      'approve': approve,
      'status': approve ? 'approved' : 'draft',
    };
    Map<String, dynamic>? saved;
    final ok = await _write(
      approve ? 'approve specifications' : 'save specifications draft',
      (_) async {
        final path =
            '/projects/${Uri.encodeComponent(projectId)}/specifications';
        Object? data;
        try {
          data = await iris.send('PUT', path, body);
        } on AppFailure catch (f) {
          if (f.statusCode == 405) {
            data = await iris.send('POST', path, body);
          } else {
            rethrow;
          }
        }
        if (data is Map) {
          final spec = data['specifications'] ?? data['specification'] ?? data;
          if (spec is Map) saved = Map<String, dynamic>.from(spec);
        }
      },
    );
    return {
      'success': ok,
      'specifications': saved,
      'message': ok
          ? (approve
                ? 'Specifications saved and approved.'
                : 'Specifications draft saved.')
          : (lastMutationError ?? 'Unable to save specifications.'),
    };
  }

  Future<void> _persistSession({String? refreshToken}) async {
    if (_authToken != null) {
      await _secureStorage.saveTokens(
        accessToken: _authToken!,
        refreshToken: refreshToken,
      );
    }
    if (_currentUser != null) {
      await _secureStorage.saveUserProfileJson(
        jsonEncode(_currentUser!.toJson()),
      );
    }
  }
}

/// Structured AI extraction for an uploaded drawing. Never auto-approves.
class DrawingAiVerification {
  const DrawingAiVerification({
    required this.ok,
    required this.validationStatus,
    required this.confidence,
    required this.rawAnswer,
    this.documentType,
    this.title,
    this.documentNumber,
    this.revision,
    this.discipline,
    this.missingFields = const [],
    this.possibleDuplicate = false,
    this.consistencyNotes,
    this.error,
  });

  final bool ok;
  final String validationStatus;
  final double confidence;
  final String rawAnswer;
  final String? documentType;
  final String? title;
  final String? documentNumber;
  final String? revision;
  final String? discipline;
  final List<String> missingFields;
  final bool possibleDuplicate;
  final String? consistencyNotes;
  final String? error;

  bool get needsManualReview =>
      !ok ||
      validationStatus == 'needs_manual_review' ||
      validationStatus == 'failed' ||
      confidence < 0.6 ||
      error != null;

  factory DrawingAiVerification.failed(String message) => DrawingAiVerification(
    ok: false,
    validationStatus: 'failed',
    confidence: 0,
    rawAnswer: '',
    error: message,
  );

  factory DrawingAiVerification.parse(String answer) {
    final trimmed = answer.trim();
    // Strip accidental markdown fences if the model ignores instructions.
    final jsonText = trimmed
        .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();
    try {
      final start = jsonText.indexOf('{');
      final end = jsonText.lastIndexOf('}');
      if (start < 0 || end <= start) {
        return DrawingAiVerification.failed(
          'AI response was not structured JSON. Manual review required.',
        );
      }
      final decoded = jsonDecode(jsonText.substring(start, end + 1));
      if (decoded is! Map) {
        return DrawingAiVerification.failed(
          'AI response was not structured JSON. Manual review required.',
        );
      }
      final confRaw = decoded['confidence'];
      final confidence = confRaw is num
          ? confRaw.toDouble()
          : double.tryParse('$confRaw') ?? 0;
      final missing = <String>[];
      final mf = decoded['missingFields'];
      if (mf is List) {
        for (final item in mf) {
          final t = item.toString().trim();
          if (t.isNotEmpty) missing.add(t);
        }
      }
      final status = (decoded['validationStatus'] ?? 'needs_manual_review')
          .toString()
          .trim()
          .toLowerCase();
      return DrawingAiVerification(
        ok: true,
        validationStatus: status.isEmpty ? 'needs_manual_review' : status,
        confidence: confidence.clamp(0, 1),
        rawAnswer: trimmed,
        documentType: _nullableText(decoded['documentType']),
        title: _nullableText(decoded['title']),
        documentNumber: _nullableText(decoded['documentNumber']),
        revision: _nullableText(decoded['revision']),
        discipline: _nullableText(decoded['discipline']),
        missingFields: missing,
        possibleDuplicate: decoded['possibleDuplicate'] == true,
        consistencyNotes: _nullableText(decoded['consistencyNotes']),
      );
    } catch (_) {
      return DrawingAiVerification.failed(
        'Could not parse AI extraction. Manual review required.',
      );
    }
  }

  static String? _nullableText(Object? value) {
    if (value == null) return null;
    final t = value.toString().trim();
    if (t.isEmpty || t.toLowerCase() == 'null') return null;
    return t;
  }
}
