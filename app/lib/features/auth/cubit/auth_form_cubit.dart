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
    String? from,
  }) => _submit(
    () => _repository.signUp(
      name: name,
      email: email,
      password: password,
      from: from,
    ),
  );

  Future<void> resendConfirmation(String email, {String? from}) =>
      _submit(() async {
        await _repository.resendConfirmation(email, from: from);
        return true;
      });

  Future<void> useEmailLink(EmailLinkType type, String tokenHash) =>
      _submit(() async => !await _repository.useEmailLink(type, tokenHash));

  Future<void> sendPasswordReset(String email) =>
      _submit(() => _repository.sendPasswordReset(email));

  Future<void> updatePassword(String newPassword) =>
      _submit(() => _repository.updatePassword(newPassword));

  /// [action] returns true when an e-mail link is still needed.
  Future<void> _submit(Future<Object?> Function() action) async {
    emit(const AuthFormState(status: SubmitStatus.submitting));
    try {
      final needsEmail = await action() == true;
      if (isClosed) return;
      emit(
        AuthFormState(
          status: SubmitStatus.success,
          needsEmailConfirmation: needsEmail,
        ),
      );
    } on AppException catch (error) {
      if (isClosed) return;
      emit(
        AuthFormState(
          status: SubmitStatus.failure,
          errorMessage: error.message,
          needsEmailConfirmation: error is EmailNotConfirmedException,
        ),
      );
    }
  }
}
