part of 'invite_cubit.dart';

class InviteState extends Equatable {
  const InviteState({
    this.status = SubmitStatus.idle,
    this.link,
    this.errorMessage,
  });

  final SubmitStatus status;
  final String? link;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, link, errorMessage];
}
