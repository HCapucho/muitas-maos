import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/app_user.dart';
import '../data/auth_repository.dart';

part 'auth_state.dart';

/// Who is logged in. Lives for the whole app; the router listens to it.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(_initialState(_repository.currentUser)) {
    _subscription = _repository.changes.listen(_onChange);
  }

  final AuthRepository _repository;
  late final StreamSubscription<AuthChange> _subscription;

  static AuthState _initialState(AppUser? user) => user == null
      ? const AuthState.unauthenticated()
      : AuthState.authenticated(user);

  void _onChange(AuthChange change) {
    final user = change.user;
    if (user == null) return emit(const AuthState.unauthenticated());
    if (change.isPasswordRecovery) {
      return emit(AuthState.passwordRecovery(user));
    }
    // Stays in recovery until the new password is saved (see passwordSaved).
    if (state.status == AuthStatus.passwordRecovery) return;
    emit(AuthState.authenticated(user));
  }

  /// Called after the new password is saved in the recovery flow.
  void passwordSaved() {
    final user = state.user;
    if (user != null) emit(AuthState.authenticated(user));
  }

  Future<void> signOut() => _repository.signOut();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
