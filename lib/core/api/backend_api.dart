import '../../app/config/app_config.dart';
import '../errors/app_failure.dart';
import '../storage/secure_token_storage.dart';
import 'api_client.dart';
import 'api_register.dart';

/// Outcome of a call to the Next.js backend.
class ApiResult {
  const ApiResult({
    required this.ok,
    required this.message,
    this.statusCode,
    this.code,
    this.data = const {},
  });

  final bool ok;
  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, dynamic> data;
}

/// Calls to the existing Next.js API whose request format has been verified
/// against the web application's own code (auth routes) or needs no body
/// (Project deletion). Errors arrive as `{error: {code, message}}`.
class BackendApi {
  BackendApi({ApiClient? client}) : _injected = client;

  final ApiClient? _injected;
  ApiClient? _client;

  ApiClient get _api => _injected ?? (_client ??= ApiClient(
        config: AppConfig.fromEnvironment(),
        tokenStorage: SecureTokenStorage(),
      ));

  Future<ApiResult> _post(String path, Map<String, dynamic> body) async {
    try {
      final res = await _api.post<dynamic>(path, data: body);
      final payload = res.data;
      // The API always answers in JSON. Anything else (such as a web page
      // served for an unknown path) did not come from it.
      if (payload is! Map) {
        return ApiResult(
          ok: false,
          statusCode: res.statusCode,
          code: 'UNEXPECTED_RESPONSE',
          message: 'The server sent an unexpected reply, so nothing is confirmed.',
        );
      }
      final data = payload['data'] is Map
          ? Map<String, dynamic>.from(payload['data'] as Map)
          : <String, dynamic>{};
      return ApiResult(
        ok: true,
        statusCode: res.statusCode,
        message: (data['message'] ?? '').toString(),
        data: data,
      );
    } on AppFailure catch (f) {
      return ApiResult(
        ok: false,
        statusCode: f.statusCode,
        code: f.code,
        message: f.message,
      );
    }
  }

