import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/load_status.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';

export '../../../core/state/load_status.dart';

part 'care_recipient_state.dart';

/// One person and who takes care of them.
class CareRecipientCubit extends Cubit<CareRecipientState> {
  CareRecipientCubit(this._repository, this.careRecipientId)
    : super(const CareRecipientState());

  final CareRecipientsRepository _repository;
  final String careRecipientId;

  /// [quiet] keeps the current content on screen while reloading.
  Future<void> load({bool quiet = false}) async {
    if (!quiet || state.status != LoadStatus.success) {
      emit(const CareRecipientState());
    }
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
