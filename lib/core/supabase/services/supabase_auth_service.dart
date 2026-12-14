import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/models.dart';
import '../../storage/secure_token_storage.dart';
import '../../utilities/app_logger.dart';
import '../supabase_client_provider.dart';

/// Service managing authentication with the shared Supabase GoTrue instance.
class SupabaseAuthService {
  SupabaseAuthService._();
  static final SupabaseAuthService instance = SupabaseAuthService._();

  final SupabaseClientProvider _provider = SupabaseClientProvider.instance;
  final SecureTokenStorage _tokenStorage = SecureTokenStorage();

  /// Stream of Supabase Auth state changes (signedIn, signedOut, tokenRefreshed, etc.)
  Stream<AuthState> get authStateChanges => _provider.auth.onAuthStateChange;

  User? get currentUser => _provider.currentUser;
  Session? get currentSession => _provider.currentSession;
  bool get isAuthenticated => currentSession != null && currentUser != null;

  /// Sign in using existing email & password verified against Supabase auth.users.
  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _provider.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (response.session != null) {
        await _tokenStorage.saveTokens(
          accessToken: response.session!.accessToken,
          refreshToken: response.session!.refreshToken ?? '',
        );
        AppLogger.info('SupabaseAuthService', 'User signed in: ${response.user?.id}');
      }

      return response;
    } on AuthException catch (e) {
      AppLogger.warn('SupabaseAuthService', 'AuthException: ${e.message}');
      rethrow;
    } catch (e) {
      AppLogger.error('SupabaseAuthService', 'Sign in unexpected error', e);
      rethrow;
    }
  }

  /// Sign out from the current device and purge secure storage tokens.
  Future<void> signOut() async {
    try {
      await _provider.auth.signOut();
      await _tokenStorage.clearAll();
      AppLogger.info('SupabaseAuthService', 'User signed out cleanly');
    } catch (e) {
      AppLogger.warn('SupabaseAuthService', 'Sign out error: $e');
    }
  }

  /// Send password reset email via Supabase Auth mailer.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _provider.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: 'https://hire-iris-ai.vercel.app/reset-password',
      );
      AppLogger.info('SupabaseAuthService', 'Password reset email dispatched to $email');
    } on AuthException catch (e) {
      AppLogger.warn('SupabaseAuthService', 'Reset password failed: ${e.message}');
      rethrow;
    }
  }

  /// Map Supabase User into canonical mobile UserProfile model.
  UserProfile? mapSupabaseUserToProfile(User? user) {
    if (user == null) return null;

    final metadata = user.userMetadata ?? {};
    final email = user.email ?? '';
    final roleStr = (metadata['role'] ?? metadata['canonical_role'] ?? '').toString();

    return UserProfile.fromJson({
      'id': user.id,
      'email': email,
      'fullName': metadata['full_name'] ?? metadata['name'] ?? email.split('@').first,
      'role': roleStr,
      'organizationName': metadata['organization_name'] ?? 'Infrys Software Labs',
      'avatarUrl': metadata['avatar_url'],
    });
  }
}
