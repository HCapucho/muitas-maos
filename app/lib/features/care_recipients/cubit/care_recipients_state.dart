part of 'care_recipients_cubit.dart';

enum LoadStatus { loading, success, failure }

class CareRecipientsState extends Equatable {
  const CareRecipientsState({
    this.status = LoadStatus.loading,
    this.items = const [],
    this.errorMessage,
  });

  final LoadStatus status;
  final List<CareRecipient> items;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, items, errorMessage];
}
