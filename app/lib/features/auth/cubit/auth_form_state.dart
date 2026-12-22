part of 'auth_form_cubit.dart';

class AuthFormState extends Equatable {
  const AuthFormState({
    this.status = SubmitStatus.idle,
    this.errorMessage,
    this.needsEmailConfirmation = false,
  });

  final SubmitStatus status;
  final String? errorMessage;

  /// The next step is opening a link in the e-mail.
  final bool needsEmailConfirmation;

  bool get isSubmitting => status == SubmitStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage, needsEmailConfirmation];
}