  /// `POST /api/v1/auth/login`. Server validates credentials (hashed password),
  /// account status, and rate limits. Never returns which field was wrong.
  Future<ApiResult> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return const ApiResult(
        ok: false,
        statusCode: 400,
        code: 'VALIDATION',
        message: 'Email and password are required.',
      );
    }
    final result = await _post(ApiRegister.authLogin, {
      'email': cleanEmail,
      'password': password,
      'rememberMe': rememberMe,
    });
    if (result.ok) return result;
    if (result.statusCode == 429) {
      return const ApiResult(
        ok: false,
        statusCode: 429,
        code: 'RATE_LIMITED',
        message: 'Too many attempts, try again later',
      );
    }
    if (result.statusCode == 403) {
      return const ApiResult(
        ok: false,
        statusCode: 403,
        code: 'FORBIDDEN',
        message: 'Account disabled',
      );
    }
    if (result.statusCode == 401) {
      return const ApiResult(
        ok: false,
        statusCode: 401,
        code: 'UNAUTHORIZED',
        message: 'Invalid email or password',
      );
    }
    if (result.statusCode == 400) {
      return ApiResult(
        ok: false,
        statusCode: 400,
        code: result.code ?? 'VALIDATION',
        message: result.message.isNotEmpty
            ? result.message
            : 'Email and password are required.',
      );
    }
    return result;
  }

  /// `POST /api/v1/auth/reset-password` with a one-time token.
  Future<ApiResult> resetPassword({
    required String token,
    required String newPassword,
  }) =>
      _post(ApiRegister.authResetPassword, {
        'token': token.trim(),
        'password': newPassword,
      });

  /// `POST /api/v1/auth/change-password` for the signed-in user.
  Future<ApiResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _post('/api/v1/auth/change-password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });

  /// `POST /api/v1/auth/logout` — invalidates server session when available.
  Future<ApiResult> logout() async {
    try {
      await _api.post<dynamic>('/api/v1/auth/logout', data: const {});
      return const ApiResult(ok: true, message: 'Signed out.');
    } on AppFailure catch (f) {
      // 404 means route not deployed — client still clears local session.
      if (f.statusCode == 404) {
        return const ApiResult(ok: true, statusCode: 404, message: 'Signed out.');
      }
      return ApiResult(
        ok: false,
        statusCode: f.statusCode,
        code: f.code,
        message: f.message,
      );
    }
  }

  /// `POST /api/v1/auth/register`. The backend creates the account together
  /// with its application profile and organization.
  Future<ApiResult> register({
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
    String clientPlatform = 'mobile',
  }) async {
    final result = await _post(ApiRegister.authRegister, {
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'termsAccepted': termsAccepted,
      'organizationName': organizationName.trim(),
      'clientPlatform': clientPlatform,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (website != null && website.trim().isNotEmpty) 'website': website.trim(),
      if (taxId != null && taxId.trim().isNotEmpty) 'taxId': taxId.trim(),
      if (country != null && country.trim().isNotEmpty) 'country': country.trim(),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
      if (postalCode != null && postalCode.trim().isNotEmpty)
        'postalCode': postalCode.trim(),
    });
    if (result.statusCode == 409) {
      return ApiResult(
        ok: false,
        statusCode: 409,
        code: result.code,
        message: 'Account already exists — sign in or reset your password.',
      );
    }
    // A 404 without the API's own error code means the request never reached
    // the registration route.
    if (result.statusCode == 404 && result.code == null) {
      return const ApiResult(
        ok: false,
        statusCode: 404,
        message: 'The registration service (${ApiRegister.authRegister}) was '
            'not found at the address this app is calling. '
            'No account was created.',
      );
    }
    if (!result.ok && result.statusCode == null) {
      // No response: the server may or may not have finished.
      return const ApiResult(
        ok: false,
        message: 'No reply from the server, so registration is unconfirmed. '
            'Check your email or try signing in before registering again.',
      );
    }
    return result;
  }

  /// `POST /api/v1/auth/forgot-password`. A 404 is reported as success so the
  /// screen never reveals whether an address has an account (as the web does).
  Future<ApiResult> forgotPassword(String email) async {
    final result = await _post(
      ApiRegister.authForgotPassword,
      {'email': email.trim().toLowerCase()},
    );
    if (result.ok || result.statusCode == 404) {
      return const ApiResult(
        ok: true,
        message: 'If an account exists, a password reset email is on its way.',
      );
    }
    return result;
  }

  /// `POST /api/v1/auth/resend-confirmation`.
  Future<ApiResult> resendConfirmation(String email) async {
    final result = await _post(
      ApiRegister.authResendConfirmation,
      {'email': email.trim().toLowerCase()},
    );
    return result.ok
        ? const ApiResult(
            ok: true,
            message: 'Confirmation email resent. Please check your inbox.',
          )
        : result;
  }

  Future<ApiResult> createRegistrationPaymentOrder({String? paymentAccessToken}) {
    return _post(ApiRegister.registrationPaymentOrder, {
      if (paymentAccessToken != null && paymentAccessToken.isNotEmpty)
        'paymentAccessToken': paymentAccessToken,
    });
  }

  Future<ApiResult> verifyRegistrationPayment({
    required String paymentAccessToken,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) {
    return _post(ApiRegister.registrationPaymentVerify, {
      'paymentAccessToken': paymentAccessToken,
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    });
  }

  Future<ApiResult> registrationPaymentStatus({String? paymentAccessToken}) async {
    try {
      final path = paymentAccessToken != null && paymentAccessToken.isNotEmpty
          ? '${ApiRegister.registrationPaymentStatus}?paymentAccessToken=${Uri.encodeComponent(paymentAccessToken)}'
          : ApiRegister.registrationPaymentStatus;
      final res = await _api.get<dynamic>(path);
      final payload = res.data;
      final data = payload is Map && payload['data'] is Map
          ? Map<String, dynamic>.from(payload['data'] as Map)
          : (payload is Map
              ? Map<String, dynamic>.from(payload)
              : <String, dynamic>{});
      return ApiResult(ok: true, statusCode: res.statusCode, message: '', data: data);
    } on AppFailure catch (f) {
      return ApiResult(
        ok: false,
        statusCode: f.statusCode,
        code: f.code,
        message: f.message,
      );
    }
  }

  Future<ApiResult> cancelRegistrationPayment({
    required String paymentAccessToken,
    String outcome = 'CANCELLED',
    String? reason,
  }) {
    return _post(ApiRegister.registrationPaymentCancel, {
      'paymentAccessToken': paymentAccessToken,
      'outcome': outcome,
      'reason': ?reason,
    });
  }

  /// `GET /api/v1/auth/me`: the signed-in user and their organizations.
  Future<ApiResult> me() async {
    try {
      final res = await _api.get<dynamic>(ApiRegister.authMe);
      final payload = res.data;
      final data = payload is Map && payload['data'] is Map
          ? Map<String, dynamic>.from(payload['data'] as Map)
          : (payload is Map
              ? Map<String, dynamic>.from(payload)
              : <String, dynamic>{});
      return ApiResult(ok: true, statusCode: res.statusCode, message: '', data: data);
    } on AppFailure catch (f) {
      return ApiResult(
        ok: false,
        statusCode: f.statusCode,
        code: f.code,
        message: f.message,
      );
    }
  }

  /// `GET /api/v1/me/permissions?organizationId=...`: authoritative server permissions
  /// and Project-level role assignments for the signed-in user.
  Future<ApiResult> mePermissions({
    required String organizationId,
    String? projectId,
  }) async {
    try {
      final res = await _api.get<dynamic>(
        ApiRegister.mePermissions,
        queryParameters: {
          'organizationId': organizationId,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        },
      );
      final payload = res.data;
      final data = payload is Map && payload['data'] is Map
          ? Map<String, dynamic>.from(payload['data'] as Map)
          : (payload is Map
              ? Map<String, dynamic>.from(payload)
              : <String, dynamic>{});
      return ApiResult(ok: true, statusCode: res.statusCode, message: '', data: data);
    } on AppFailure catch (f) {
      return ApiResult(
        ok: false,
        statusCode: f.statusCode,
        code: f.code,
        message: f.message,
      );
    }
  }

  /// `DELETE /api/v1/projects/{id}`, so the backend's own authorization and
  /// removal rules apply.
  Future<ApiResult> deleteProject(String id) async {
    try {
      final res = await _api.raw.delete<dynamic>(
        '${ApiRegister.projects}/${Uri.encodeComponent(id)}',
      );
      return ApiResult(ok: true, statusCode: res.statusCode, message: '');
    } catch (e) {
      final failure = AppFailure.fromAny(e);
      return ApiResult(
        ok: false,
        statusCode: failure.statusCode,
        code: failure.code,
        message: failure.message,
      );
    }
  }
}
