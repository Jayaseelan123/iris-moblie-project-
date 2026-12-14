import 'package:flutter_test/flutter_test.dart';
import 'package:fudho_app/core/auth/login_rate_limiter.dart';
import 'package:fudho_app/core/auth/login_result.dart';
import 'package:fudho_app/core/auth/password_rules.dart';

void main() {
  group('LoginResult mapping', () {
    test('maps 401/403/429/network generically', () {
      expect(
        LoginResult.fromStatus(statusCode: 401, rawMessage: 'nope').message,
        'Invalid email or password',
      );
      expect(
        LoginResult.fromStatus(statusCode: 403, rawMessage: 'disabled').message,
        'Account disabled',
      );
      expect(
        LoginResult.fromStatus(statusCode: 429, rawMessage: 'slow down').message,
        'Too many attempts, try again later',
      );
      expect(
        LoginResult.fromStatus(statusCode: null, rawMessage: 'timeout').message,
        'Network error',
      );
    });
  });

  group('LoginRateLimiter', () {
    test('locks after max failures and clears on success', () {
      final limiter = LoginRateLimiter(
        maxAttempts: 3,
        lockoutDuration: const Duration(seconds: 30),
      );
      expect(limiter.isLocked('a@b.com'), isFalse);
      limiter.recordFailure('a@b.com');
      limiter.recordFailure('a@b.com');
      expect(limiter.isLocked('a@b.com'), isFalse);
      limiter.recordFailure('a@b.com');
      expect(limiter.isLocked('a@b.com'), isTrue);
      limiter.recordSuccess('a@b.com');
      expect(limiter.isLocked('a@b.com'), isFalse);
    });
  });

  group('PasswordRules', () {
    test('rejects short and common passwords', () {
      expect(PasswordRules.validate('short'), isNotNull);
      expect(PasswordRules.validate('password123'), isNotNull);
      expect(PasswordRules.validate('Str0ng!Pass'), isNull);
    });
  });
}
