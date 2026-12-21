part of 'create_care_recipient_cubit.dart';

class CreateCareRecipientState extends Equatable {
  const CreateCareRecipientState({
    this.status = SubmitStatus.idle,
    this.createdId,
    this.errorMessage,
  });

  final SubmitStatus status;
  final String? createdId;
  final String? errorMessage;

  bool get isSubmitting => status == SubmitStatus.submitting;

  @override
  List<Object?> get props => [status, createdId, errorMessage];
}
