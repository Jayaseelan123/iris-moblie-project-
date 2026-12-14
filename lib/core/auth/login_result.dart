/// Structured outcome of a sign-in attempt. Messages are always generic —
/// never reveal whether the email or password was wrong.
class LoginResult {
  const LoginResult({
    required this.success,
    required this.message,
    this.statusCode,
    this.code,
    this.user,
    this.accessToken,
    this.refreshToken,
  });

  final bool success;
  final String message;
  final int? statusCode;
  final String? code;
  final Object? user;
  final String? accessToken;
  final String? refreshToken;

  static const invalidCredentials = LoginResult(
    success: false,
    statusCode: 401,
    code: 'UNAUTHORIZED',
    message: 'Invalid email or password',
  );

  static const accountDisabled = LoginResult(
    success: false,
    statusCode: 403,
    code: 'FORBIDDEN',
    message: 'Account disabled',
  );

  static const rateLimited = LoginResult(
    success: false,
    statusCode: 429,
    code: 'RATE_LIMITED',
    message: 'Too many attempts, try again later',
  );

  static const networkError = LoginResult(
    success: false,
    code: 'NETWORK',
    message: 'Network error',
  );

  static const invalidInput = LoginResult(
    success: false,
    statusCode: 400,
    code: 'VALIDATION',
    message: 'Email and password are required.',
  );

  Map<String, dynamic> toMap() => {
        'success': success,
        'message': message,
        if (statusCode != null) 'statusCode': statusCode,
        if (code != null) 'code': code,
        if (user != null) 'user': user,
      };

  /// Maps HTTP / provider failures to safe, user-facing copy.
  static LoginResult fromStatus({
    required int? statusCode,
    String? rawMessage,
    String? code,
  }) {
    final lower = '${rawMessage ?? ''} ${code ?? ''}'.toLowerCase();
    if (statusCode == 429 || lower.contains('rate') || lower.contains('too many')) {
      return rateLimited;
    }
    if (statusCode == 403 ||
        lower.contains('disabled') ||
        lower.contains('inactive') ||
        lower.contains('suspended') ||
        lower.contains('banned')) {
      return accountDisabled;
    }
    if (statusCode == 400) {
      return LoginResult(
        success: false,
        statusCode: 400,
        code: code ?? 'VALIDATION',
        message: (rawMessage != null && rawMessage.trim().isNotEmpty)
            ? rawMessage.trim()
            : invalidInput.message,
      );
    }
    if (statusCode == 401 ||
        lower.contains('invalid') ||
        lower.contains('credential') ||
        lower.contains('wrong') ||
        lower.contains('unauthorized')) {
      return invalidCredentials;
    }
    if (statusCode == null ||
        lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('timeout') ||
        lower.contains('connect')) {
      return networkError;
    }
    // Default: never leak whether email or password was wrong.
    return invalidCredentials;
  }
}
