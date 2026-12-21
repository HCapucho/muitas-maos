import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/state/load_status.dart';
import '../data/care_recipient.dart';
import '../data/care_recipients_repository.dart';

export '../../../core/state/load_status.dart';

part 'care_recipients_state.dart';

/// List of people the logged user takes care of.
class CareRecipientsCubit extends Cubit<CareRecipientsState> {
  CareRecipientsCubit(this._repository) : super(const CareRecipientsState());

  final CareRecipientsRepository _repository;

  /// [quiet] keeps the list on screen while reloading.
  Future<void> load({bool quiet = false}) async {
    if (!quiet || state.status != LoadStatus.success) {
      emit(const CareRecipientsState());
    }
    try {
      final items = await _repository.fetchAll();
      emit(CareRecipientsState(status: LoadStatus.success, items: items));
    } on AppException catch (error) {
      emit(
        CareRecipientsState(
          status: LoadStatus.failure,
          errorMessage: error.message,
        ),
      );
    }
  }
}
