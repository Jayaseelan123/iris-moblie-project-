/// Shared password policy for login validation hints, change-password, and reset.
class PasswordRules {
  PasswordRules._();

  static const int minLength = 8;

  static const Set<String> commonPasswords = {
    'password',
    'password1',
    'password123',
    '12345678',
    '123456789',
    'qwerty123',
    'iloveyou',
    'admin123',
    'welcome1',
    'letmein',
    'abc12345',
    'passw0rd',
  };

  /// Returns an error message, or null when the password is acceptable.
  static String? validate(String password, {bool allowShortForLogin = false}) {
    if (password.isEmpty) return 'Please enter your password.';
    if (password.trim().isEmpty) return 'Password cannot be spaces only.';
    final min = allowShortForLogin ? 6 : minLength;
    if (password.length < min) {
      return 'Password must be at least $min characters.';
    }
    if (!allowShortForLogin &&
        commonPasswords.contains(password.trim().toLowerCase())) {
      return 'Choose a stronger password. This one is too common.';
    }
    return null;
  }
}
