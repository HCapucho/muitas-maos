import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_links.dart';
import '../../../core/errors/supabase_errors.dart';
import 'app_user.dart';
import 'auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AuthChange> get changes => _auth.onAuthStateChange.map(
    (state) => AuthChange(
      user: _toAppUser(state.session?.user),
      isPasswordRecovery: state.event == AuthChangeEvent.passwordRecovery,
    ),
  );

  @override
  Future<void> signIn({required String email, required String password}) =>
      guardSupabase(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? from,
  }) => guardSupabase(() async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      // Read by the database to fill tbl_usuarios.nm_usuario.
      data: {'nm_usuario': name.trim()},
      emailRedirectTo: _pageUrl(from),
    );
    return response.session == null;
  });

  @override
  Future<void> resendConfirmation(String email, {String? from}) =>
      guardSupabase(
        () => _auth.resend(
          email: email.trim(),
          type: OtpType.signup,
          emailRedirectTo: _pageUrl(from),
        ),
      );

  @override
  Future<bool> useEmailLink(EmailLinkType type, String tokenHash) =>
      guardSupabase(() async {
        final response = await _auth.verifyOTP(
          tokenHash: tokenHash,
          type: switch (type) {
            EmailLinkType.confirm => OtpType.email,
            EmailLinkType.recovery => OtpType.recovery,
            EmailLinkType.invite => OtpType.invite,
            EmailLinkType.emailChange => OtpType.emailChange,
          },
        );
        return response.session != null;
      });

  static String _pageUrl(String? path) => '${AppLinks.origin}${path ?? '/'}';

  @override
  Future<void> sendPasswordReset(String email) => guardSupabase(
    () => _auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: kIsWeb
          ? '${AppLinks.origin}/nova-senha'
          : AppLinks.mobileCallback,
    ),
  );

  @override
  Future<void> updatePassword(String newPassword) => guardSupabase(
    () => _auth.updateUser(UserAttributes(password: newPassword)),
  );

  @override
  Future<void> signOut() => guardSupabase(() => _auth.signOut());

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final name = user.userMetadata?['nm_usuario'] as String?;
    return AppUser(
      id: user.id,
      email: email,
      name: (name == null || name.isEmpty) ? email.split('@').first : name,
    );
  }
}
