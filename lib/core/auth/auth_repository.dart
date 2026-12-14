import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../api/api_client.dart';
import '../api/api_register.dart';
import '../authorization/authorization_context.dart';
import '../errors/app_failure.dart';
import '../storage/secure_token_storage.dart';
import '../utilities/app_logger.dart';

class AuthRepository {
  AuthRepository({
    required this.apiClient,
    required this.tokenStorage,
  });

  final ApiClient apiClient;
  final SecureTokenStorage tokenStorage;

  bool get _hasSupabase {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<AuthorizationContext?> restoreSession() async {
    String? token;
    if (_hasSupabase) {
      token = Supabase.instance.client.auth.currentSession?.accessToken;
    }
    token ??= await tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return null;

    final cachedJson = await tokenStorage.readAuthContextJson();
    if (cachedJson != null) {
      try {
        return AuthorizationContext.fromJson(
          jsonDecode(cachedJson) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    try {
      return await fetchAuthorizationContext();
    } catch (e) {
      AppLogger.warn('AuthRepository', 'Unable to refresh auth context: $e');
      return null;
    }
  }

  Future<AuthorizationContext> fetchAuthorizationContext() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiRegister.authMe);
    final data = response.data ?? <String, dynamic>{};
    final ctx = AuthorizationContext.fromJson(data);
    await tokenStorage.saveAuthContextJson(jsonEncode(ctx.toJson()));
    return ctx;
  }

  Future<Map<String, dynamic>> verifyInvitation(String token) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiRegister.invitationsVerify,
      queryParameters: {'token': token},
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> acceptInvitation(String token) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiRegister.invitationsAccept,
      data: {'token': token},
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<void> signOut() async {
    if (_hasSupabase) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (e) {
        AppLogger.warn('AuthRepository', 'Supabase signOut error: $e');
      }
    }
    await tokenStorage.clearAll();
  }

  Future<void> resetPasswordForEmail(String email) async {
    if (_hasSupabase) {
      try {
        await Supabase.instance.client.auth.resetPasswordForEmail(email);
        return;
      } on AuthException catch (e) {
        throw ValidationFailure(e.message);
      }
    }
    await apiClient.post<dynamic>(
      ApiRegister.authForgotPassword,
      data: {'email': email},
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(secureTokenStorageProvider),
  );
});

class AuthSessionNotifier extends Notifier<AuthorizationContext?> {
  @override
  AuthorizationContext? build() => null;

  void setContext(AuthorizationContext? ctx) {
    state = ctx;
  }

  Future<void> clear() async {
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}

final authSessionProvider =
    NotifierProvider<AuthSessionNotifier, AuthorizationContext?>(
  AuthSessionNotifier.new,
);

