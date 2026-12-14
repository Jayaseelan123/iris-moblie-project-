/// Client-side temporary lockout after repeated failed sign-ins.
///
/// Complements server rate limiting. State is in-memory for the app process.
class LoginRateLimiter {
  LoginRateLimiter({
    this.maxAttempts = 5,
    this.lockoutDuration = const Duration(minutes: 1),
  });

  final int maxAttempts;
  final Duration lockoutDuration;

  final Map<String, _AttemptWindow> _windows = {};

  String _key(String identifier) => identifier.trim().toLowerCase();

  bool isLocked(String identifier) {
    final w = _windows[_key(identifier)];
    if (w == null) return false;
    if (w.lockedUntil == null) return false;
    if (DateTime.now().isBefore(w.lockedUntil!)) return true;
    w.lockedUntil = null;
    w.failures = 0;
    return false;
  }

  Duration? remainingLock(String identifier) {
    final w = _windows[_key(identifier)];
    final until = w?.lockedUntil;
    if (until == null) return null;
    final left = until.difference(DateTime.now());
    return left.isNegative ? null : left;
  }

  void recordFailure(String identifier) {
    final key = _key(identifier);
    final w = _windows.putIfAbsent(key, _AttemptWindow.new);
    w.failures += 1;
    if (w.failures >= maxAttempts) {
      w.lockedUntil = DateTime.now().add(lockoutDuration);
      w.failures = 0;
    }
  }

  void recordSuccess(String identifier) {
    _windows.remove(_key(identifier));
  }

  void reset() => _windows.clear();
}

class _AttemptWindow {
  int failures = 0;
  DateTime? lockedUntil;
}

/// Shared limiter used by [ApiService.login].
final loginRateLimiter = LoginRateLimiter();
