import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/submit_status.dart';
import '../data/auth_repository.dart';

part 'auth_form_state.dart';

/// Sends the login, sign up and password forms. One instance per page.
class AuthFormCubit extends Cubit<AuthFormState> {
  AuthFormCubit(this._repository) : super(const AuthFormState());

  final AuthRepository _repository;

  Future<void> signIn({required String email, required String password}) =>
      _submit(() => _repository.signIn(email: email, password: password));

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _submit(
    () => _repository.signUp(name: name, email: email, password: password),
  );

  Future<void> sendPasswordReset(String email) =>
      _submit(() => _repository.sendPasswordReset(email));

  Future<void> updatePassword(String newPassword) =>
      _submit(() => _repository.updatePassword(newPassword));

  Future<void> _submit(Future<void> Function() action) async {
    emit(const AuthFormState(status: SubmitStatus.submitting));
    try {
      await action();
      emit(const AuthFormState(status: SubmitStatus.success));
    } on AppException catch (error) {
      emit(
        AuthFormState(
          status: SubmitStatus.failure,
          errorMessage: error.message,
        ),
      );
    }
  }
}
