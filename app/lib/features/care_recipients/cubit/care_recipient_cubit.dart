import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';
import 'care_recipients_cubit.dart' show LoadStatus;

part 'care_recipient_state.dart';

/// One person and who takes care of them.
class CareRecipientCubit extends Cubit<CareRecipientState> {
  CareRecipientCubit(this._repository, this.careRecipientId)
    : super(const CareRecipientState());

  final CareRecipientsRepository _repository;
  final String careRecipientId;

  Future<void> load() async {
    emit(const CareRecipientState());
    try {
      final careRecipient = await _repository.fetchById(careRecipientId);
      final caregivers = await _repository.fetchCaregivers(careRecipientId);
      emit(
        CareRecipientState(
          status: LoadStatus.success,
          careRecipient: careRecipient,
          caregivers: caregivers,
        ),
      );
    } on AppException catch (error) {
      emit(
        CareRecipientState(
          status: LoadStatus.failure,
          errorMessage: error.message,
        ),
      );
    }
  }
}
