import 'app_user.dart';

/// Login and account. The app depends only on this interface; today it is
/// implemented with Supabase ([SupabaseAuthRepository]).
abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Emits on every sign in, sign out and password recovery.
  Stream<AuthChange> get changes;

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

class AuthChange {
  const AuthChange({this.user, this.isPasswordRecovery = false});

  final AppUser? user;

  /// The user opened the "reset password" link and must choose a new password.
  final bool isPasswordRecovery;
}
