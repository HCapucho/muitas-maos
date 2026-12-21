part of 'auth_cubit.dart';

enum AuthStatus { authenticated, unauthenticated, passwordRecovery }

class AuthState extends Equatable {
  const AuthState._(this.status, this.user);

  const AuthState.authenticated(AppUser user)
    : this._(AuthStatus.authenticated, user);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  const AuthState.passwordRecovery(AppUser user)
    : this._(AuthStatus.passwordRecovery, user);

  final AuthStatus status;
  final AppUser? user;

  @override
  List<Object?> get props => [status, user];
}
