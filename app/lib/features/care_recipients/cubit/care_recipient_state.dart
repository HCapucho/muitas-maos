part of 'care_recipient_cubit.dart';

class CareRecipientState extends Equatable {
  const CareRecipientState({
    this.status = LoadStatus.loading,
    this.careRecipient,
    this.caregivers = const [],
    this.errorMessage,
  });

  final LoadStatus status;
  final CareRecipient? careRecipient;
  final List<Caregiver> caregivers;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, careRecipient, caregivers, errorMessage];
}
