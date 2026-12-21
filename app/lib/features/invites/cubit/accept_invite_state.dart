part of 'accept_invite_cubit.dart';

class AcceptInviteState extends Equatable {
  const AcceptInviteState({
    this.status = SubmitStatus.submitting,
    this.careRecipientId,
    this.errorMessage,
  });

  final SubmitStatus status;
  final String? careRecipientId;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, careRecipientId, errorMessage];
}
