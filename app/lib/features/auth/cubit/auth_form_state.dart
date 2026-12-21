part of 'auth_form_cubit.dart';

class AuthFormState extends Equatable {
  const AuthFormState({this.status = SubmitStatus.idle, this.errorMessage});

  final SubmitStatus status;
  final String? errorMessage;

  bool get isSubmitting => status == SubmitStatus.submitting;

  @override
  List<Object?> get props => [status, errorMessage];
}
