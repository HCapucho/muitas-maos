import 'app_user.dart';

/// Login and account. The app depends only on this interface; today it is
/// implemented with Supabase ([SupabaseAuthRepository]).
abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Emits on every sign in, sign out and password recovery.
  Stream<AuthChange> get changes;

  Future<void> signIn({required String email, required String password});

  /// True when the account only works after confirming the e-mail.
  /// [from] is the page to open after confirming (e.g. an invite).
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? from,
  });

  Future<void> resendConfirmation(String email, {String? from});

  /// Uses the link of an e-mail. False when it still doesn't log in
  /// (changing the e-mail needs both addresses to confirm).
  Future<bool> useEmailLink(EmailLinkType type, String tokenHash);

  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String newPassword);

  Future<void> signOut();
}

/// Links sent by e-mail (see tool/build_emails.dart).
enum EmailLinkType {
  confirm('email'),
  recovery('recovery'),
  invite('invite'),
  emailChange('email_change');

  const EmailLinkType(this.code);

  final String code;

  static EmailLinkType? fromCode(String? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

class AuthChange {
  const AuthChange({this.user, this.isPasswordRecovery = false});

  final AppUser? user;

  /// The user opened the "reset password" link and must choose a new password.
  final bool isPasswordRecovery;
}
