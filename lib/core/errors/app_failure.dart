import 'package:dio/dio.dart';

/// Typed failure hierarchy mapping network, auth, RBAC, and server errors.
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.statusCode, this.code, this.retryAfterSeconds});

  final String message;
  final int? statusCode;
  final String? code;
  final int? retryAfterSeconds;

  @override
  String toString() => 'AppFailure($statusCode, $code): $message';

  static AppFailure fromStatusCode(
    int statusCode, {
    String? message,
    String? code,
    int? retryAfterSeconds,
  }) {
    // Server errors can carry internal details, so use our own wording.
    final msg = (statusCode < 500 && message != null && message.trim().isNotEmpty)
        ? message.trim()
        : _defaultMessageForStatus(statusCode);

    if (statusCode == 401) {
      return UnauthorizedFailure(msg, statusCode: statusCode, code: code);
    }
    if (statusCode == 403) {
      final normalizedCode = (code ?? '').trim().toUpperCase();
      final lower = '${code ?? ''} $msg'.toLowerCase();
      if (normalizedCode == 'FORBIDDEN_FINANCIAL_ACCESS' ||
          lower.contains('forbidden_financial_access')) {
        return const ForbiddenFinancialAccessFailure(
          'Financial information is not available for your role.',
          statusCode: 403,
          code: 'FORBIDDEN_FINANCIAL_ACCESS',
        );
      }
      if (normalizedCode == 'AI_DISABLED_ON_PLAN' ||
          lower.contains('ai_disabled_on_plan')) {
        return const AiDisabledOnPlanFailure(
          'AI features are disabled on the IRIS Lite plan.',
          statusCode: 403,
          code: 'AI_DISABLED_ON_PLAN',
        );
      }
      if (normalizedCode == 'WEB_ACCESS_BLOCKED' ||
          lower.contains('web_access_blocked') ||
          lower.contains('mobile application only')) {
        return const WebAccessBlockedFailure(
          'Site Engineer access is available only through the IRIS mobile application. Please sign in using your registered mobile app account.',
          statusCode: 403,
          code: 'WEB_ACCESS_BLOCKED',
        );
      }
      if (lower.contains('revok') || lower.contains('suspend') || lower.contains('expir')) {
        return MembershipRevokedFailure(msg, statusCode: statusCode, code: code);
      }
      return ForbiddenFailure(msg, statusCode: statusCode, code: code);
    }
    if (statusCode == 429) {
      return RateLimitFailure(
        msg,
        statusCode: statusCode,
        code: code,
        retryAfterSeconds: retryAfterSeconds,
      );
    }
    if (statusCode == 400 || statusCode == 409 || statusCode == 422) {
      return ValidationFailure(msg, statusCode: statusCode, code: code);
    }
    if (statusCode >= 500) {
      return ServerFailure(msg, statusCode: statusCode, code: code);
    }
    return UnknownFailure(msg, statusCode: statusCode, code: code);
  }

  /// Maps anything thrown by an HTTP call.
  static AppFailure fromAny(Object error) {
    if (error is AppFailure) return error;
    if (error is DioException) return fromDioException(error);
    final detail = error.toString().trim();
    if (detail.isEmpty || detail == 'null') {
      return const UnknownFailure('The request could not be completed.');
    }
    // Keep message short for UI; full object string can be very long on web.
    final short = detail.length > 180 ? '${detail.substring(0, 180)}…' : detail;
    return UnknownFailure('The request could not be completed. $short');
  }

  static AppFailure fromDioException(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return const NetworkFailure(
        'Network problem or timeout. The server did not confirm the request.',
      );
    }
    if (err.type == DioExceptionType.cancel) {
      return const CancelledFailure('Request cancelled.');
    }

    final status = err.response?.statusCode;
    final body = err.response?.data;
    String? serverMsg;
    String? serverCode;

    // Dio may decode JSON as Map<dynamic, dynamic> on some platforms.
    if (body is Map) {
      final errorObj = body['error'];
      if (errorObj is Map) {
        serverMsg = errorObj['message']?.toString();
        serverCode = errorObj['code']?.toString();
      }
      serverMsg ??= body['message']?.toString();
      serverCode ??= body['code']?.toString();
    }

    final rawRetry = err.response?.headers.value('retry-after');
    final retryAfter = rawRetry != null ? int.tryParse(rawRetry.trim()) : null;

    // OpenAI/provider 401 must not be treated as an IRIS user-session failure.
    if (status == 401 &&
        _looksLikeUpstreamAiAuth(
          (serverMsg ?? '').toLowerCase(),
          serverCode?.toLowerCase(),
        )) {
      return const ServerFailure(
        'IRIS AI is temporarily unavailable because the AI service '
        'could not authenticate. Please try again later or contact your administrator.',
        statusCode: 502,
        code: 'AI_PROVIDER_UNAUTHORIZED',
      );
    }

    if (status != null) {
      // Keep the raw server message so upload mappers can detect mock-checksum
      // / mismatch precisely. UI layers sanitize via mapDocumentUploadError.
      return fromStatusCode(
        status,
        message: serverMsg,
        code: serverCode,
        retryAfterSeconds: retryAfter,
      );
    }
    return NetworkFailure(
      (serverMsg != null && serverMsg.trim().isNotEmpty)
          ? serverMsg.trim()
          : 'Unable to connect to IRIS backend.',
    );
  }

  /// True when a failure is an upstream OpenAI/provider auth problem, not a
  /// missing IRIS user session.
  static bool isUpstreamAiAuthFailure(AppFailure failure) {
    final code = failure.code?.toLowerCase() ?? '';
    if (code == 'ai_provider_unauthorized' ||
        code.contains('openai') ||
        code.contains('ai_auth') ||
        code == 'llm_auth_failed') {
      return true;
    }
    return _looksLikeUpstreamAiAuth(failure.message.toLowerCase(), code);
  }

  static bool _looksLikeUpstreamAiAuth(String messageLower, String? codeLower) {
    final code = codeLower ?? '';
    if (code.contains('openai') ||
        code.contains('ai_auth') ||
        code == 'ai_provider_unauthorized' ||
        code == 'llm_auth_failed') {
      return true;
    }
    return messageLower.contains('openai') ||
        messageLower.contains('invalid authentication') ||
        messageLower.contains('incorrect api key') ||
        messageLower.contains('api key provided') ||
        messageLower.contains('invalid api key') ||
        (messageLower.contains('could not authenticate') &&
            messageLower.contains('ai service')) ||
        (messageLower.contains('api key') &&
            (messageLower.contains('missing') ||
                messageLower.contains('invalid') ||
                messageLower.contains('unauthorized')));
  }

  static String _defaultMessageForStatus(int code) {
    switch (code) {
      case 401:
        return 'Your session has expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'Requested resource was not found.';
      case 400:
        return 'The request was not accepted. Check the values entered.';
      case 409:
        return 'Conflict detected. Refresh and verify latest server state.';
      case 429:
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 422:
        return 'Submitted data failed validation.';
      default:
        return code >= 500
            ? 'Server error occurred. Please try again shortly.'
            : 'Request failed ($code).';
    }
  }

  /// Safe UI copy for Lite and ERP screens (never leaks tokens/URLs).
  String get userMessage {
    if (this is ForbiddenFinancialAccessFailure) {
      return 'Financial information is not available for your role.';
    }
    if (this is AiDisabledOnPlanFailure) {
      return 'AI features are disabled on the IRIS Lite plan (0 AI credits).';
    }
    if (statusCode == 401) {
      return _defaultMessageForStatus(401);
    }
    if (statusCode == 404) {
      return _defaultMessageForStatus(404);
    }
    if (statusCode == 403) {
      final msg = message.trim();
      final lower = msg.toLowerCase();
      final hasUuid = RegExp(
        r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
      ).hasMatch(msg);
      if (hasUuid || lower.contains('access denied')) {
        return lower.contains('project')
            ? 'You do not have access to this project with your current role.'
            : _defaultMessageForStatus(403);
      }
      return msg.isNotEmpty ? msg : _defaultMessageForStatus(403);
    }
    if (statusCode == 409) {
      return message.trim().isNotEmpty
          ? message.trim()
          : _defaultMessageForStatus(409);
    }
    if (statusCode == 422 || statusCode == 400) {
      return message.trim().isNotEmpty
          ? message.trim()
          : _defaultMessageForStatus(statusCode ?? 422);
    }
    if (statusCode == 429) {
      final wait = retryAfterSeconds;
      return wait != null
          ? 'Too many attempts. Please wait ${wait}s and try again.'
          : _defaultMessageForStatus(429);
    }
    if ((statusCode ?? 0) >= 500) {
      return _defaultMessageForStatus(500);
    }
    final msg = message.trim();
    if (msg.toLowerCase().contains('bearer') ||
        msg.toLowerCase().contains('token') ||
        msg.contains('sk-') ||
        msg.contains('service_role')) {
      return _defaultMessageForStatus(statusCode ?? 500);
    }
    return msg.isNotEmpty ? msg : 'The request could not be completed.';
  }
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message, {super.statusCode, super.code});
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure(super.message, {super.statusCode, super.code});
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure(super.message, {super.statusCode, super.code});
}

class ForbiddenFinancialAccessFailure extends ForbiddenFailure {
  const ForbiddenFinancialAccessFailure(
    super.message, {
    super.statusCode,
    super.code,
  });
}

class AiDisabledOnPlanFailure extends ForbiddenFailure {
  const AiDisabledOnPlanFailure(
    super.message, {
    super.statusCode,
    super.code,
  });
}

class WebAccessBlockedFailure extends ForbiddenFailure {
  const WebAccessBlockedFailure(
    super.message, {
    super.statusCode,
    super.code,
  });
}

class MembershipRevokedFailure extends AppFailure {
  const MembershipRevokedFailure(super.message, {super.statusCode, super.code});
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.statusCode, super.code});
}

class RateLimitFailure extends AppFailure {
  const RateLimitFailure(
    super.message, {
    super.statusCode = 429,
    super.code,
    super.retryAfterSeconds,
  });
}

class ServerFailure extends AppFailure {
  const ServerFailure(super.message, {super.statusCode, super.code});
}

class CancelledFailure extends AppFailure {
  const CancelledFailure(super.message, {super.statusCode, super.code});
}

class UnknownFailure extends AppFailure {
  const UnknownFailure(super.message, {super.statusCode, super.code});
}

