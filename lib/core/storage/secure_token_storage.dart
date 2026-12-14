import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted local storage for session tokens and cached auth context.
///
/// Uses Keystore (Android), Keychain (iOS), and WebCrypto (Web).
/// Falls back to an in-memory map if platform channels are unavailable in tests.
class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  static const String _keyAccessToken = 'iris_access_token';
  static const String _keyRefreshToken = 'iris_refresh_token';
  static const String _keyUserProfile = 'iris_user_profile';
  static const String _keyAuthContext = 'iris_auth_context';
  static const String _keyRegPaymentToken = 'iris_registration_payment_token';
  static const String _keyRegPaymentEmail = 'iris_registration_payment_email';

  final FlutterSecureStorage _storage;
  final Map<String, String> _memoryFallback = {};

  Future<void> _write(String key, String? value) async {
    try {
      if (value == null) {
        await _storage.delete(key: key);
        _memoryFallback.remove(key);
      } else {
        await _storage.write(key: key, value: value);
        _memoryFallback[key] = value;
      }
    } catch (_) {
      if (value == null) {
        _memoryFallback.remove(key);
      } else {
        _memoryFallback[key] = value;
      }
    }
  }

  Future<String?> _read(String key) async {
    try {
      final v = await _storage.read(key: key);
      if (v != null) return v;
    } catch (_) {}
    return _memoryFallback[key];
  }

  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _write(_keyAccessToken, accessToken);
    if (refreshToken != null) {
      await _write(_keyRefreshToken, refreshToken);
    }
  }

  Future<String?> readAccessToken() => _read(_keyAccessToken);

  Future<String?> readRefreshToken() => _read(_keyRefreshToken);

  Future<void> saveUserProfileJson(String jsonStr) => _write(_keyUserProfile, jsonStr);

  Future<String?> readUserProfileJson() => _read(_keyUserProfile);

  Future<void> saveAuthContextJson(String jsonStr) => _write(_keyAuthContext, jsonStr);

  Future<String?> readAuthContextJson() => _read(_keyAuthContext);

  Future<void> saveRegistrationPaymentToken({
    required String token,
    required String email,
  }) async {
    await _write(_keyRegPaymentToken, token);
    await _write(_keyRegPaymentEmail, email.trim().toLowerCase());
  }

  Future<String?> readRegistrationPaymentToken() => _read(_keyRegPaymentToken);

  Future<String?> readRegistrationPaymentEmail() => _read(_keyRegPaymentEmail);

  Future<void> clearRegistrationPayment() async {
    await _write(_keyRegPaymentToken, null);
    await _write(_keyRegPaymentEmail, null);
  }

  Future<void> clearAll() async {
    _memoryFallback.clear();
    for (final key in [
      _keyAccessToken,
      _keyRefreshToken,
      _keyUserProfile,
      _keyAuthContext,
      _keyRegPaymentToken,
      _keyRegPaymentEmail,
    ]) {
      try {
        await _storage.delete(key: key);
      } catch (_) {}
    }
  }
}

