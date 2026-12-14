import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;

/// Safe diagnostic logger that redacts secrets, JWTs, and passwords.
class AppLogger {
  AppLogger._();

  static const Set<String> _sensitiveKeys = {
    'authorization',
    'apikey',
    'api_key',
    'password',
    'token',
    'access_token',
    'accesstoken',
    'refresh_token',
    'refreshtoken',
    'secret',
    'service_role',
    'invitationtoken',
  };

  static String redactText(String input) {
    var sanitized = input.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9\-_\.]+', caseSensitive: false),
      'Bearer [REDACTED]',
    );
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'(password|token|apikey|secret)\s*[:=]\s*[^\s,;\}]+', caseSensitive: false),
      (match) => '${match.group(1)}=[REDACTED]',
    );
    return sanitized;
  }

  static Map<String, dynamic> redactMap(Map<String, dynamic> data) {
    final result = <String, dynamic>{};
    data.forEach((key, value) {
      if (_sensitiveKeys.contains(key.toLowerCase())) {
        result[key] = '[REDACTED]';
      } else if (value is Map<String, dynamic>) {
        result[key] = redactMap(value);
      } else if (value is String) {
        result[key] = redactText(value);
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  static void info(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[IRIS][$tag][INFO] ${redactText(message)}');
    }
  }

  static void warn(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[IRIS][$tag][WARN] ${redactText(message)}');
    }
  }

  static void error(String tag, String message, [Object? err]) {
    if (kDebugMode) {
      final errText = err != null ? ' | ${redactText(err.toString())}' : '';
      debugPrint('[IRIS][$tag][ERROR] ${redactText(message)}$errText');
    }
  }
}
