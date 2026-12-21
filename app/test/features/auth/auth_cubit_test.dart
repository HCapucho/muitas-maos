import 'package:flutter_test/flutter_test.dart';
import 'package:muitas_maos/features/auth/cubit/auth_cubit.dart';
import 'package:muitas_maos/features/auth/data/auth_repository.dart';

import '../../fakes.dart';

void main() {
  test('starts logged in when there is a saved session', () {
    final cubit = AuthCubit(FakeAuthRepository(currentUser: ana));
    expect(cubit.state, const AuthState.authenticated(ana));
  });

  test('follows sign in and sign out', () async {
    final repository = FakeAuthRepository();
    final cubit = AuthCubit(repository);
    expect(cubit.state.status, AuthStatus.unauthenticated);

    repository.emit(const AuthChange(user: ana));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, const AuthState.authenticated(ana));

    repository.emit(const AuthChange());
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, AuthStatus.unauthenticated);
  });

  test('stays in password recovery until the new password is saved', () async {
    final repository = FakeAuthRepository();
    final cubit = AuthCubit(repository);

    repository.emit(const AuthChange(user: ana, isPasswordRecovery: true));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, AuthStatus.passwordRecovery);

    // Supabase emits other events (e.g. user updated) in the meantime.
    repository.emit(const AuthChange(user: ana));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, AuthStatus.passwordRecovery);

    cubit.passwordSaved();
    expect(cubit.state, const AuthState.authenticated(ana));
  });
}
